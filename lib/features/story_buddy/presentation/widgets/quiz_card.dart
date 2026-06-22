import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/quiz.dart';
import '../../../../l10n/app_localizations.dart';
import '../providers/quiz_provider.dart';
import 'option_tile.dart';

/// Magic constants kept in one place so designers can tune the feel
/// without hunting through widget code.
class _QuizConstants {
  static const Duration confettiDuration = Duration(milliseconds: 1200);
  static const double maxCardWidth = 480;
}

/// Data-driven quiz card.
///
/// • Renders 2..N options from the JSON `options` list — works for 3, 4, 5+.
/// • Wrong answer: horizontal shake + haptic; user can retry.
/// • Correct answer: confetti burst + celebratory state, then auto-advance
///   to the next question. On the FINAL question we hold on the
///   celebration screen so the user can enjoy it.
class QuizCard extends ConsumerStatefulWidget {
  final QuizQuestion question;
  final ValueChanged<String> onAnswer;
  final bool isFinal;
  final VoidCallback? onNext;
  final int currentIndex;
  final int totalCount;

  const QuizCard({
    super.key,
    required this.question,
    required this.onAnswer,
    required this.currentIndex,
    required this.totalCount,
    this.isFinal = false,
    this.onNext,
  });

  @override
  ConsumerState<QuizCard> createState() => _QuizCardState();
}

class _QuizCardState extends ConsumerState<QuizCard> {
  final _confettiCtrl =
      ConfettiController(duration: _QuizConstants.confettiDuration);
  bool _confettiPlayed = false;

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
    if (!_confettiPlayed) {
      _confettiCtrl.play();
      _confettiPlayed = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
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
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isCorrect
              ? AppColors.success
              : AppColors.primary.withValues(alpha: 0.18),
          width: 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Progress pill: "Question 1 of 4"
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              l.quizProgress(
                widget.currentIndex + 1,
                widget.totalCount,
              ),
              style: theme.textTheme.labelLarge?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.psychology,
                  color: AppColors.secondary, size: 28),
              const SizedBox(width: 10),
              Text(
                l.quizTitle,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            widget.question.question,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.35,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 18),
          ...options.asMap().entries.map(
                (e) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: OptionTile(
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
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.celebration,
                      color: AppColors.success, size: 26),
                  const SizedBox(width: 8),
                  Text(
                    l.correct,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
            )
                .animate()
                .scale(duration: 450.ms, curve: Curves.elasticOut)
                .fadeIn(duration: 250.ms),
          if (isCorrect && !widget.isFinal && widget.onNext != null) ...[
            const SizedBox(height: 14),
            Center(
              child: FilledButton.tonalIcon(
                onPressed: widget.onNext,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(l.nextQuestion),
                style: FilledButton.styleFrom(
                  backgroundColor:
                      AppColors.primary.withValues(alpha: 0.12),
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 22, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ),
          ],
          if (isCorrect && widget.isFinal)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Center(
                child: Text(
                  l.allDone,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
              )
                  .animate()
                  .fadeIn(duration: 350.ms)
                  .slideY(begin: 0.2, end: 0, curve: Curves.easeOutBack),
            ),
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
                numberOfParticles: 28,
                gravity: 0.3,
                shouldLoop: false,
                colors: const [
                  AppColors.primary,
                  AppColors.secondary,
                  AppColors.accent,
                  AppColors.success,
                  AppColors.softPink,
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
