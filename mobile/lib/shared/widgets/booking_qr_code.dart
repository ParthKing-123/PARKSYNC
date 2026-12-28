import 'package:flutter/material.dart';

/// Crisp deterministic QR-style entry pass widget rendered via CustomPainter.
/// Every booking reference produces its own unique, consistent 21x21 pattern
/// with real 7x7 finder patterns and timing tracks.
class BookingQrCode extends StatelessWidget {
  final String data;
  final double size;
  final Color moduleColor;
  final Color backgroundColor;

  const BookingQrCode({
    super.key,
    required this.data,
    this.size = 148,
    this.moduleColor = const Color(0xFF111111),
    this.backgroundColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size + 20,
      height: size + 20,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: CustomPaint(
        size: Size.square(size),
        painter: _QrMatrixPainter(data: data, color: moduleColor),
      ),
    );
  }
}

class _QrMatrixPainter extends CustomPainter {
  final String data;
  final Color color;
  static const int _n = 21;

  const _QrMatrixPainter({required this.data, required this.color});

  int _seedHash(String input) {
    int h = 0x811c9dc5;
    for (int i = 0; i < input.length; i++) {
      h ^= input.codeUnitAt(i);
      h = (h * 0x01000193) & 0x7fffffff;
    }
    return h == 0 ? 1234567 : h;
  }

  bool _isFinderRegion(int r, int c) {
    final topLeft = r < 8 && c < 8;
    final topRight = r < 8 && c >= _n - 8;
    final bottomLeft = r >= _n - 8 && c < 8;
    return topLeft || topRight || bottomLeft;
  }

  void _drawFinder(Canvas canvas, Paint paint, double cell, int originR, int originC) {
    final x = originC * cell;
    final y = originR * cell;
    // Outer 7x7 square
    canvas.drawRect(Rect.fromLTWH(x, y, 7 * cell, 7 * cell), paint);
    // White inner 5x5
    final white = Paint()..color = Colors.white;
    canvas.drawRect(Rect.fromLTWH(x + cell, y + cell, 5 * cell, 5 * cell), white);
    // Solid center 3x3
    canvas.drawRect(Rect.fromLTWH(x + 2 * cell, y + 2 * cell, 3 * cell, 3 * cell), paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _n;
    final paint = Paint()..color = color;

    // 3 corner finder patterns
    _drawFinder(canvas, paint, cell, 0, 0);
    _drawFinder(canvas, paint, cell, 0, _n - 7);
    _drawFinder(canvas, paint, cell, _n - 7, 0);

    // Timing patterns (row 6 and col 6)
    for (int i = 8; i < _n - 8; i++) {
      if (i.isEven) {
        canvas.drawRect(Rect.fromLTWH(i * cell, 6 * cell, cell, cell), paint);
        canvas.drawRect(Rect.fromLTWH(6 * cell, i * cell, cell, cell), paint);
      }
    }

    // Deterministic data modules from booking reference hash
    int state = _seedHash(data);
    for (int r = 0; r < _n; r++) {
      for (int c = 0; c < _n; c++) {
        if (_isFinderRegion(r, c) || r == 6 || c == 6) continue;
        // LCG step mixed with coordinates so pattern looks dense & balanced
        state = ((state * 1103515245) + 12345 + r * 31 + c * 17) & 0x7fffffff;
        final bit = ((state >> 16) ^ (r + c)) & 1;
        if (bit == 1) {
          canvas.drawRect(
            Rect.fromLTWH(c * cell, r * cell, cell * 0.96, cell * 0.96),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrMatrixPainter oldDelegate) =>
      oldDelegate.data != data || oldDelegate.color != color;
}
