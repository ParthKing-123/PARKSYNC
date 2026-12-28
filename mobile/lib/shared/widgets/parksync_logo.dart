import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

/// Custom ParkSync Logo Mark
/// Clean black rounded square featuring a geometric white "P" synced with
/// a minimalist front-car silhouette and ParkSync yellow location pin.
class ParkSyncLogoMark extends StatelessWidget {
  final double size;
  const ParkSyncLogoMark({super.key, this.size = 112});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF0A0A0A),
        borderRadius: BorderRadius.circular(size * 0.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: size * 0.24,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      child: CustomPaint(
        size: Size(size, size),
        painter: _ParkSyncLogoPainter(),
      ),
    );
  }
}

class _ParkSyncLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Subtle yellow sync arc hugging top-right of the P
    final syncPaint = Paint()
      ..color = AppTheme.yellow
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.042
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.44), width: w * 0.58, height: h * 0.58),
      -1.15,
      1.35,
      false,
      syncPaint,
    );

    // 2. Crisp white geometric "P" shape
    final whitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final pPath = Path()
      ..moveTo(w * 0.28, h * 0.26)
      ..lineTo(w * 0.52, h * 0.26)
      ..cubicTo(w * 0.69, h * 0.26, w * 0.72, h * 0.36, w * 0.72, h * 0.44)
      ..cubicTo(w * 0.72, h * 0.53, w * 0.66, h * 0.60, w * 0.51, h * 0.60)
      ..lineTo(w * 0.38, h * 0.60)
      ..lineTo(w * 0.38, h * 0.74)
      ..quadraticBezierTo(w * 0.38, h * 0.78, w * 0.33, h * 0.78)
      ..quadraticBezierTo(w * 0.28, h * 0.78, w * 0.28, h * 0.74)
      ..close();
    canvas.drawPath(pPath, whitePaint);

    // 3. Cut-out bowl inside "P" (black) holding a sleek minimal car front
    final bgPaint = Paint()
      ..color = const Color(0xFF0A0A0A)
      ..style = PaintingStyle.fill;

    final bowl = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.37, h * 0.33, w * 0.26, h * 0.20),
      topLeft: Radius.circular(w * 0.04),
      bottomLeft: Radius.circular(w * 0.04),
      topRight: Radius.circular(w * 0.10),
      bottomRight: Radius.circular(w * 0.10),
    );
    canvas.drawRRect(bowl, bgPaint);

    // Minimal white car silhouette inside the bowl
    final carRoof = Path()
      ..moveTo(w * 0.425, h * 0.42)
      ..lineTo(w * 0.445, h * 0.365)
      ..lineTo(w * 0.555, h * 0.365)
      ..lineTo(w * 0.575, h * 0.42)
      ..close();
    canvas.drawPath(carRoof, whitePaint);

    final carBody = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.405, h * 0.415, w * 0.19, h * 0.068),
      Radius.circular(w * 0.02),
    );
    canvas.drawRRect(carBody, whitePaint);

    // Wheels
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.42, h * 0.478, w * 0.035, h * 0.028),
        Radius.circular(w * 0.008),
      ),
      whitePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.545, h * 0.478, w * 0.035, h * 0.028),
        Radius.circular(w * 0.008),
      ),
      whitePaint,
    );

    // Windshield cutout
    final glass = Path()
      ..moveTo(w * 0.445, h * 0.412)
      ..lineTo(w * 0.456, h * 0.382)
      ..lineTo(w * 0.544, h * 0.382)
      ..lineTo(w * 0.555, h * 0.412)
      ..close();
    canvas.drawPath(glass, bgPaint);

    // Headlights (subtle yellow glow dots)
    final lightPaint = Paint()..color = AppTheme.yellow;
    canvas.drawCircle(Offset(w * 0.435, h * 0.448), w * 0.013, lightPaint);
    canvas.drawCircle(Offset(w * 0.565, h * 0.448), w * 0.013, lightPaint);

    // 4. ParkSync Yellow Location Pin nestled below the P curve
    final pinCx = w * 0.535;
    final pinCy = h * 0.705;
    final pinR = w * 0.065;
    final pinPath = Path()
      ..moveTo(pinCx, pinCy + pinR * 1.65)
      ..cubicTo(
        pinCx - pinR * 0.9,
        pinCy + pinR * 0.65,
        pinCx - pinR,
        pinCy - pinR * 0.2,
        pinCx - pinR,
        pinCy - pinR * 0.25,
      )
      ..arcToPoint(
        Offset(pinCx + pinR, pinCy - pinR * 0.25),
        radius: Radius.circular(pinR),
        clockwise: true,
      )
      ..cubicTo(
        pinCx + pinR,
        pinCy - pinR * 0.2,
        pinCx + pinR * 0.9,
        pinCy + pinR * 0.65,
        pinCx,
        pinCy + pinR * 1.65,
      )
      ..close();

    canvas.drawPath(pinPath, lightPaint);
    canvas.drawCircle(Offset(pinCx, pinCy - pinR * 0.22), pinR * 0.36, bgPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Brand wordmark: **Park** (black) **Sync** (ParkSync Yellow)
class ParkSyncWordmark extends StatelessWidget {
  final double fontSize;
  const ParkSyncWordmark({super.key, this.fontSize = 26});

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    return RichText(
      text: TextSpan(
        style: GoogleFonts.plusJakartaSans(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
          height: 1.1,
        ),
        children: [
          TextSpan(
            text: 'Park',
            style: TextStyle(color: isDark ? AppTheme.white : AppTheme.ink),
          ),
          const TextSpan(text: 'Sync', style: TextStyle(color: AppTheme.yellow)),
        ],
      ),
    );
  }
}
