import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/error_keys.dart';
import '../../../../core/errors/story_failure.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../services/tts_service.dart';
import 'story_provider.dart';
import 'tts_providers.dart';

/// Timeout applied to the story load — protects against a hung future
/// once a real backend is wired in (BUG-006 fix).
const _storyLoadTimeout = Duration(seconds: 10);

/// Sealed result of the user's quiz attempt on the current question.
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
  /// `true` only when this is the LAST question in the story quiz.
  final bool isFinal;
  const QuizCorrect({this.isFinal = false});
}

/// Holds the user's current quiz attempt (idle / wrong / correct).
class QuizController extends StateNotifier<QuizState> {
  QuizController() : super(const QuizIdle());

  void markCorrect({bool isFinal = false}) =>
      state = QuizCorrect(isFinal: isFinal);
  void markWrong(String selected) => state = QuizWrong(selected);
  void reset() => state = const QuizIdle();
}

final quizControllerProvider =
    StateNotifierProvider<QuizController, QuizState>((ref) {
  return QuizController();
});

/// Coordinates the entire story flow: TTS, quiz reveal, retry, and error UI.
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
  /// into [startStory] / [answer] (BUG-059 fix).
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
          // BUG-019 fix: only flip showQuiz when the app is actively
          // visible. `null` lifecycle is treated as "not resumed" so
          // audio finishing during the first frame doesn't surface a
          // quiz before the splash is gone.
          final lifecycle = WidgetsBinding.instance.lifecycleState;
          if (lifecycle == AppLifecycleState.resumed) {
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
            errorMessage: kFriendlyErrorKey,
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
    // BUG-059 fix: guard against re-entrant calls (e.g. fast double-tap
    // before the button's disabled state is committed).
    if (_busy) return;
    _busy = true;
    try {
      await _startStoryInternal();
    } on TimeoutException catch (e) {
      AppLogger.error('StoryFlow', 'story load timed out', e);
      state = state.copyWith(
        audio: TtsStatus.error,
        errorMessage: kStoryTimeoutKey,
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
        errorMessage: kFriendlyErrorKey,
      );
    } finally {
      _busy = false;
    }
  }

  Future<void> retry() async {
    // BUG-F fix: guard against a double-tap on the retry banner while a
    // previous retry is already in progress. Without this guard, two
    // concurrent retries share the same _busy flag, causing the second
    // call's startStory() to bail out immediately (because _busy is true
    // from the first call) and leave the UI stuck in the loading state
    // with no further action.
    if (_busy) return;
    // Re-acquire the busy flag for the duration of the retry so a fast
    // double-tap on the banner cannot race with this call's own
    // _ttsService.stop() / startStory() sequence.
    _busy = true;
    try {
      // BUG-012 fix: clear stale quiz reveal before restarting.
      state = state.copyWith(
        showQuiz: false,
        questionIndex: 0,
        allComplete: false,
        clearError: true,
      );
      await _ttsService.stop();
      await _startStoryInternal();
    } finally {
      _busy = false;
    }
  }

  /// Body of [startStory] without the busy-flag dance, so [retry] can
  /// call it safely under the same guard.
  Future<void> _startStoryInternal() async {
    // BUG-073 fix: gracefully surface "TTS not available" on Web.
    if (isWebLikePlatform) {
      try {
        await _ttsService.ready;
      } catch (_) {
        // Engine config failed; mark the flow as errored so the UI
        // shows the friendly message instead of looping.
        state = state.copyWith(
          audio: TtsStatus.error,
          errorMessage: kFriendlyErrorKey,
        );
        return;
      }
      if (!_ttsService.isConfigured) {
        state = state.copyWith(
          audio: TtsStatus.error,
          errorMessage: kFriendlyErrorKey,
        );
        return;
      }
    }
    final story = await _ref.read(storyProvider.future).timeout(
          _storyLoadTimeout,
          onTimeout: () =>
              throw TimeoutException('Story load exceeded $_storyLoadTimeout'),
        );
    _ref.read(quizControllerProvider.notifier).reset();
    state = state.copyWith(
      audio: TtsStatus.loading,
      showQuiz: false,
      questionIndex: 0,
      allComplete: false,
      clearError: true,
    );
    await _ttsService.speak(story.body);
  }

  void answer(String option) {
    // BUG-007 fix: surface an error if the story isn't loaded so the
    // child doesn't tap into a void. The `quiz_q_$idx` re-key inside
    // QuizCard means the user only sees the card after the story has
    // been fetched, but a fast retry could leave the provider in a
    // transient state where the future has been invalidated.
    final storyAsync = _ref.read(storyProvider);
    final story = storyAsync.valueOrNull;
    if (story == null) {
      // Re-fetch; the answer is silently dropped but the UI banner
      // already signals the state to the parent.
      _ref.invalidate(storyProvider);
      return;
    }
    final questions = story.quizzes;
    if (state.questionIndex >= questions.length) {
      // BUG-062 fix: defensive clamp tripped — log and recover rather
      // than silently dropping the tap.
      developer.log(
        'answer() out-of-range: questionIndex=${state.questionIndex} '
        'len=${questions.length}',
        name: 'StoryFlow',
      );
      state = state.copyWith(questionIndex: questions.length - 1);
      return;
    }
    final current = questions[state.questionIndex];

    if (option == current.answer) {
      final isLast = state.questionIndex >= questions.length - 1;
      _ref.read(quizControllerProvider.notifier).markCorrect(isFinal: isLast);
      if (isLast) {
        state = state.copyWith(allComplete: true);
      }
    } else {
      _ref.read(quizControllerProvider.notifier).markWrong(option);
    }
  }

  /// Move on to the next question after a correct answer.
  ///
  /// Returns `false` if we're already at (or past) the end — in which
  /// case the caller should not attempt to advance.
  bool advanceQuestion() {
    final storyAsync = _ref.read(storyProvider);
    final story = storyAsync.valueOrNull;
    if (story == null) return false;
    final total = story.quizzes.length;
    if (state.questionIndex + 1 >= total) return false;
    state = state.copyWith(
      questionIndex: state.questionIndex + 1,
    );
    _ref.read(quizControllerProvider.notifier).reset();
    return true;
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
  final int questionIndex;
  final bool allComplete;

  const StoryFlowState({
    required this.audio,
    required this.showQuiz,
    required this.errorMessage,
    required this.questionIndex,
    required this.allComplete,
  });

  const StoryFlowState.initial()
      : audio = TtsStatus.idle,
        showQuiz = false,
        errorMessage = null,
        questionIndex = 0,
        allComplete = false;

  StoryFlowState copyWith({
    TtsStatus? audio,
    bool? showQuiz,
    String? errorMessage,
    int? questionIndex,
    bool? allComplete,
    bool clearError = false,
  }) {
    return StoryFlowState(
      audio: audio ?? this.audio,
      showQuiz: showQuiz ?? this.showQuiz,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      questionIndex: questionIndex ?? this.questionIndex,
      allComplete: allComplete ?? this.allComplete,
    );
  }
}

final storyFlowProvider =
    StateNotifierProvider<StoryFlowController, StoryFlowState>((ref) {
  return StoryFlowController(ref);
});
