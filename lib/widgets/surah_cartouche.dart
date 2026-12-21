import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../data/quran_calligraphy.dart';

/// Authentic Madinah Mushaf-style illuminated Surah header frame rendered via
/// CustomPainter (double emerald & gold borders, inner arched cartouche,
/// 8-point corner rosettes & delicate vine finials) framing the real
/// `ElgharibQCF4SurahNames` OpenType ligature calligraphy for Surahs `1..114`.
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
    this.height = 50,
  });

  @override
  Widget build(BuildContext context) {
    final ligature = QuranCalligraphy.surahLigature(surahNumber);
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
            padding: const EdgeInsets.symmetric(horizontal: 58, vertical: 6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                ligature,
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontFamily: QuranCalligraphy.surahNamesFont,
                  fontSize: 30,
                  height: 1.0,
                  color: inkColor,
                  fontWeight: FontWeight.normal,
                  fontFeatures: const [
                    FontFeature.enable('liga'),
                    FontFeature.enable('calt'),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ornate Madinah Mushaf Basmala rendered using the verified
/// `ElgharibAlBasmala` calligraphy font (`'19'` = wide classic horizontal).
class BasmalaCalligraphy extends StatelessWidget {
  final Color color;
  final double fontSize;

  const BasmalaCalligraphy({
    super.key,
    required this.color,
    this.fontSize = 36,
  });

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        QuranCalligraphy.classicBasmalaKey,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        style: TextStyle(
          fontFamily: QuranCalligraphy.basmalaFont,
          fontSize: fontSize,
          height: 1.05,
          color: color,
          fontWeight: FontWeight.normal,
          fontFeatures: const [
            FontFeature.enable('liga'),
          ],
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
    const emeraldDeep = Color(0xFF065041);

    // 1. Soft illuminated gold parchment fill
    final outerRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(1.5, 2.5, w - 3, h - 5),
      const Radius.circular(6),
    );
    canvas.drawRRect(
      outerRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [
            gold.withValues(alpha: 0.16),
            gold.withValues(alpha: 0.05),
            gold.withValues(alpha: 0.16),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // 2. Outer Mushaf rectangular frame (thick gold + hairline emerald inner)
    canvas.drawRRect(
      outerRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = gold.withValues(alpha: 0.92),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4.8, 5.8, w - 9.6, h - 11.6),
        const Radius.circular(4),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..color = emeraldDeep.withValues(alpha: 0.50),
    );

    // 3. Delicate decorative side lattice bars behind the medallions
    final sideBarPaint = Paint()
      ..color = gold.withValues(alpha: 0.28)
      ..strokeWidth = 1.0;
    for (final side in [0, 1]) {
      final startX = side == 0 ? 10.0 : w - 42.0;
      for (var i = 0; i < 4; i++) {
        final y = 9.0 + i * ((h - 18.0) / 3.0);
        canvas.drawLine(Offset(startX, y), Offset(startX + 32.0, y), sideBarPaint);
      }
    }

    // 4. Center pointed Mushaf plaque (scalloped double-arch ends)
    final leftX = 46.0;
    final rightX = w - 46.0;
    final plaque = Path()
      ..moveTo(leftX + 12, 7)
      ..lineTo(rightX - 12, 7)
      ..quadraticBezierTo(rightX - 2, 7, rightX, midY - 7)
      ..quadraticBezierTo(rightX + 9, midY, rightX, midY + 7)
      ..quadraticBezierTo(rightX - 2, h - 7, rightX - 12, h - 7)
      ..lineTo(leftX + 12, h - 7)
      ..quadraticBezierTo(leftX + 2, h - 7, leftX, midY + 7)
      ..quadraticBezierTo(leftX - 9, midY, leftX, midY - 7)
      ..quadraticBezierTo(leftX + 2, 7, leftX + 12, 7)
      ..close();

    canvas.drawPath(plaque, Paint()..color = paper.withValues(alpha: 0.94));
    canvas.drawPath(
      plaque,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = gold.withValues(alpha: 0.92),
    );
    canvas.drawPath(
      plaque.shift(const Offset(0, 0)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..color = emeraldDeep.withValues(alpha: 0.35),
    );

    // 5. Flanking 8-point golden Islamic Shamsa medallions
    _drawShamsa(canvas, Offset(24.5, midY), 11.5);
    _drawShamsa(canvas, Offset(w - 24.5, midY), 11.5);

    // 6. Tiny diamond finials at top & bottom center
    _drawTinyDiamond(canvas, Offset(w / 2, 7), 3.0);
    _drawTinyDiamond(canvas, Offset(w / 2, h - 7), 3.0);
  }

  void _drawShamsa(Canvas canvas, Offset c, double r) {
    // 8-point outer star polygon
    final star = Path();
    for (var i = 0; i < 16; i++) {
      final angle = i * math.pi / 8.0;
      final rad = i.isEven ? r : r * 0.68;
      final pt = Offset(c.dx + math.cos(angle) * rad, c.dy + math.sin(angle) * rad);
      if (i == 0) {
        star.moveTo(pt.dx, pt.dy);
      } else {
        star.lineTo(pt.dx, pt.dy);
      }
    }
    star.close();
    canvas.drawPath(star, Paint()..color = gold.withValues(alpha: 0.30));
    canvas.drawPath(
      star,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.05
        ..color = gold.withValues(alpha: 0.95),
    );
    // Inner emerald ring & golden seed
    canvas.drawCircle(
      c,
      r * 0.42,
      Paint()..color = const Color(0xFF065041).withValues(alpha: 0.85),
    );
    canvas.drawCircle(c, r * 0.20, Paint()..color = gold);
  }

  void _drawTinyDiamond(Canvas canvas, Offset c, double r) {
    final d = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r, c.dy)
      ..close();
    canvas.drawPath(d, Paint()..color = paper);
    canvas.drawPath(
      d,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = gold,
    );
  }

  @override
  bool shouldRepaint(covariant _SurahCartouchePainter old) =>
      old.ink != ink || old.gold != gold || old.paper != paper;
}
