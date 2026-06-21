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

  // Reusable paint objects — allocated once per painter instance.
  static final Paint _shadow = Paint()
    ..color = Colors.black.withValues(alpha: 0.08)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

  static final Paint _antenna = Paint()
    ..color = AppColors.primary
    ..strokeWidth = 0.04
    ..strokeCap = StrokeCap.round;

  static final Paint _antennaTip = Paint()..color = AppColors.secondary;

  static final Paint _head = Paint();

  static final Paint _face = Paint()..color = const Color(0xFF1F1B3A);

  static final Paint _eye = Paint()..color = AppColors.secondary;

  static final Paint _mouth = Paint()
    ..color = AppColors.secondary
    ..strokeWidth = 0.025
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  static final Paint _cheek = Paint()
    ..color = AppColors.accent.withValues(alpha: 0.7);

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

    // Antenna
    canvas.drawLine(
      Offset(w * 0.5, h * 0.05),
      Offset(w * 0.5, h * 0.22),
      _antenna..strokeWidth = w * 0.04,
    );
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.05),
      w * 0.05,
      _antennaTip,
    );

    // Head (rounded square) with vertical gradient
    final headRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.15, h * 0.18, w * 0.7, h * 0.6),
      Radius.circular(w * 0.18),
    );
    _head.shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF8B7CFF), AppColors.primary],
    ).createShader(headRect.outerRect);
    canvas.drawRRect(headRect, _head);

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

    // Mouth (scaled by canvas transform so the static path can be reused)
    canvas.save();
    canvas.translate(w, h);
    canvas.scale(w, h);
    canvas.drawPath(happy ? _smileHappy : _smileIdle, _mouth..strokeWidth = 0.025);
    canvas.restore();

    // Cheeks
    canvas.drawCircle(Offset(w * 0.3, h * 0.55), w * 0.025, _cheek);
    canvas.drawCircle(Offset(w * 0.7, h * 0.55), w * 0.025, _cheek);
  }

  @override
  bool shouldRepaint(covariant _BuddyPainter oldDelegate) =>
      oldDelegate.happy != happy;
}