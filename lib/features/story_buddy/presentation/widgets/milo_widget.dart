import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Hand-painted kitten ("Milo") to give the story a friendly face.
///
/// Tiny enough to sit beside the story card on the first reveal, animated
/// in with a bounce. We avoid shipping any image assets so the APK stays
/// small for the 3 GB-RAM Android target.
///
/// Painter reuses static Paint objects across frames to keep allocations
/// low during the reveal animation.
class MiloWidget extends StatelessWidget {
  final double size;
  const MiloWidget({super.key, this.size = 110});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _MiloPainter()),
    );
  }
}

class _MiloPainter extends CustomPainter {
  // Paints with fully constant properties — safe to share as static finals
  // because they are never mutated after construction.
  static final Paint _body = Paint()..color = const Color(0xFFFFC97A);
  static final Paint _belly = Paint()..color = const Color(0xFFFFE9C4);
  static final Paint _ear = Paint()..color = const Color(0xFFE2A85F);
  static final Paint _innerEar = Paint()..color = const Color(0xFFFFB1B1);
  static final Paint _eye = Paint()..color = const Color(0xFF1F1B3A);
  static final Paint _eyeShine = Paint()..color = Colors.white;
  static final Paint _nose = Paint()..color = const Color(0xFFE57399);
  static final Paint _collarDot = Paint()..color = AppColors.secondary;

  // BUG-B fix: _mouth and _whisker had their strokeWidth set to tiny
  // absolute values (0.018 px and 0.008 px) via static final Paints that
  // are shared across all paint() calls.  At 110 dp the mouth and whiskers
  // were effectively invisible (sub-pixel strokes).  We now create fresh
  // Paints inside paint() with strokeWidths that are a fraction of the
  // actual canvas size so they scale correctly at every density / size.
  // The static finals are removed entirely to prevent accidental mutation.
  Paint _makeMouthPaint(double w) => Paint()
    ..color = const Color(0xFF1F1B3A)
    ..strokeWidth = w * 0.018
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  Paint _makeWhiskerPaint(double w) => Paint()
    ..color = const Color(0xFF1F1B3A).withValues(alpha: 0.55)
    ..strokeWidth = w * 0.012
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    // Build size-proportional paints once per frame.
    final mouthPaint = _makeMouthPaint(w);
    final whiskerPaint = _makeWhiskerPaint(w);

    // Tail (drawn behind body).
    final tail = Path()
      ..moveTo(w * 0.18, h * 0.72)
      ..quadraticBezierTo(w * 0.05, h * 0.55, w * 0.10, h * 0.40);
    canvas.drawPath(
      tail,
      Paint()
        ..color = const Color(0xFFFFC97A)
        ..strokeWidth = w * 0.10
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    // Body (rounded oval).
    canvas.drawOval(
      Rect.fromLTWH(w * 0.18, h * 0.55, w * 0.64, h * 0.40),
      _body,
    );

    // Belly highlight.
    canvas.drawOval(
      Rect.fromLTWH(w * 0.30, h * 0.66, w * 0.40, h * 0.24),
      _belly,
    );

    // Head (circle).
    final headCenter = Offset(cx, h * 0.36);
    final headRadius = w * 0.26;
    canvas.drawCircle(headCenter, headRadius, _body);
    // Subtle head shading.
    canvas.drawCircle(
      Offset(cx + w * 0.06, h * 0.40),
      headRadius * 0.85,
      Paint()..color = const Color(0xFFE2A85F).withValues(alpha: 0.25),
    );

    // Ears (two triangles).
    final earLeft = Path()
      ..moveTo(w * 0.30, h * 0.18)
      ..lineTo(w * 0.22, h * 0.40)
      ..lineTo(w * 0.42, h * 0.30)
      ..close();
    final earRight = Path()
      ..moveTo(w * 0.70, h * 0.18)
      ..lineTo(w * 0.78, h * 0.40)
      ..lineTo(w * 0.58, h * 0.30)
      ..close();
    canvas.drawPath(earLeft, _ear);
    canvas.drawPath(earRight, _ear);
    // Inner ears.
    final innerEarLeft = Path()
      ..moveTo(w * 0.33, h * 0.24)
      ..lineTo(w * 0.29, h * 0.36)
      ..lineTo(w * 0.40, h * 0.31)
      ..close();
    final innerEarRight = Path()
      ..moveTo(w * 0.67, h * 0.24)
      ..lineTo(w * 0.71, h * 0.36)
      ..lineTo(w * 0.60, h * 0.31)
      ..close();
    canvas.drawPath(innerEarLeft, _innerEar);
    canvas.drawPath(innerEarRight, _innerEar);

    // Eyes.
    final eyeY = h * 0.36;
    canvas.drawCircle(Offset(w * 0.40, eyeY), w * 0.022, _eye);
    canvas.drawCircle(Offset(w * 0.60, eyeY), w * 0.022, _eye);
    canvas.drawCircle(Offset(w * 0.41, eyeY - w * 0.008), w * 0.008, _eyeShine);
    canvas.drawCircle(Offset(w * 0.61, eyeY - w * 0.008), w * 0.008, _eyeShine);

    // Nose (tiny triangle).
    final nose = Path()
      ..moveTo(w * 0.50, h * 0.41)
      ..lineTo(w * 0.47, h * 0.43)
      ..lineTo(w * 0.53, h * 0.43)
      ..close();
    canvas.drawPath(nose, _nose);

    // Mouth (small smile).
    final mouth = Path()
      ..moveTo(w * 0.50, h * 0.43)
      ..quadraticBezierTo(w * 0.45, h * 0.47, w * 0.42, h * 0.45)
      ..moveTo(w * 0.50, h * 0.43)
      ..quadraticBezierTo(w * 0.55, h * 0.47, w * 0.58, h * 0.45);
    canvas.drawPath(mouth, mouthPaint);

    // Whiskers (3 each side).
    canvas.drawLine(
      Offset(w * 0.40, h * 0.43),
      Offset(w * 0.20, h * 0.41),
      whiskerPaint,
    );
    canvas.drawLine(
      Offset(w * 0.40, h * 0.44),
      Offset(w * 0.18, h * 0.45),
      whiskerPaint,
    );
    canvas.drawLine(
      Offset(w * 0.40, h * 0.45),
      Offset(w * 0.22, h * 0.49),
      whiskerPaint,
    );
    canvas.drawLine(
      Offset(w * 0.60, h * 0.43),
      Offset(w * 0.80, h * 0.41),
      whiskerPaint,
    );
    canvas.drawLine(
      Offset(w * 0.60, h * 0.44),
      Offset(w * 0.82, h * 0.45),
      whiskerPaint,
    );
    canvas.drawLine(
      Offset(w * 0.60, h * 0.45),
      Offset(w * 0.78, h * 0.49),
      whiskerPaint,
    );

    // Collar.
    final collarRect = Rect.fromLTWH(w * 0.34, h * 0.55, w * 0.32, h * 0.06);
    canvas.drawArc(collarRect, 3.14159, 3.14159, false,
        Paint()
          ..color = AppColors.primary
          ..strokeWidth = h * 0.04
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round);
    // Tag (bell).
    canvas.drawCircle(Offset(cx, h * 0.62), w * 0.05, _collarDot);
    canvas.drawCircle(Offset(cx, h * 0.62), w * 0.025,
        Paint()..color = const Color(0xFFE2A85F));
  }

  @override
  bool shouldRepaint(covariant _MiloPainter oldDelegate) => false;
}