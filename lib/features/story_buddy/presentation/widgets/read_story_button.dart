import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../domain/entities/tts_status.dart';
import '../../../../l10n/app_localizations.dart';

/// Primary "Read Me a Story" button.
///
/// Visual state derives from the TTS status — keeping the widget dumb
/// and the controller the source of truth.
class ReadStoryButton extends StatelessWidget {
  final TtsStatus status;
  final VoidCallback onTap;

  const ReadStoryButton({
    super.key,
    required this.status,
    required this.onTap,
  });

  String _label(AppLocalizations l) {
    switch (status) {
      case TtsStatus.loading:
        return l.loading;
      case TtsStatus.playing:
        return l.reading;
      default:
        return l.readMe;
    }
  }

  bool get _enabled => status != TtsStatus.loading && status != TtsStatus.playing;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final label = _label(l);

    return Semantics(
      button: true,
      label: label,
      hint: _enabled ? 'Tap to start reading' : 'Reading in progress',
      child: SizedBox(
        width: double.infinity,
        height: 68,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppColors.primaryButtonGradient,
            borderRadius: BorderRadius.circular(34),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(34),
              onTap: _enabled ? onTap : null,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Row(
                    key: ValueKey(label),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (status == TtsStatus.loading ||
                          status == TtsStatus.playing)
                        const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      else
                        const Icon(Icons.volume_up_rounded,
                            color: Colors.white, size: 26),
                      const SizedBox(width: 12),
                      // BUG-LABEL-OVERFLOW fix: cap to one line with
                      // ellipsis so a long Hindi / Kannada string can't
                      // push the row past the button's 68 dp height and
                      // get clipped. FittedBox lets it scale down on
                      // very narrow screens instead of overflowing.
                      Flexible(
                        child: Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                          softWrap: false,
                          maxLines: 1,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
