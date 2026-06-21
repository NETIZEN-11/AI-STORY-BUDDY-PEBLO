import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/errors/story_failure.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../services/tts_service.dart';
import 'story_provider.dart';
import 'tts_providers.dart';

/// Timeout applied to the story load — protects against a hung future
/// once a real backend is wired in (BUG-006).
const _storyLoadTimeout = Duration(seconds: 10);

/// Sealed result of the user's quiz attempt.
sealed class QuizState {
  const QuizState();
}

class QuizIdle extends QuizState {
  const QuizIdle();
}

/// User has selected an answer that wasn't the correct one.
class QuizWrong extends QuizState {
  final String selected;
  const QuizWrong(this.selected);
}

class QuizCorrect extends QuizState {
  const QuizCorrect();
}

/// Holds the user's current quiz attempt (idle / wrong / correct).
class QuizController extends StateNotifier<QuizState> {
  QuizController() : super(const QuizIdle());

  void markCorrect() => state = const QuizCorrect();
  void markWrong(String selected) => state = QuizWrong(selected);
  void reset() => state = const QuizIdle();
}

final quizControllerProvider =
    StateNotifierProvider<QuizController, QuizState>((ref) {
  return QuizController();
});

/// Coordinates the entire story flow: TTS, quiz reveal, retries, and error UI.
///
/// Splitting this from the screen keeps the widget tree small and rebuilds
/// focused — only widgets that watch specific pieces of state will rebuild.
class StoryFlowController extends StateNotifier<StoryFlowState> {
  StoryFlowController(this._ref) : super(const StoryFlowState.initial()) {
    // Bridge TTS service status into our state. The reference is held in
    // a stable field so removal in [dispose] is unambiguous (BUG-001).
    _ttsListener = _onTtsStatusChanged;
    _ttsService = _ref.read(ttsServiceProvider);
    _ttsService.status.addListener(_ttsListener);
  }

  final Ref _ref;
  late final TtsService _ttsService;
  late final VoidCallback _ttsListener;

  /// Re-entry guard so a synchronous listener chain cannot loop us back
  /// into [startStory] / [answer] (BUG-059).
  bool _busy = false;

  void _onTtsStatusChanged() {
    if (_busy) return;
    _busy = true;
    try {
      final s = _ttsService.status.value;
      switch (s) {
        case TtsStatus.loading:
          state = state.copyWith(audio: TtsStatus.loading, clearError: true);
          break;
        case TtsStatus.playing:
          state = state.copyWith(audio: TtsStatus.playing);
          break;
        case TtsStatus.completed:
          // BUG-019 fix: only flip showQuiz when the app is actually
          // visible. Otherwise audio finishes in the background and the
          // quiz is already on-screen when the user returns.
          final lifecycle = WidgetsBinding.instance.lifecycleState;
          if (lifecycle == null ||
              lifecycle == AppLifecycleState.resumed) {
            state = state.copyWith(
              audio: TtsStatus.completed,
              showQuiz: true,
            );
          } else {
            state = state.copyWith(audio: TtsStatus.completed);
          }
          break;
        case TtsStatus.error:
          state = state.copyWith(
            audio: TtsStatus.error,
            errorMessage: AppStrings.errorGeneric,
          );
          break;
        case TtsStatus.idle:
          // BUG-012 fix: don't clobber an existing error state when the
          // engine's cancel handler briefly transitions to idle during retry.
          if (state.audio == TtsStatus.loading ||
              state.audio == TtsStatus.playing) {
            state = state.copyWith(audio: TtsStatus.idle);
          }
          break;
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> startStory() async {
    try {
      final story = await _ref.read(storyProvider.future).timeout(
            _storyLoadTimeout,
            onTimeout: () =>
                throw TimeoutException('Story load exceeded $_storyLoadTimeout'),
          );
      _ref.read(quizControllerProvider.notifier).reset();
      state = state.copyWith(
        audio: TtsStatus.loading,
        showQuiz: false,
        clearError: true,
      );
      await _ttsService.speak(story.body);
    } on TimeoutException catch (e) {
      AppLogger.error('StoryFlow', 'story load timed out', e);
      state = state.copyWith(
        audio: TtsStatus.error,
        errorMessage: AppStrings.errorGeneric,
      );
    } on TtsFailure catch (e) {
      AppLogger.warn('StoryFlow', 'TTS failure: ${e.message}');
      state = state.copyWith(
        audio: TtsStatus.error,
        errorMessage: e.message,
      );
    } catch (e, st) {
      AppLogger.error('StoryFlow', 'unexpected error', e, st);
      state = state.copyWith(
        audio: TtsStatus.error,
        errorMessage: AppStrings.errorGeneric,
      );
    }
  }

  Future<void> retry() async {
    // BUG-012 fix: clear stale quiz reveal before restarting.
    state = state.copyWith(showQuiz: false);
    await _ttsService.stop();
    await startStory();
  }

  void answer(String option) {
    // BUG-007 fix: the quiz card is only mounted after a successful
    // startStory, so the future should already be resolved — but if the
    // user hits retry / a refresh invalidates the provider mid-flow we
    // still need to produce a result instead of silently dropping the tap.
    final storyAsync = _ref.read(storyProvider);
    final story = storyAsync.valueOrNull ?? _ref.read(storyProvider).requireValue;
    if (option == story.quiz.answer) {
      _ref.read(quizControllerProvider.notifier).markCorrect();
    } else {
      _ref.read(quizControllerProvider.notifier).markWrong(option);
    }
  }

  @override
  void dispose() {
    _ttsService.status.removeListener(_ttsListener);
    super.dispose();
  }
}

@immutable
class StoryFlowState {
  final TtsStatus audio;
  final bool showQuiz;
  final String? errorMessage;

  const StoryFlowState({
    required this.audio,
    required this.showQuiz,
    required this.errorMessage,
  });

  const StoryFlowState.initial()
      : audio = TtsStatus.idle,
        showQuiz = false,
        errorMessage = null;

  StoryFlowState copyWith({
    TtsStatus? audio,
    bool? showQuiz,
    String? errorMessage,
    bool clearError = false,
  }) {
    return StoryFlowState(
      audio: audio ?? this.audio,
      showQuiz: showQuiz ?? this.showQuiz,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final storyFlowProvider =
    StateNotifierProvider<StoryFlowController, StoryFlowState>((ref) {
  return StoryFlowController(ref);
});