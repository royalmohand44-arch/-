import 'package:flutter/material.dart';

/// Ornate Islamic Surah cartouche banner drawn procedurally via CustomPainter
/// with double gold frames, scalloped medallions, and classic Mushaf symmetry.
class SurahCartoucheBanner extends StatelessWidget {
  final String surahName;
  final int surahNumber;
  final Color inkColor;
  final Color goldColor;
  final Color paperColor;
  final double height;

  const SurahCartoucheBanner({
    super.key,
    required this.surahName,
    required this.surahNumber,
    required this.inkColor,
    required this.goldColor,
    required this.paperColor,
    this.height = 46,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _SurahCartouchePainter(
          ink: inkColor,
          gold: goldColor,
          paper: paperColor,
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 54),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'سُورَةُ $surahName',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'UthmanicHafs',
                  fontSize: 20,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: inkColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SurahCartouchePainter extends CustomPainter {
  final Color ink;
  final Color gold;
  final Color paper;

  _SurahCartouchePainter({
    required this.ink,
    required this.gold,
    required this.paper,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final midY = h / 2;

    // Subtle warm paper tint behind the cartouche
    final outerRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(2, 2, w - 4, h - 4),
      const Radius.circular(10),
    );
    canvas.drawRRect(
      outerRect,
      Paint()..color = gold.withValues(alpha: 0.09),
    );

    // Outer double gold frame
    canvas.drawRRect(
      outerRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = gold.withValues(alpha: 0.85),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(6, 6, w - 12, h - 12),
        const Radius.circular(7),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = ink.withValues(alpha: 0.25),
    );

    // Inner pointed cartouche plaque framing the Surah title
    final leftX = 36.0;
    final rightX = w - 36.0;
    final plaque = Path()
      ..moveTo(leftX + 12, 8)
      ..lineTo(rightX - 12, 8)
      ..quadraticBezierTo(rightX, 8, rightX + 8, midY)
      ..quadraticBezierTo(rightX, h - 8, rightX - 12, h - 8)
      ..lineTo(leftX + 12, h - 8)
      ..quadraticBezierTo(leftX, h - 8, leftX - 8, midY)
      ..quadraticBezierTo(leftX, 8, leftX + 12, 8)
      ..close();

    canvas.drawPath(plaque, Paint()..color = paper.withValues(alpha: 0.82));
    canvas.drawPath(
      plaque,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = gold.withValues(alpha: 0.78),
    );

    // Decorative 8-point rosettes on both ends
    _drawRosette(canvas, Offset(21, midY), 9.5);
    _drawRosette(canvas, Offset(w - 21, midY), 9.5);
  }

  void _drawRosette(Canvas canvas, Offset center, double r) {
    final fill = Paint()..color = gold.withValues(alpha: 0.22);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = gold.withValues(alpha: 0.9);

    canvas.drawCircle(center, r, fill);
    canvas.drawCircle(center, r, stroke);

    // Diamond inner star
    final diamond = Path()
      ..moveTo(center.dx, center.dy - r * 0.65)
      ..lineTo(center.dx + r * 0.65, center.dy)
      ..lineTo(center.dx, center.dy + r * 0.65)
      ..lineTo(center.dx - r * 0.65, center.dy)
      ..close();
    canvas.drawPath(diamond, Paint()..color = gold.withValues(alpha: 0.72));
    canvas.drawCircle(center, 2.2, Paint()..color = ink.withValues(alpha: 0.55));
  }

  @override
  bool shouldRepaint(covariant _SurahCartouchePainter old) =>
      old.ink != ink || old.gold != gold || old.paper != paper;
}
