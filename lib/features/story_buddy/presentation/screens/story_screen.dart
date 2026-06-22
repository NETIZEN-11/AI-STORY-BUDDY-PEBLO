import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/errors/error_messages.dart';
import '../../../../domain/entities/tts_status.dart';
import '../providers/quiz_provider.dart';
import '../providers/story_provider.dart';
import '../widgets/buddy_widget.dart';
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
              message: friendlyErrorMessage(e),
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
                        Text(
                          AppStrings.appTitle,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: AppColors.primary,
                              ),
                        ),
                        const SizedBox(height: 4),
                        // BUG-014 fix: only the subtitle watches quiz state,
                        // so the rest of the screen doesn't rebuild on tap.
                        const _BuddySubtitle(),
                        const SizedBox(height: 8),
                        BuddyWidget(
                          happy: ref.watch(quizControllerProvider) is QuizCorrect,
                        )
                            .animate(
                              key: ValueKey(
                                  _buddyPhaseKey(flow.audio, ref)),
                            )
                            .scale(
                              duration: 400.ms,
                              begin: const Offset(0.95, 0.95),
                              end: const Offset(1, 1),
                              curve: Curves.easeOutBack,
                            ),
                        const SizedBox(height: 18),
                        StoryCard(
                          title: story.title,
                          body: story.body,
                        ),
                        if (flow.errorMessage != null) ...[
                          const SizedBox(height: 16),
                          _ErrorBanner(
                            message: flow.errorMessage!,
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
                              ? QuizCard(
                                  key: const ValueKey('quiz'),
                                  question: story.quiz,
                                  onAnswer: (opt) => ref
                                      .read(storyFlowProvider.notifier)
                                      .answer(opt),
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
    if (ref.read(quizControllerProvider) is QuizCorrect) {
      return 'buddy_happy';
    }
    if (audio == TtsStatus.playing || audio == TtsStatus.loading) {
      return 'buddy_playing';
    }
    return 'buddy_idle';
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

    final message = switch (quiz) {
      QuizCorrect() => AppStrings.buddySuccess,
      _ when flow.audio == TtsStatus.playing || flow.audio == TtsStatus.loading =>
        AppStrings.buddyReading,
      _ => AppStrings.buddyHello,
    };

    return Text(
      message,
      textAlign: TextAlign.center,
      style: theme.textTheme.bodyMedium
          ?.copyWith(color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorBanner({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text(
              AppStrings.retry,
              style: TextStyle(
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
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              // BUG-025 fix: use the centralized string.
              child: const Text(AppStrings.retry),
            ),
          ],
        ),
      ),
    );
  }
}