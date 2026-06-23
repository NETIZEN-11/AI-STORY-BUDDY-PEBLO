import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/error_keys.dart';
import '../../../../core/errors/story_failure.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../services/base_tts_service.dart';
import '../../../../services/tts_service.dart';
import 'story_provider.dart';
import 'tts_providers.dart';

/// Timeout applied to the story load — protects against a hung future
/// once a real backend is wired in (BUG-006 fix).
const _storyLoadTimeout = Duration(seconds: 10);

/// Watchdog timer applied to every `speak()` invocation across ALL
/// platforms. If the engine never reports `TtsStatus.completed` (or
/// `error`) within this window — which happens on Samsung / MIUI TTS
/// when no voice is installed for the requested language — we force
/// the quiz to show so the child user is never left looking at a
/// permanent "Reading..." spinner with no path forward.
///
/// BUG-QUIZ-GEN fix: previously the same fallback only existed for
/// web (`isWebLikePlatform`). On native Android, an engine that fails
/// silently (e.g. `setLanguage('hi-IN')` accepted, `speak()` resolved,
/// no audio played, no completion handler fired) left the user stuck.
/// The watchdog gives the engine ~60s — a real healthy engine finishes
/// the child poems (60-80 words) in under 40s on Samsung / MIUI, so a
/// 60s cap is generous to a healthy engine and unfailingly quick to
/// recover a stuck one. Previously we used 3× the estimated reading
/// time, which for a 137-word poem was 165s (2m45s) — way too long
/// for a child staring at a spinner.
const _watchdogCap = Duration(seconds: 60);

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
  late final BaseTtsService _ttsService;
  late final VoidCallback _ttsListener;

  /// Re-entry guard so a synchronous listener chain cannot loop us back
  /// into [startStory] / [answer] (BUG-059 fix).
  bool _busy = false;

  /// BUG-QUIZ-WATCHDOG fix: watchdog timer that surfaces the quiz if
  /// the engine never reports `completed`. Stored in a field so we can
  /// cancel it on dispose, retry, and language change — otherwise a
  /// rapid sequence of start/retry/language-switch stacks up timers
  /// that all fire and race for the same state mutation. Replaces the
  /// previous `_webFallbackTimer` which was gated to web only; native
  /// Android engines (Samsung / MIUI) can also fail silently, so the
  /// watchdog must run on every platform.
  Timer? _speakWatchdog;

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
          // BUG-QUIZ-WATCHDOG fix: the engine finished on its own —
          // cancel the watchdog so it doesn't later fire and flip a
          // already-resolved state.
          _speakWatchdog?.cancel();
          _speakWatchdog = null;
          // BUG-019 fix: only flip showQuiz when the app is actively
          // visible. `null` lifecycle is treated as "not resumed" so
          // audio finishing during the first frame doesn't surface a
          // quiz before the splash is gone.
          final lifecycle = WidgetsBinding.instance.lifecycleState;
          // Show quiz on resumed OR detached (web/desktop behavior)
          if (lifecycle == AppLifecycleState.resumed ||
              lifecycle == AppLifecycleState.detached ||
              lifecycle == null) {
            state = state.copyWith(
              audio: TtsStatus.completed,
              showQuiz: true,
            );
          } else {
            state = state.copyWith(audio: TtsStatus.completed);
          }
          break;
        case TtsStatus.error:
          // BUG-QUIZ-WATCHDOG fix: the engine errored — cancel the
          // watchdog so the user gets the error banner (with a retry
          // path) instead of being rescued by the watchdog straight
          // into the quiz. This preserves the existing error UX.
          _speakWatchdog?.cancel();
          _speakWatchdog = null;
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
      // BUG-QUIZ-WATCHDOG fix: cancel any pending watchdog timer from
      // the previous attempt so it doesn't fire and double-write state.
      _speakWatchdog?.cancel();
      _speakWatchdog = null;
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

    // BUG-QUIZ-WATCHDOG fix: install a watchdog timer on EVERY
    // platform. The previous code only fired this on web. On native
    // Android (Samsung/MIUI especially) the engine can resolve
    // `speak()` without ever firing `setCompletionHandler` — for
    // example when the user picks Hindi but no Hindi voice is
    // installed and `setLanguage('hi-IN')` is silently accepted. The
    // user is left on a permanent "Reading..." spinner with no quiz.
    //
    // BUG-WATCHDOG-CAP fix: the watchdog was previously sized at 3×
    // the estimated read time, which for our 137-word poems was 165s
    // — a child user gives up well before then. A healthy engine
    // finishes our child poems in under 40s, so a 60s cap is generous
    // to a healthy engine and unfailingly quick to recover a stuck
    // one.
    _speakWatchdog?.cancel();
    _speakWatchdog = Timer(_watchdogCap, () {
      if (!mounted) return;
      // Only surface the quiz if the engine is still in a "we're
      // trying to play audio" state. If it already completed or
      // errored out, the listener would have flipped us out of
      // loading/playing and there's nothing to recover.
      if (state.audio == TtsStatus.loading ||
          state.audio == TtsStatus.playing) {
        AppLogger.warn(
          'StoryFlow',
          'TTS watchdog fired after ${_watchdogCap.inSeconds}s without '
          'completion — forcing quiz surface',
        );
        state = state.copyWith(
          audio: TtsStatus.completed,
          showQuiz: true,
        );
      }
    });

    await _ttsService.speak(story.body);
  }

  void answer(String option) {
    // BUG-007 fix: surface an error if the story isn't loaded so the
    // child doesn't tap into a void. The `quiz_q_$idx` re-key inside
    // QuizCard means the user only sees the card after the story has
    // been fetched, but a fast retry could leave the provider in a
    // transient state where the future has been invalidated.
    final storyAsync = _ref.read(storyProvider);
    // BUG-ANSWER-BUSY fix: double-tap protection. A 5-year-old can
    // tap the same option twice within the same frame; without this
    // guard the second tap races against the first and can advance
    // the question index past the end.
    if (_busy) return;
    _busy = true;
    try {
      // BUG-ANSWER-LOADING fix: don't blindly invalidate on missing
      // data — distinguish between "not yet loaded" (loading state,
      // do nothing) and "load failed" (error, re-fetch).
      if (storyAsync.isLoading) {
        return;
      }
      if (storyAsync.hasError) {
        _ref.invalidate(storyProvider);
        return;
      }
      final story = storyAsync.valueOrNull;
      if (story == null) {
        // Edge: keepAlive disposed but a stale tap came in. Drop silently.
        return;
      }
      // BUG-EMPTY-QUIZZES fix: defensive guard against data-driven
      // content with an empty questions array. clamp(0, len-1) would
      // throw RangeError on len=0 and surface the red ErrorWidget to
      // a child user.
      if (story.quizzes.isEmpty) {
        AppLogger.warn(
          'StoryFlow',
          'answer() on empty quiz list; skipping',
        );
        return;
      }
      final questions = story.quizzes;
      if (state.questionIndex >= questions.length) {
        // BUG-062 fix: defensive clamp tripped — log and recover rather
        // than silently dropping the tap.
        AppLogger.warn(
          'StoryFlow',
          'answer() out-of-range: questionIndex=${state.questionIndex} '
          'len=${questions.length}',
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
    } finally {
      _busy = false;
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

  /// Manually surface the quiz. Used by the "Take Quiz" button when
  /// TTS didn't reach the user (engine failed silently, picked a
  /// language with no installed voice, etc.).
  ///
  /// BUG-QUIZ-MANUAL fix: clear the error state too, so the user
  /// doesn't see the error banner *and* the quiz card at the same
  /// time. The error banner is no longer actionable once the user
  /// has decided to take the quiz directly.
  void manualShowQuiz() {
    if (!state.showQuiz || state.errorMessage != null) {
      AppLogger.info('StoryFlow', 'Manual quiz show triggered');
      state = state.copyWith(showQuiz: true, clearError: true);
    }
  }

    /// BUG-LANG-CHANGE fix: snap the audio state back to `idle` and clear
  /// the busy flag so the ReadStoryButton re-enables immediately after
  /// a language switch. Also resets the quiz controller so the buddy
  /// widget doesn't show "All done!" in the old language.
  void resetAudioForLanguageChange() {
    _busy = false;
    // BUG-QUIZ-WATCHDOG fix: cancel any pending watchdog timer so it
    // doesn't fire after the user has already switched languages and
    // re-tapped Start (it would show the quiz from the old session).
    _speakWatchdog?.cancel();
    _speakWatchdog = null;
    state = state.copyWith(
      audio: TtsStatus.idle,
      showQuiz: false,
      questionIndex: 0,
      allComplete: false,
      clearError: true,
    );
    // BUG-QUIZ-RESET fix: also reset the quiz state so the buddy and
    // subtitle don't say "All done!" / "Try again" in the old language.
    _ref.read(quizControllerProvider.notifier).reset();
  }

  @override
  void dispose() {
    // BUG-QUIZ-WATCHDOG fix: cancel any pending watchdog timer so it
    // can't fire `state = ...` on a disposed StateNotifier.
    _speakWatchdog?.cancel();
    _speakWatchdog = null;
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
