import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';

/// Single answer option. Pure stateless widget that exposes a clean
/// callback when tapped. Visual feedback (correct/wrong) is driven by
/// the parent so the option doesn't know about quiz state.
///
/// BUG-011 fix: the tile is wrapped in [Semantics] so screen readers
/// announce the option text and the result state ("wrong", "correct",
/// or neutral).
class OptionTile extends StatefulWidget {
  final String label;
  final int index;
  final bool isCorrect;
  final bool isSelected;
  final bool showResult;
  final VoidCallback onTap;

  const OptionTile({
    super.key,
    required this.label,
    required this.index,
    required this.onTap,
    this.isCorrect = false,
    this.isSelected = false,
    this.showResult = false,
  });

  @override
  State<OptionTile> createState() => _OptionTileState();
}

class _OptionTileState extends State<OptionTile> {
  static const _palette = [
    AppColors.primary,
    AppColors.secondary,
    AppColors.accent,
    Color(0xFFFF8FA3),
    Color(0xFF8BC34A),
  ];

  Color get _accent => _palette[widget.index % _palette.length];

  String _semanticsHint() {
    if (!widget.showResult) return 'Answer option';
    if (widget.isCorrect) return 'Correct answer';
    if (widget.isSelected) return 'Wrong answer';
    return 'Not the correct answer';
  }

  @override
  Widget build(BuildContext context) {
    Color borderColor = _accent.withValues(alpha: 0.6);
    Color fillColor = Colors.white;
    Color textColor = AppColors.textPrimary;

    if (widget.showResult) {
      if (widget.isCorrect) {
        borderColor = AppColors.success;
        fillColor = AppColors.success.withValues(alpha: 0.15);
        textColor = AppColors.success;
      } else if (widget.isSelected) {
        borderColor = AppColors.error;
        fillColor = AppColors.error.withValues(alpha: 0.12);
        textColor = AppColors.error;
      }
    }

    final tile = Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor, width: 2),
            boxShadow: [
              BoxShadow(
                color: borderColor.withValues(alpha: 0.15),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  String.fromCharCode(65 + widget.index),
                  style: TextStyle(
                    color: _accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  widget.label,
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
              if (widget.showResult && widget.isCorrect)
                const Icon(Icons.check_circle, color: AppColors.success),
              if (widget.showResult && widget.isSelected && !widget.isCorrect)
                const Icon(Icons.cancel, color: AppColors.error),
            ],
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      label: widget.label,
      hint: _semanticsHint(),
      selected: widget.isSelected,
      child: tile,
    );
  }
}