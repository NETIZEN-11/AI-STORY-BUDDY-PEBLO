import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';

/// Single answer option. Pure stateless widget that exposes a clean
/// callback when tapped. Visual feedback (correct/wrong) is driven by
/// the parent so the option doesn't know about quiz state.
///
/// Sized larger than a typical settings-list tile so kids can tap
/// easily on first try.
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
  // Stable palette per tile index — modulo keeps any-N support.
  static const _palette = <Color>[
    AppColors.primary,
    AppColors.secondary,
    AppColors.accent,
    AppColors.softPink,
    AppColors.mintGreen,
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
    // BUG-H fix: use the theme surface color as the default tile fill
    // instead of hardcoded Colors.white.  In dark mode the scaffold
    // surface is a deep purple (~#1F1B3A); white tiles on that surface
    // were jarring and broke the dark-theme contract.
    final theme = Theme.of(context);
    Color borderColor = _accent.withValues(alpha: 0.55);
    Color fillColor = theme.colorScheme.surface;
    Color textColor = theme.colorScheme.onSurface;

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
        borderRadius: BorderRadius.circular(22),
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: borderColor, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: borderColor.withValues(alpha: 0.18),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  String.fromCharCode(65 + widget.index),
                  style: TextStyle(
                    color: _accent,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  widget.label,
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ),
              if (widget.showResult && widget.isCorrect)
                const Icon(Icons.check_circle,
                    color: AppColors.success, size: 26),
              if (widget.showResult && widget.isSelected && !widget.isCorrect)
                const Icon(Icons.cancel, color: AppColors.error, size: 26),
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
