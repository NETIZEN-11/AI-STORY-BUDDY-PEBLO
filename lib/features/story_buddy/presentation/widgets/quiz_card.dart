import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../domain/entities/quiz.dart';
import '../providers/quiz_provider.dart';
import 'option_tile.dart';

/// Magic constants kept in one place so designers can tune the feel
/// without hunting through widget code.
class _QuizConstants {
  static const Duration confettiDuration = Duration(seconds: 1);
  static const Duration confettiCooldown = Duration(milliseconds: 500);
  static const double maxCardWidth = 480;
}

/// Data-driven quiz card.
///
/// • Renders 2..N options from the JSON `options` list — works for 3, 4, 5+.
/// • Wrong answer: horizontal shake + haptic; user can retry.
/// • Correct answer: confetti burst + celebratory state.
///
/// BUG-010 fix: the card is wrapped in a max-width ConstrainedBox so
/// tablet renders don't look like a billboard.
/// BUG-018 fix: confetti bursts are throttled to one per [_QuizConstants.confettiCooldown].
/// BUG-037 fix: confetti duration is named, not magic.
class QuizCard extends ConsumerStatefulWidget {
  final QuizQuestion question;
  final ValueChanged<String> onAnswer;

  const QuizCard({
    super.key,
    required this.question,
    required this.onAnswer,
  });

  @override
  ConsumerState<QuizCard> createState() => _QuizCardState();
}

class _QuizCardState extends ConsumerState<QuizCard> {
  final _confettiCtrl =
      ConfettiController(duration: _QuizConstants.confettiDuration);
  DateTime? _lastConfettiAt;

  @override
  void dispose() {
    _confettiCtrl.dispose();
    super.dispose();
  }

  void _onWrong() {
    HapticFeedback.mediumImpact();
  }

  void _onCorrect() {
    HapticFeedback.heavyImpact();
    final now = DateTime.now();
    if (_lastConfettiAt == null ||
        now.difference(_lastConfettiAt!) >= _QuizConstants.confettiCooldown) {
      _confettiCtrl.play();
      _lastConfettiAt = now;
    }
  }

  @override
  Widget build(BuildContext context) {
    final quizState = ref.watch(quizControllerProvider);
    final isCorrect = quizState is QuizCorrect;
    final wrongSel = quizState is QuizWrong ? quizState.selected : null;
    final options = widget.question.options;
    final theme = Theme.of(context);

    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isCorrect
              ? AppColors.success
              : AppColors.primary.withValues(alpha: 0.15),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.psychology, color: AppColors.secondary),
              const SizedBox(width: 8),
              Text(
                AppStrings.quizTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            widget.question.question,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 18),
          ...options.asMap().entries.map(
                (e) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: OptionTile(
                    // BUG-010 follow-up: key is unique per question +
                    // option index, so two quizzes sharing option text
                    // can't collide and Flutter won't reuse the wrong
                    // OptionTile element across quizzes.
                    key: ValueKey(
                        'q_${widget.question.question}_opt_${e.key}_${wrongSel ?? ''}_${isCorrect ? 'ok' : 'pending'}'),
                    label: e.value,
                    index: e.key,
                    showResult: isCorrect || wrongSel != null,
                    isSelected: wrongSel == e.value,
                    isCorrect: e.value == widget.question.answer,
                    onTap: () {
                      final isRight = e.value == widget.question.answer;
                      if (isRight) {
                        _onCorrect();
                      } else {
                        _onWrong();
                      }
                      widget.onAnswer(e.value);
                    },
                  ),
                ),
              ),
          if (isCorrect)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.celebration,
                      color: AppColors.success, size: 20),
                  const SizedBox(width: 6),
                  Text(
                    AppStrings.correct,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            )
                .animate()
                .scale(duration: 400.ms, curve: Curves.elasticOut)
                .fadeIn(duration: 250.ms),
        ],
      ),
    );

    return Semantics(
      container: true,
      label: 'Quiz question: ${widget.question.question}',
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: _QuizConstants.maxCardWidth,
          ),
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              card
                  .animate(
                    key: ValueKey(
                        'shake_$wrongSel${isCorrect ? '_done' : ''}'),
                  )
                  .shake(
                    hz: 4,
                    offset: const Offset(12, 0),
                    duration: 400.ms,
                    curve: Curves.easeInOut,
                    delay: wrongSel != null && !isCorrect ? 0.ms : 9999.ms,
                  ),
              ConfettiWidget(
                confettiController: _confettiCtrl,
                blastDirection: 1.5708, // downward
                blastDirectionality: BlastDirectionality.explosive,
                emissionFrequency: 0.05,
                numberOfParticles: 24,
                gravity: 0.3,
                shouldLoop: false,
                colors: const [
                  AppColors.primary,
                  AppColors.secondary,
                  AppColors.accent,
                  AppColors.success,
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}