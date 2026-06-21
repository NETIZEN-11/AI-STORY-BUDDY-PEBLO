import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../domain/entities/tts_status.dart';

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

  String get _label {
    switch (status) {
      case TtsStatus.loading:
        return 'Loading...';
      case TtsStatus.playing:
        return 'Reading...';
      default:
        return 'Read Me a Story';
    }
  }

  bool get _enabled => status != TtsStatus.loading && status != TtsStatus.playing;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: _label,
      child: SizedBox(
        width: double.infinity,
        height: 64,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppColors.primaryButtonGradient,
            borderRadius: BorderRadius.circular(32),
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
              borderRadius: BorderRadius.circular(32),
              onTap: _enabled ? onTap : null,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Row(
                    key: ValueKey(_label),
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
                      Text(
                        _label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          letterSpacing: 0.3,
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
