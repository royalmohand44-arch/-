import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Silky 60fps living motion graphic across the top edge of the app:
/// - Dual flowing translucent champagne-gold & pearl aurora ribbons
/// - Gently drifting starlight bokeh motes
/// - Whisper-soft rotating Islamic geometric 8-point rosette halo
class TopMotionRibbon extends StatefulWidget {
  final double height;

  const TopMotionRibbon({super.key, this.height = 128});

  @override
  State<TopMotionRibbon> createState() => _TopMotionRibbonState();
}

class _TopMotionRibbonState extends State<TopMotionRibbon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final List<_RibbonMote> _motes;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();

    final rng = math.Random(2026);
    _motes = List.generate(
      18,
      (_) => _RibbonMote(
        x: rng.nextDouble(),
        y: 0.08 + rng.nextDouble() * 0.68,
        r: 1.1 + rng.nextDouble() * 2.2,
        phase: rng.nextDouble() * math.pi * 2,
        speed: 0.6 + rng.nextDouble() * 1.1,
      ),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return IgnorePointer(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) => CustomPaint(
              painter: _TopMotionPainter(
                t: _ctrl.value,
                isDark: c.isDark,
                gold: c.gold,
                motes: _motes,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RibbonMote {
  final double x;
  final double y;
  final double r;
  final double phase;
  final double speed;

  const _RibbonMote({
    required this.x,
    required this.y,
    required this.r,
    required this.phase,
    required this.speed,
  });
}

class _TopMotionPainter extends CustomPainter {
  final double t;
  final bool isDark;
  final Color gold;
  final List<_RibbonMote> motes;

  const _TopMotionPainter({
    required this.t,
    required this.isDark,
    required this.gold,
    required this.motes,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final tau = math.pi * 2;
    final phase = t * tau;

    // 1. Subtle ambient upper-edge glow wash
    final wash = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(
      wash,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            gold.withValues(alpha: isDark ? 0.14 : 0.10),
            gold.withValues(alpha: isDark ? 0.04 : 0.02),
            Colors.transparent,
          ],
        ).createShader(wash),
    );

    // 2. Flowing champagne-gold aurora wave #1
    final w1 = Path();
    w1.moveTo(0, 0);
    for (double x = 0; x <= size.width; x += 6) {
      final norm = x / size.width;
      final y = size.height * 0.42 +
          math.sin(norm * tau * 1.15 + phase) * 14.0 +
          math.cos(norm * tau * 0.7 - phase * 0.5) * 6.0;
      w1.lineTo(x, y);
    }
    w1.lineTo(size.width, 0);
    w1.close();
    canvas.drawPath(
      w1,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            gold.withValues(alpha: isDark ? 0.13 : 0.11),
            Colors.white.withValues(alpha: isDark ? 0.05 : 0.22),
            gold.withValues(alpha: 0.01),
          ],
        ).createShader(wash),
    );

    // 3. Delicate sweeping silk wave contour line #2
    final w2 = Path();
    for (double x = 0; x <= size.width; x += 6) {
      final norm = x / size.width;
      final y = size.height * 0.58 +
          math.sin(norm * tau * 1.4 - phase * 1.2) * 11.0 +
          math.cos(norm * tau * 0.6 + phase * 0.4) * 5.0;
      if (x == 0) {
        w2.moveTo(x, y);
      } else {
        w2.lineTo(x, y);
      }
    }
    canvas.drawPath(
      w2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            gold.withValues(alpha: isDark ? 0.34 : 0.38),
            Colors.white.withValues(alpha: isDark ? 0.22 : 0.48),
            Colors.transparent,
          ],
        ).createShader(wash),
    );

    // 4. Whisper-soft rotating 8-point rosette in upper-left corner
    canvas.save();
    canvas.translate(size.width * 0.12, size.height * 0.36);
    canvas.rotate(phase * 0.25);
    final rosettePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..color = gold.withValues(alpha: isDark ? 0.20 : 0.24);
    const r = 24.0;
    for (var s = 0; s < 2; s++) {
      canvas.save();
      canvas.rotate(s * math.pi / 4);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: r, height: r),
        rosettePaint,
      );
      canvas.restore();
    }
    canvas.drawCircle(Offset.zero, r * 0.28, rosettePaint);
    canvas.restore();

    // 5. Gently twinkling drifting stardust motes
    final motePaint = Paint()..isAntiAlias = true;
    for (final m in motes) {
      final twinkle = 0.30 + 0.70 * (0.5 + 0.5 * math.sin(phase * m.speed * 2 + m.phase));
      final dx = ((m.x + t * 0.04 * m.speed) % 1.0) * size.width;
      final dy = m.y * size.height + math.sin(phase + m.phase) * 5.0;
      motePaint.color = gold.withValues(
        alpha: twinkle * (isDark ? 0.52 : 0.42),
      );
      canvas.drawCircle(Offset(dx, dy), m.r, motePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TopMotionPainter old) =>
      old.t != t || old.isDark != isDark || old.gold != gold;
}
