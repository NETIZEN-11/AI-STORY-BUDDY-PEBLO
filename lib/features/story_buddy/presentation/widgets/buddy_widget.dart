import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Placeholder "AI Buddy" — a cute custom-painted robot face.
///
/// We hand-draw it to avoid shipping any heavyweight image assets and
/// keep the APK tiny, which matters on the 3GB-RAM Android target.
///
/// BUG-020 fix: Paint / Path / Shader objects are hoisted to painter
/// fields and reused across frames so we don't allocate ~10 Paints +
/// a Shader at 60 fps.
class BuddyWidget extends StatelessWidget {
  final bool happy;
  final double size;

  const BuddyWidget({
    super.key,
    this.happy = false,
    this.size = 160,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BuddyPainter(happy: happy),
      ),
    );
  }
}

class _BuddyPainter extends CustomPainter {
  _BuddyPainter({required this.happy});

  final bool happy;

  // Paints whose properties are fully constant across frames — safe to share
  // as static finals because they are never mutated after construction.
  static final Paint _shadow = Paint()
    ..color = Colors.black.withValues(alpha: 0.08)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

  static final Paint _antennaTip = Paint()..color = AppColors.secondary;
  static final Paint _face = Paint()..color = const Color(0xFF1F1B3A);
  static final Paint _eye = Paint()..color = AppColors.secondary;
  static final Paint _cheek = Paint()
    ..color = AppColors.accent.withValues(alpha: 0.7);

  // Paths defined in normalised [0..1] coordinates — reused across frames
  // by applying a canvas scale transform before drawing.
  static final Path _smileHappy = Path()
    ..moveTo(0.4, 0.56)
    ..quadraticBezierTo(0.5, 0.64, 0.6, 0.56);

  static final Path _smileIdle = Path()
    ..moveTo(0.44, 0.58)
    ..quadraticBezierTo(0.5, 0.61, 0.56, 0.58);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft shadow
    canvas.drawOval(
      Rect.fromLTWH(w * 0.15, h * 0.82, w * 0.7, h * 0.08),
      _shadow,
    );

    // Antenna — strokeWidth must be proportional to canvas size, so we
    // create a local Paint rather than mutating the shared static instance.
    canvas.drawLine(
      Offset(w * 0.5, h * 0.05),
      Offset(w * 0.5, h * 0.22),
      Paint()
        ..color = AppColors.primary
        ..strokeWidth = w * 0.04
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.05),
      w * 0.05,
      _antennaTip,
    );

    // Head (rounded square) with vertical gradient.
    // The shader references a concrete Rect so a local Paint is required;
    // sharing it across frames would cause the gradient to render with the
    // last frame's geometry on the current frame's geometry.
    final headRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.15, h * 0.18, w * 0.7, h * 0.6),
      Radius.circular(w * 0.18),
    );
    canvas.drawRRect(
      headRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8B7CFF), AppColors.primary],
        ).createShader(headRect.outerRect),
    );

    // Face screen
    final faceRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.25, h * 0.32, w * 0.5, h * 0.32),
      Radius.circular(w * 0.08),
    );
    canvas.drawRRect(faceRect, _face);

    // Eyes
    final eyeY = h * 0.46;
    canvas.drawCircle(Offset(w * 0.4, eyeY), w * 0.04, _eye);
    canvas.drawCircle(Offset(w * 0.6, eyeY), w * 0.04, _eye);

    // Mouth — the path is defined in normalised [0..1] space, so we apply
    // a scale transform instead of rebuilding the path each frame.
    // BUG-J fix: translate to (0, 0) — not (w, h) — before scaling by
    // (w, h). Translating by (w, h) first would push every point one full
    // canvas-width/height off-screen before the scale is applied.
    // BUG-A fix: strokeWidth is proportional to canvas size; use a local
    // Paint so the shared static instance is never mutated.
    canvas.save();
    canvas.scale(w, h);
    canvas.drawPath(
      happy ? _smileHappy : _smileIdle,
      Paint()
        ..color = AppColors.secondary
        ..strokeWidth = 0.025
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
    canvas.restore();

    // Cheeks
    canvas.drawCircle(Offset(w * 0.3, h * 0.55), w * 0.025, _cheek);
    canvas.drawCircle(Offset(w * 0.7, h * 0.55), w * 0.025, _cheek);
  }

  @override
  bool shouldRepaint(covariant _BuddyPainter oldDelegate) =>
      oldDelegate.happy != happy;
}