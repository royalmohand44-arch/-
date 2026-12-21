import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../data/quran_calligraphy.dart';

/// Authentic Madinah Mushaf-style illuminated Surah header cartouche rendered
/// via CustomPainter (double gold/emerald border, ornamental diamond lattice,
/// scalloped central plaque, 12-petal Shamsa medallions, tiny corner finials)
/// framing the direct-mapped `ElgharibQCF4SurahNames` calligraphy (`U+E001..U+E072`).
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
    this.height = 58,
  });

  @override
  Widget build(BuildContext context) {
    final glyph = QuranCalligraphy.surahLigature(surahNumber);
    // Surah Al-Fatihah (gid=4) is an artistic hollow double-outline glyph in
    // the font, so give it a slightly larger optical scale & gentle shadow so
    // it reads crisp and regal inside the illuminated plaque.
    final isOutlineFatihah = surahNumber == 1;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _SurahCartouchePainter(
          gold: goldColor,
          paper: paperColor,
          ink: inkColor,
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 62, vertical: 7),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                glyph,
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontFamily: QuranCalligraphy.surahNamesFont,
                  fontSize: isOutlineFatihah ? 36 : 33,
                  height: 1.0,
                  color: inkColor,
                  fontWeight: FontWeight.normal,
                  shadows: isOutlineFatihah
                      ? [
                          Shadow(
                            color: goldColor.withValues(alpha: 0.45),
                            blurRadius: 1.5,
                          ),
                        ]
                      : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ornate Madinah Mushaf Basmala rendered via direct-mapped
/// `ElgharibAlBasmala` PUA glyph (`U+E113` → `gid=22`).
/// Zero dependency on GSUB shaping — guaranteed calligraphy on every device.
class BasmalaCalligraphy extends StatelessWidget {
  final Color color;
  final double fontSize;

  const BasmalaCalligraphy({
    super.key,
    required this.color,
    this.fontSize = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          QuranCalligraphy.classicBasmalaKey,
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontFamily: QuranCalligraphy.basmalaFont,
            fontSize: fontSize,
            height: 1.08,
            color: color,
            fontWeight: FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _SurahCartouchePainter extends CustomPainter {
  final Color gold;
  final Color paper;
  final Color ink;

  _SurahCartouchePainter({
    required this.gold,
    required this.paper,
    required this.ink,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final midY = h / 2;
    const emeraldDeep = Color(0xFF064C3F);
    const emeraldSoft = Color(0xFF0D6B57);
    final isDarkPaper = paper.computeLuminance() < 0.35;

    // 1. Rich illuminated outer frame base gradient
    final outerRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(1.5, 2.0, w - 3.0, h - 4.0),
      const Radius.circular(7),
    );
    canvas.drawRRect(
      outerRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: isDarkPaper
              ? [
                  const Color(0xFF0B352C),
                  const Color(0xFF153D33),
                  const Color(0xFF0B352C),
                ]
              : [
                  gold.withValues(alpha: 0.24),
                  gold.withValues(alpha: 0.10),
                  gold.withValues(alpha: 0.24),
                ],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // 2. Emerald-tinted ornamental flanking panels behind the medallions
    final wingPaint = Paint()
      ..color = isDarkPaper
          ? gold.withValues(alpha: 0.12)
          : emeraldDeep.withValues(alpha: 0.08);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(6.0, 6.5, 42.0, h - 13.0),
        const Radius.circular(4),
      ),
      wingPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w - 48.0, 6.5, 42.0, h - 13.0),
        const Radius.circular(4),
      ),
      wingPaint,
    );

    // Subtle geometric diamond lattice inside both flanking panels
    final latticePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = gold.withValues(alpha: 0.45);
    for (final baseX in [6.0, w - 48.0]) {
      for (var row = 0; row < 2; row++) {
        final cy = h * (row == 0 ? 0.30 : 0.70);
        for (var col = 0; col < 3; col++) {
          final cx = baseX + 8.0 + col * 13.0;
          _strokeDiamond(canvas, Offset(cx, cy), 4.0, latticePaint);
        }
      }
    }

    // 3. Outer thick gold frame + inner emerald hairline + gold dots in corners
    canvas.drawRRect(
      outerRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = gold.withValues(alpha: 0.94),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4.6, 5.1, w - 9.2, h - 10.2),
        const Radius.circular(4.5),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = isDarkPaper
            ? gold.withValues(alpha: 0.42)
            : emeraldDeep.withValues(alpha: 0.55),
    );

    // 4. Center royal scalloped Mushaf cartouche plaque
    final leftX = 49.0;
    final rightX = w - 49.0;
    final topY = 6.5;
    final botY = h - 6.5;

    final plaque = Path()
      ..moveTo(leftX + 14, topY)
      ..lineTo(rightX - 14, topY)
      ..quadraticBezierTo(rightX - 3, topY, rightX - 1, midY - 10)
      ..quadraticBezierTo(rightX + 9, midY, rightX - 1, midY + 10)
      ..quadraticBezierTo(rightX - 3, botY, rightX - 14, botY)
      ..lineTo(leftX + 14, botY)
      ..quadraticBezierTo(leftX + 3, botY, leftX + 1, midY + 10)
      ..quadraticBezierTo(leftX - 9, midY, leftX + 1, midY - 10)
      ..quadraticBezierTo(leftX + 3, topY, leftX + 14, topY)
      ..close();

    // Warm parchment fill inside central plaque
    canvas.drawPath(plaque, Paint()..color = paper.withValues(alpha: 0.97));
    // Double border: outer gold, inner fine emerald
    canvas.drawPath(
      plaque,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7
        ..color = gold.withValues(alpha: 0.96),
    );

    final innerPlaque = Path()
      ..moveTo(leftX + 16, topY + 2.8)
      ..lineTo(rightX - 16, topY + 2.8)
      ..quadraticBezierTo(rightX - 5.5, topY + 2.8, rightX - 3.6, midY - 8.0)
      ..quadraticBezierTo(rightX + 5.2, midY, rightX - 3.6, midY + 8.0)
      ..quadraticBezierTo(rightX - 5.5, botY - 2.8, rightX - 16, botY - 2.8)
      ..lineTo(leftX + 16, botY - 2.8)
      ..quadraticBezierTo(leftX + 5.5, botY - 2.8, leftX + 3.6, midY + 8.0)
      ..quadraticBezierTo(leftX - 5.2, midY, leftX + 3.6, midY - 8.0)
      ..quadraticBezierTo(leftX + 5.5, topY + 2.8, leftX + 16, topY + 2.8)
      ..close();
    canvas.drawPath(
      innerPlaque,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.65
        ..color = isDarkPaper
            ? gold.withValues(alpha: 0.42)
            : emeraldSoft.withValues(alpha: 0.45),
    );

    // 5. Flanking 12-point Islamic Shamsa medallions
    _drawShamsa(canvas, Offset(27.0, midY), 13.5, isDarkPaper);
    _drawShamsa(canvas, Offset(w - 27.0, midY), 13.5, isDarkPaper);

    // 6. Crown finials at top & bottom center + subtle side trefoil dots
    _drawDiamondFinial(canvas, Offset(w / 2, topY), 3.4);
    _drawDiamondFinial(canvas, Offset(w / 2, botY), 3.4);
    for (final side in [leftX + 10, rightX - 10]) {
      canvas.drawCircle(Offset(side, topY), 1.5, Paint()..color = gold);
      canvas.drawCircle(Offset(side, botY), 1.5, Paint()..color = gold);
    }
    // Delicate outer pearl dots inside corners
    final dotPaint = Paint()..color = gold.withValues(alpha: 0.85);
    for (final pt in [
      Offset(9.5, 9.5),
      Offset(w - 9.5, 9.5),
      Offset(9.5, h - 9.5),
      Offset(w - 9.5, h - 9.5),
    ]) {
      canvas.drawCircle(pt, 1.4, dotPaint);
    }
  }

  void _drawShamsa(Canvas canvas, Offset c, double r, bool isDark) {
    // 12-point scalloped star rosette
    final star = Path();
    for (var i = 0; i < 24; i++) {
      final angle = i * math.pi / 12.0;
      final rad = i.isEven ? r : r * 0.72;
      final pt =
          Offset(c.dx + math.cos(angle) * rad, c.dy + math.sin(angle) * rad);
      if (i == 0) {
        star.moveTo(pt.dx, pt.dy);
      } else {
        star.lineTo(pt.dx, pt.dy);
      }
    }
    star.close();
    canvas.drawPath(star, Paint()..color = gold.withValues(alpha: 0.34));
    canvas.drawPath(
      star,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = gold.withValues(alpha: 0.96),
    );
    // Inner emerald ring
    canvas.drawCircle(
      c,
      r * 0.50,
      Paint()..color = isDark ? const Color(0xFF0A3A30) : const Color(0xFF065041),
    );
    canvas.drawCircle(
      c,
      r * 0.50,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = gold,
    );
    // Golden center pearl
    canvas.drawCircle(c, r * 0.21, Paint()..color = gold);
  }

  void _drawDiamondFinial(Canvas canvas, Offset c, double r) {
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
        ..strokeWidth = 1.1
        ..color = gold,
    );
    canvas.drawCircle(c, r * 0.35, Paint()..color = gold);
  }

  void _strokeDiamond(Canvas canvas, Offset c, double r, Paint p) {
    final d = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r, c.dy)
      ..close();
    canvas.drawPath(d, p);
  }

  @override
  bool shouldRepaint(covariant _SurahCartouchePainter old) =>
      old.gold != gold || old.paper != paper || old.ink != ink;
}
