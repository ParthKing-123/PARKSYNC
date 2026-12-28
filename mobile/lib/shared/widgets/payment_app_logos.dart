import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Crisp vector brand logos for the 4 supported UPI apps:
/// Google Pay, PhonePe, BharatPe, and super.money.
class GPayLogo extends StatelessWidget {
  final double size;
  const GPayLogo({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.26),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: CustomPaint(painter: _GoogleGPainter()),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.39;
    final sw = size.width * 0.22;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);

    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.butt;

    // Red top arc
    canvas.drawArc(rect, -math.pi * 0.78, math.pi * 0.56, false, base..color = const Color(0xFFEA4335));
    // Yellow left arc
    canvas.drawArc(rect, math.pi * 0.78, math.pi * 0.46, false, base..color = const Color(0xFFFBBC05));
    // Green bottom arc
    canvas.drawArc(rect, math.pi * 0.22, math.pi * 0.56, false, base..color = const Color(0xFF34A853));
    // Blue right arc
    canvas.drawArc(rect, -math.pi * 0.06, math.pi * 0.30, false, base..color = const Color(0xFF4285F4));

    // Blue horizontal crossbar
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTRB(cx - sw * 0.05, cy - sw * 0.52, cx + r + sw * 0.48, cy + sw * 0.42),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class PhonePeLogo extends StatelessWidget {
  final double size;
  const PhonePeLogo({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF5F259F),
        borderRadius: BorderRadius.circular(size * 0.26),
      ),
      alignment: Alignment.center,
      child: Text(
        'पे',
        style: GoogleFonts.notoSansDevanagari(
          fontSize: size * 0.54,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          height: 1.0,
        ),
      ),
    );
  }
}

class BharatPeLogo extends StatelessWidget {
  final double size;
  const BharatPeLogo({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.26),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: CustomPaint(painter: _BharatPePainter()),
    );
  }
}

class _BharatPePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Stylized BharatPe angled teal + navy + coral "B" ribbon mark
    final teal = Path()
      ..moveTo(w * 0.18, h * 0.12)
      ..lineTo(w * 0.62, h * 0.12)
      ..lineTo(w * 0.42, h * 0.48)
      ..lineTo(w * 0.18, h * 0.48)
      ..close();
    canvas.drawPath(teal, Paint()..color = const Color(0xFF00B9F1));

    final navy = Path()
      ..moveTo(w * 0.46, h * 0.26)
      ..lineTo(w * 0.80, h * 0.26)
      ..quadraticBezierTo(w * 0.90, h * 0.42, w * 0.72, h * 0.56)
      ..lineTo(w * 0.36, h * 0.56)
      ..close();
    canvas.drawPath(navy, Paint()..color = const Color(0xFF012B72));

    final coral = Path()
      ..moveTo(w * 0.18, h * 0.52)
      ..lineTo(w * 0.72, h * 0.52)
      ..quadraticBezierTo(w * 0.92, h * 0.68, w * 0.66, h * 0.88)
      ..lineTo(w * 0.18, h * 0.88)
      ..close();
    canvas.drawPath(coral, Paint()..color = const Color(0xFFEF4E4E));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class SuperMoneyLogo extends StatelessWidget {
  final double size;
  const SuperMoneyLogo({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF141414), Color(0xFF262626)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.26),
        border: Border.all(color: const Color(0xFFFFD600), width: 1.5),
      ),
      alignment: Alignment.center,
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: 's',
              style: GoogleFonts.plusJakartaSans(
                fontSize: size * 0.46,
                fontWeight: FontWeight.w900,
                color: const Color(0xFFFFD600),
                height: 1.0,
              ),
            ),
            TextSpan(
              text: '₹',
              style: GoogleFonts.plusJakartaSans(
                fontSize: size * 0.34,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                height: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
