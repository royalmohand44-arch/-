import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../data/quran_calligraphy.dart';

/// Royal illuminated Madinah Mushaf Surah header cartouche inspired directly
/// by the user's attached ornamental references:
/// - Rounded double-bordered outer frame.
/// - Rich symmetric side arabesque wings (emerald on light/parchment paper,
///   gold-tinted deep emerald on night paper) filled with curved scrolling
///   vines, teardrop leaves, accent beads & a shaded 12-petal floral rosette.
/// - Central stepped-ogee pointed cartouche plaque outlined with crisp ivory &
///   gold borders, framing the direct-mapped `ElgharibQCF4SurahNames`
///   calligraphy (`U+E001..U+E072`) — guaranteed zero digits on every device.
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
    this.height = 60,
  });

  @override
  Widget build(BuildContext context) {
    final glyph = QuranCalligraphy.surahLigature(surahNumber);
    final isOutlineFatihah = surahNumber == 1;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          // Match the wing proportions of the reference cartouche (~24% each side)
          final sideInset = (w * 0.23).clamp(54.0, 96.0);
          return CustomPaint(
            painter: _ArabesqueCartouchePainter(
              gold: goldColor,
              paper: paperColor,
              ink: inkColor,
              wingWidth: sideInset,
            ),
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: sideInset + 10,
                  vertical: height * 0.14,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    glyph,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontFamily: QuranCalligraphy.surahNamesFont,
                      fontSize: isOutlineFatihah ? 38 : 34,
                      height: 1.0,
                      color: inkColor,
                      fontWeight: FontWeight.normal,
                      shadows: isOutlineFatihah
                          ? [
                              Shadow(
                                color: goldColor.withValues(alpha: 0.55),
                                blurRadius: 1.4,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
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

class _ArabesqueCartouchePainter extends CustomPainter {
  final Color gold;
  final Color paper;
  final Color ink;
  final double wingWidth;

  _ArabesqueCartouchePainter({
    required this.gold,
    required this.paper,
    required this.ink,
    required this.wingWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final midY = h / 2;
    final isDark = paper.computeLuminance() < 0.35;

    // Color palette matching the reference's rich emerald/gold harmony
    final wingBgDark = isDark ? const Color(0xFF0B352C) : const Color(0xFF0D6B4F);
    final wingBgLight =
        isDark ? const Color(0xFF154E41) : const Color(0xFF1E8D68);
    final vineColor = isDark
        ? const Color(0xFFF3DFAF).withValues(alpha: 0.90)
        : const Color(0xFFFFFCF3);
    final outlineColor = isDark
        ? gold.withValues(alpha: 0.85)
        : const Color(0xFF094E3B);
    final plaqueFill = isDark
        ? const Color(0xFF102A24)
        : Color.lerp(paper, const Color(0xFFDCF2E7), 0.28)!;
    final petalLight = isDark
        ? const Color(0xFFDFBE76)
        : const Color(0xFFF6E7C1);
    final petalTip = isDark
        ? const Color(0xFFB58A37)
        : const Color(0xFFD5A952);
    final beadAccent = isDark ? gold : const Color(0xFFE6B655);

    final outerRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(1.2, 1.5, w - 2.4, h - 3.0),
      const Radius.circular(6.5),
    );
    final innerClip = RRect.fromRectAndRadius(
      Rect.fromLTWH(3.4, 3.7, w - 6.8, h - 7.4),
      const Radius.circular(4.8),
    );

    // 1. Outer cream/gold backing & subtle shadow
    canvas.drawRRect(
      outerRect,
      Paint()..color = isDark ? const Color(0xFF07221C) : const Color(0xFFFDF8EB),
    );

    // 2. Clipped rich arabesque background across the entire bar
    canvas.save();
    canvas.clipRRect(innerClip);

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [wingBgLight, wingBgDark, wingBgLight],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // 3. Draw mirrored arabesque wings (vines, teardrop leaves, 12-petal rosette, beads)
    final wingLen = wingWidth;
    _drawArabesqueWing(
      canvas,
      width: wingLen,
      height: h,
      vineColor: vineColor,
      outlineColor: outlineColor,
      petalLight: petalLight,
      petalTip: petalTip,
      beadAccent: beadAccent,
      wingBgDark: wingBgDark,
    );
    // Mirror horizontally for the right wing
    canvas.save();
    canvas.translate(w, 0);
    canvas.scale(-1, 1);
    _drawArabesqueWing(
      canvas,
      width: wingLen,
      height: h,
      vineColor: vineColor,
      outlineColor: outlineColor,
      petalLight: petalLight,
      petalTip: petalTip,
      beadAccent: beadAccent,
      wingBgDark: wingBgDark,
    );
    canvas.restore();

    canvas.restore();

    // 4. Stepped-ogee pointed central cartouche plaque (matching reference shape!)
    final plaquePath = _buildSteppedOgeePlaque(
      left: wingWidth - 6.0,
      right: w - wingWidth + 6.0,
      top: 4.5,
      bottom: h - 4.5,
      midY: midY,
      inset: 0.0,
    );
    // Outer ivory/gold halo border
    canvas.drawPath(
      plaquePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeJoin = StrokeJoin.round
        ..color = vineColor,
    );
    // Plaque interior fill
    canvas.drawPath(plaquePath, Paint()..color = plaqueFill);
    // Crisp dark emerald / gold border line
    canvas.drawPath(
      plaquePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15
        ..strokeJoin = StrokeJoin.round
        ..color = isDark ? gold.withValues(alpha: 0.90) : outlineColor,
    );
    // Hairline inner gold frame
    final innerPlaque = _buildSteppedOgeePlaque(
      left: wingWidth - 3.6,
      right: w - wingWidth + 3.6,
      top: 6.7,
      bottom: h - 6.7,
      midY: midY,
      inset: 0.0,
    );
    canvas.drawPath(
      innerPlaque,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.65
        ..strokeJoin = StrokeJoin.round
        ..color = gold.withValues(alpha: isDark ? 0.50 : 0.72),
    );

    // 5. Outer double frame lines
    canvas.drawRRect(
      outerRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35
        ..color = isDark ? gold.withValues(alpha: 0.90) : outlineColor,
    );
    canvas.drawRRect(
      innerClip,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.95
        ..color = vineColor.withValues(alpha: 0.95),
    );

    // Subtle accent dots meeting the two pointed cartouche cusps
    final cuspPaint = Paint()..color = beadAccent;
    final cuspStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = outlineColor;
    for (final x in [wingWidth - 9.5, w - wingWidth + 9.5]) {
      canvas.drawCircle(Offset(x, midY), 2.5, cuspPaint);
      canvas.drawCircle(Offset(x, midY), 2.5, cuspStroke);
    }
  }

  /// Exact stepped-ogee Mushaf cartouche silhouette from the attached reference:
  /// flat top/bottom rails → rounded outer shoulders → concave curves → pointed cusp.
  Path _buildSteppedOgeePlaque({
    required double left,
    required double right,
    required double top,
    required double bottom,
    required double midY,
    required double inset,
  }) {
    final l = left + inset;
    final r = right - inset;
    final t = top + inset;
    final b = bottom - inset;
    final h = b - t;
    final shoulder = (h * 0.34).clamp(11.0, 20.0);
    final cuspOut = 9.0;

    return Path()
      // Start top-left rail
      ..moveTo(l + shoulder, t)
      ..lineTo(r - shoulder, t)
      // Top-right stepped corner → concave curve → right pointed cusp
      ..quadraticBezierTo(r - shoulder * 0.48, t, r - shoulder * 0.36, t + h * 0.16)
      ..quadraticBezierTo(r - 2.0, midY - h * 0.18, r + cuspOut, midY)
      // Right pointed cusp → concave curve → bottom-right corner
      ..quadraticBezierTo(r - 2.0, midY + h * 0.18, r - shoulder * 0.36, b - h * 0.16)
      ..quadraticBezierTo(r - shoulder * 0.48, b, r - shoulder, b)
      // Bottom rail
      ..lineTo(l + shoulder, b)
      // Bottom-left stepped corner → concave curve → left pointed cusp
      ..quadraticBezierTo(l + shoulder * 0.48, b, l + shoulder * 0.36, b - h * 0.16)
      ..quadraticBezierTo(l + 2.0, midY + h * 0.18, l - cuspOut, midY)
      // Left pointed cusp → concave curve → top-left corner
      ..quadraticBezierTo(l + 2.0, midY - h * 0.18, l + shoulder * 0.36, t + h * 0.16)
      ..quadraticBezierTo(l + shoulder * 0.48, t, l + shoulder, t)
      ..close();
  }

  /// Draws the ornate left arabesque wing (scrolling white/ivory vines,
  /// teardrop leaves, accent beads & central shaded 12-petal floral rosette).
  void _drawArabesqueWing(
    Canvas canvas, {
    required double width,
    required double height,
    required Color vineColor,
    required Color outlineColor,
    required Color petalLight,
    required Color petalTip,
    required Color beadAccent,
    required Color wingBgDark,
  }) {
    final midY = height / 2;
    final rosetteX = width * 0.50;
    final rosetteR = (height * 0.255).clamp(11.0, 15.5);

    final vineStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..color = vineColor;
    final vineOutline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..color = outlineColor.withValues(alpha: 0.72);

    // 1. Symmetric scrolling S-vines framing the rosette (top & bottom)
    for (final sign in [-1.0, 1.0]) {
      final outerScroll = Path()
        ..moveTo(6.0, midY + sign * 2.0)
        ..cubicTo(
          width * 0.18,
          midY + sign * height * 0.42,
          width * 0.36,
          midY + sign * height * 0.38,
          rosetteX,
          midY + sign * (rosetteR + 2.5),
        )
        ..cubicTo(
          width * 0.68,
          midY + sign * height * 0.38,
          width * 0.80,
          midY + sign * height * 0.34,
          width - 9.0,
          midY + sign * 4.0,
        );
      canvas.drawPath(outerScroll, vineOutline);
      canvas.drawPath(outerScroll, vineStroke);

      // Inner counter-curl hugging the rosette edges
      final curlL = Path()
        ..moveTo(10.0, midY + sign * height * 0.34)
        ..quadraticBezierTo(
          width * 0.25,
          midY + sign * height * 0.12,
          rosetteX - rosetteR * 0.85,
          midY + sign * rosetteR * 0.30,
        );
      canvas.drawPath(curlL, vineOutline);
      canvas.drawPath(curlL, vineStroke..strokeWidth = 1.45);

      final curlR = Path()
        ..moveTo(width - 13.0, midY + sign * height * 0.36)
        ..quadraticBezierTo(
          width * 0.72,
          midY + sign * height * 0.16,
          rosetteX + rosetteR * 0.86,
          midY + sign * rosetteR * 0.28,
        );
      canvas.drawPath(curlR, vineOutline);
      canvas.drawPath(curlR, vineStroke..strokeWidth = 1.45);

      // Corner teardrop buds
      _drawLeaf(
        canvas,
        Offset(15.0, midY + sign * height * 0.22),
        sign * -0.55,
        7.5,
        vineColor,
        outlineColor,
      );
      _drawLeaf(
        canvas,
        Offset(width * 0.30, midY + sign * height * 0.31),
        sign * 0.45,
        6.5,
        vineColor,
        outlineColor,
      );
      _drawLeaf(
        canvas,
        Offset(width * 0.74, midY + sign * height * 0.27),
        sign * -0.60,
        6.8,
        vineColor,
        outlineColor,
      );

      // Accent pearl beads nested in the scroll intersections
      final beadPos = [
        Offset(width * 0.23, midY + sign * height * 0.20),
        Offset(width * 0.76, midY + sign * height * 0.14),
      ];
      for (final p in beadPos) {
        canvas.drawCircle(p, 2.3, Paint()..color = beadAccent);
        canvas.drawCircle(
          p,
          2.3,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.7
            ..color = outlineColor,
        );
      }
    }

    // Left horizontal spear leaf touching the outer edge
    _drawLeaf(
      canvas,
      Offset(12.0, midY),
      math.pi,
      7.2,
      vineColor,
      outlineColor,
    );

    // 2. Central shaded 12-petal floral rosette (directly matching reference!)
    final center = Offset(rosetteX, midY);
    const petalCount = 12;
    for (var i = 0; i < petalCount; i++) {
      final angle = i * (2 * math.pi / petalCount);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);

      final petal = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(rosetteR * 0.38, -rosetteR * 0.28, rosetteR * 0.96, -rosetteR * 0.08)
        ..quadraticBezierTo(rosetteR * 1.06, 0, rosetteR * 0.96, rosetteR * 0.08)
        ..quadraticBezierTo(rosetteR * 0.38, rosetteR * 0.28, 0, 0)
        ..close();

      canvas.drawPath(
        petal,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: i.isEven ? [petalLight, petalTip] : [vineColor, petalLight],
          ).createShader(Rect.fromLTWH(0, -rosetteR * 0.3, rosetteR * 1.1, rosetteR * 0.6)),
      );
      canvas.drawPath(
        petal,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.75
          ..color = outlineColor.withValues(alpha: 0.78),
      );
      canvas.restore();
    }

    // Rosette inner medallion rings
    canvas.drawCircle(center, rosetteR * 0.30, Paint()..color = wingBgDark);
    canvas.drawCircle(
      center,
      rosetteR * 0.30,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = vineColor,
    );
    canvas.drawCircle(center, rosetteR * 0.16, Paint()..color = beadAccent);
  }

  void _drawLeaf(
    Canvas canvas,
    Offset center,
    double angle,
    double len,
    Color fill,
    Color stroke,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final p = Path()
      ..moveTo(-len * 0.45, 0)
      ..quadraticBezierTo(0, -len * 0.38, len * 0.55, 0)
      ..quadraticBezierTo(0, len * 0.38, -len * 0.45, 0)
      ..close();
    canvas.drawPath(p, Paint()..color = fill);
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = stroke.withValues(alpha: 0.78),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ArabesqueCartouchePainter old) =>
      old.gold != gold ||
      old.paper != paper ||
      old.ink != ink ||
      old.wingWidth != wingWidth;
}
