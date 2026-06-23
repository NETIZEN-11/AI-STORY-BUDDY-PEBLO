import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/errors/error_keys.dart';
import '../../../../core/errors/error_messages.dart';
import '../../../../domain/entities/tts_status.dart';
import '../../../../l10n/app_localizations.dart';
import '../providers/quiz_provider.dart';
import '../providers/story_provider.dart';
import '../widgets/buddy_widget.dart';
import '../widgets/language_picker.dart';
import '../widgets/milo_widget.dart';
import '../widgets/quiz_card.dart';
import '../widgets/read_story_button.dart';
import '../widgets/story_card.dart';

class StoryScreen extends ConsumerWidget {
  const StoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storyAsync = ref.watch(storyProvider);
    final flow = ref.watch(storyFlowProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l = AppLocalizations.of(context);

    final errorText = switch (flow.errorMessage) {
      kFriendlyErrorKey => l.errorGeneric,
      kStoryTimeoutKey => l.errorSlowNetwork,
      final other => other,
    };

    return Scaffold(
      // BUG-021 fix: let the background gradient flow under the home bar.
      extendBody: true,
      body: Container(
        decoration: BoxDecoration(
          gradient: isDark
              ? AppColors.darkBackgroundGradient
              : AppColors.backgroundGradient,
        ),
        child: SafeArea(
          child: storyAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            // BUG-031 fix: surface kid-friendly messages, not stack traces.
            error: (e, st) => _ErrorView(
              message: _resolveErrorMessage(context, e),
              onRetry: () => ref.invalidate(storyProvider),
            ),
            data: (story) => LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // LOCALE-008 fix: title row with the language
                        // picker pinned to the end. Previously the
                        // title was a centered Text with no chrome,
                        // and there was no UI affordance to change the
                        // language at runtime.
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const SizedBox(width: 12),
                            const LanguagePicker(),
                            const SizedBox(width: 8),
                            // BUG-TITLE-OVERFLOW fix: wrap the title in a
                            // Flexible that takes only the remaining row
                            // space, allows up to 2 lines (Hindi/Kannada
                            // titles can be wider than English), and uses
                            // FittedBox to scale down gracefully on tiny
                            // screens instead of being clipped to "…".
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  l.appTitle,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.primary,
                                      ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                        ),
                        const SizedBox(height: 4),
                        // BUG-014 fix: only the subtitle watches quiz state,
                        // so the rest of the screen doesn't rebuild on tap.
                        const _BuddySubtitle(),
                        const SizedBox(height: 10),
                        BuddyWidget(
                          happy: ref.watch(quizControllerProvider)
                              is QuizCorrect,
                        )
                            .animate(
                              key: ValueKey(
                                  _buddyPhaseKey(flow.audio, ref)),
                            )
                            .scale(
                              duration: 450.ms,
                              begin: const Offset(0.92, 0.92),
                              end: const Offset(1, 1),
                              curve: Curves.elasticOut,
                            ),
                        const SizedBox(height: 16),
                        // Milo widget centered above the story card
                        const MiloWidget(size: 96)
                            .animate()
                            .fadeIn(duration: 400.ms)
                            .scale(
                                begin: const Offset(0.8, 0.8),
                                end: const Offset(1, 1),
                                duration: 500.ms,
                                curve: Curves.easeOutBack),
                        const SizedBox(height: 16),
                        // Story card
                        StoryCard(
                          title: story.title,
                          body: story.body,
                        ),
                        if (errorText != null) ...[
                          const SizedBox(height: 16),
                          _ErrorBanner(
                            message: errorText,
                            onRetry: () async {
                              try {
                                await ref
                                    .read(storyFlowProvider.notifier)
                                    .retry();
                              } catch (e) {
                                // Already logged inside the controller;
                                // this catches programmer errors.
                              }
                            },
                          )
                              .animate()
                              .fadeIn(duration: 250.ms)
                              .slideY(begin: -0.2, end: 0, duration: 250.ms),
                        ],
                        const SizedBox(height: 20),
                        ReadStoryButton(
                          status: flow.audio,
                          onTap: () => ref
                              .read(storyFlowProvider.notifier)
                              .startStory(),
                        ),
                        // BUG-QUIZ-MANUAL fix: a "Take Quiz" escape hatch
                        // for any state where TTS didn't reach the user
                        // (loading/playing stuck, errored out). Without
                        // this, a child on a phone with no installed
                        // voice for the picked language is stuck looking
                        // at "Reading..." forever. Previously this only
                        // appeared in the completed state, which never
                        // fires when the engine fails silently.
                        if (flow.errorMessage != null ||
                            (flow.audio == TtsStatus.completed &&
                                !flow.showQuiz)) ...[
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: () {
                              ref
                                  .read(storyFlowProvider.notifier)
                                  .manualShowQuiz();
                            },
                            icon: const Icon(Icons.quiz),
                            label: Text(l.showQuiz),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 32,
                                vertical: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 450),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.15),
                                end: Offset.zero,
                              ).animate(anim),
                              child: child,
                            ),
                          ),
                          child: flow.showQuiz
                              ? _QuizStack(
                                  key: const ValueKey('quiz'),
                                  flow: flow,
                                  totalCount: story.quizzes.length,
                                  onAnswer: (opt) => ref
                                      .read(storyFlowProvider.notifier)
                                      .answer(opt),
                                  onNext: () => ref
                                      .read(storyFlowProvider.notifier)
                                      .advanceQuestion(),
                                )
                              : const SizedBox(
                                  key: ValueKey('quiz-empty'),
                                  height: 0,
                                  width: double.infinity,
                                ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  String _buddyPhaseKey(TtsStatus audio, WidgetRef ref) {
    // BUG-D fix: derive the key from both TTS audio state AND quiz state.
    // Previously the key only changed when storyFlowProvider (which owns
    // `audio`) changed, so a QuizCorrect transition — which only updates
    // quizControllerProvider — never triggered a key change and the
    // scale-bounce animation didn't replay on a correct answer.
    final isCorrect = ref.read(quizControllerProvider) is QuizCorrect;
    if (isCorrect) return 'buddy_happy';
    if (audio == TtsStatus.playing || audio == TtsStatus.loading) {
      return 'buddy_playing';
    }
    return 'buddy_idle';
  }
}

/// Resolves a thrown error to a kid-friendly localized message.
///
/// Reads `BuildContext` once per call — fine for the low-frequency
/// error path (story load only).
String _resolveErrorMessage(BuildContext context, Object error) {
  final l = AppLocalizations.of(context);
  switch (categorizeError(error)) {
    case ErrorCategory.noTts:
      return l.errorNoTts;
    case ErrorCategory.timeout:
      return l.errorSlowNetwork;
    case ErrorCategory.generic:
      return l.errorGeneric;
  }
}

/// Watches only the slice of state it actually needs.
class _BuddySubtitle extends ConsumerWidget {
  const _BuddySubtitle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quiz = ref.watch(quizControllerProvider);
    final flow = ref.watch(storyFlowProvider);
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);

    final message = switch (quiz) {
      QuizCorrect(isFinal: true) => l.allDone,
      QuizCorrect() => l.buddySuccess,
      _ when flow.audio == TtsStatus.playing || flow.audio == TtsStatus.loading =>
        l.buddyReading,
      _ => l.buddyHello,
    };

    return Text(
      message,
      textAlign: TextAlign.center,
      style: theme.textTheme.bodyMedium
          ?.copyWith(color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
    );
  }
}

/// Mounts the quiz card with the right `currentIndex` for the current
/// question and exposes a "Next" callback for the post-correct phase.
class _QuizStack extends ConsumerWidget {
  const _QuizStack({
    super.key,
    required this.flow,
    required this.totalCount,
    required this.onAnswer,
    required this.onNext,
  });

  final StoryFlowState flow;
  final int totalCount;
  final ValueChanged<String> onAnswer;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final storyAsync = ref.watch(storyProvider);
    final story = storyAsync.valueOrNull;
    if (story == null) return const SizedBox.shrink();
    // BUG-EMPTY-QUIZZES fix: an empty quiz list would crash
    // `clamp(0, len-1)` below with a RangeError, which surfaces the
    // red ErrorWidget to a child user. Show a friendly message instead.
    if (story.quizzes.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          l.noQuizzes,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
        ),
      );
    }
    final idx = flow.questionIndex.clamp(0, story.quizzes.length - 1);
    final isFinal = idx >= story.quizzes.length - 1;
    return QuizCard(
      // Re-key on question index so the widget rebuilds fresh for each
      // new question (progress pill + entrance animation replay).
      key: ValueKey('quiz_q_$idx'),
      question: story.quizzes[idx],
      currentIndex: idx,
      totalCount: totalCount,
      isFinal: isFinal,
      onAnswer: onAnswer,
      onNext: isFinal ? null : onNext,
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorBanner({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text(
              l.retry,
              style: const TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, color: AppColors.error, size: 48),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              child: Text(l.retry),
            ),
          ],
        ),
      ),
    );
  }
}
