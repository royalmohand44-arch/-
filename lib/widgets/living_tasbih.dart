import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../theme/app_theme.dart';

/// A living, close-up amber-brown wooden Tasbih strand driven by continuous
/// drag physics (1:1 finger tracking, pendulum sway, momentum decay, and
/// spring magnetic snapping) inspired directly by classic marbled amber beads.
class LivingTasbihStrand extends StatefulWidget {
  final int count;
  final int target;
  final VoidCallback onAdvance;
  final bool justCompletedRound;

  const LivingTasbihStrand({
    super.key,
    required this.count,
    required this.target,
    required this.onAdvance,
    this.justCompletedRound = false,
  });

  @override
  State<LivingTasbihStrand> createState() => _LivingTasbihStrandState();
}

class _LivingTasbihStrandState extends State<LivingTasbihStrand>
    with SingleTickerProviderStateMixin {
  // Angular spacing between consecutive beads on the quarter-circle arc (radians)
  static const double _beadAngleStep = 0.235;
  static const double _beadRadius = 27.0;

  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;

  /// Continuous strand angular offset in bead-units (1.0 == exactly 1 bead advance).
  double _beadPos = 0.0;
  /// Current velocity in bead-units/sec for smooth single-bead spring snap.
  double _velocity = 0.0;
  /// Subtle pulse flash (0..1) whenever a bead crosses the golden focal gate.
  double _gatePulse = 0.0;
  /// Integer bead index currently committed to the counter.
  int _committedBead = 0;
  /// Bead index when the current drag gesture began (clamps 1 bead per swipe!).
  int _gestureStartBead = 0;
  bool _dragging = false;
  double _dragTotalPx = 0.0;
  double _dragBeadAccum = 0.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final dtRaw = (elapsed - _lastElapsed).inMicroseconds / 1e6;
    _lastElapsed = elapsed;
    final dt = dtRaw.clamp(0.0, 0.032);
    if (dt == 0) return;

    var dirty = false;

    if (!_dragging) {
      final targetPos = _committedBead.toDouble();
      final displacement = targetPos - _beadPos;

      // Crisp damped magnetic snap toward the exact resting bead notch
      const stiffness = 240.0;
      const damping = 26.0;
      final accel = stiffness * displacement - damping * _velocity;
      _velocity += accel * dt;
      _beadPos += _velocity * dt;

      if (displacement.abs() < 0.002 && _velocity.abs() < 0.02) {
        _beadPos = targetPos;
        _velocity = 0.0;
      } else {
        dirty = true;
      }
    }

    if (_gatePulse > 0.005) {
      _gatePulse = math.max(0.0, _gatePulse - dt * 3.2);
      dirty = true;
    }

    if (dirty && mounted) {
      setState(() {});
    }
  }

  void _commitNextBead() {
    _committedBead += 1;
    _gatePulse = 1.0;
    widget.onAdvance();
  }

  void _onPanStart(DragStartDetails details) {
    _dragging = true;
    _velocity = 0.0;
    _dragTotalPx = 0.0;
    _dragBeadAccum = 0.0;
    _gestureStartBead = _committedBead;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    // Tangent along the quarter-circle arc moves down-and-left (or down / left).
    final projected = (-details.delta.dx * 0.72 + details.delta.dy * 0.72);
    const pxPerBead = 56.0;
    _dragTotalPx += details.delta.distance;

    setState(() {
      // Strictly cap a single hand drag to at most +1 bead (with gentle rubber resistance beyond)
      final rawDelta = projected / pxPerBead;
      final candidate = _dragBeadAccum + rawDelta;
      if (candidate >= 0.0 && candidate <= 1.12) {
        _dragBeadAccum = candidate;
      } else if (candidate > 1.12) {
        _dragBeadAccum = 1.12 + (candidate - 1.12) * 0.15;
      } else {
        _dragBeadAccum = candidate * 0.35;
      }
      _beadPos = _gestureStartBead + _dragBeadAccum;

      // Commit the single bead as soon as finger crosses 55% of one bead spacing
      if (_committedBead == _gestureStartBead && _dragBeadAccum >= 0.55) {
        _commitNextBead();
      }
    });
  }

  void _onPanEnd(DragEndDetails details) {
    _dragging = false;
    final v = details.velocity.pixelsPerSecond;
    final projectedVel = (-v.dx * 0.72 + v.dy * 0.72);

    if (_dragTotalPx < 7) {
      // Clean tap advances exactly one bead
      _advanceOneByTap();
      return;
    }

    // If user flicked gently past 22% OR dragged beyond 38%, advance exactly 1 bead
    if (_committedBead == _gestureStartBead &&
        (_dragBeadAccum >= 0.38 || projectedVel > 180)) {
      _commitNextBead();
    }
    _velocity = (projectedVel / 56.0).clamp(-3.0, 5.0);
    setState(() {});
  }

  void _advanceOneByTap() {
    _dragging = false;
    _commitNextBead();
    _velocity = 4.2;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: _onPanStart,
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      onTap: _advanceOneByTap,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: c.isDark
                ? [
                    const Color(0xFF0A1424),
                    const Color(0xFF112036),
                    const Color(0xFF0A1424),
                  ]
                : [
                    const Color(0xFFF6F1E7),
                    const Color(0xFFECE3D2),
                    const Color(0xFFF6F1E7),
                  ],
          ),
          border: Border.all(
            color: widget.justCompletedRound
                ? c.gold.withValues(alpha: 0.75)
                : c.line,
            width: widget.justCompletedRound ? 1.8 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: c.isDark ? 0.35 : 0.06),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            children: [
              // Subtle ambient spotlight behind resting gate
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, 0.06),
                      radius: 0.78,
                      colors: [
                        (widget.justCompletedRound
                                ? const Color(0xFFE5A94C)
                                : const Color(0xFFB86022))
                            .withValues(
                                alpha: (c.isDark ? 0.16 : 0.10) +
                                    _gatePulse * 0.12),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // Living quarter-circle curved Tasbih strand (fills ~3/4 of frame)
              Positioned.fill(
                child: CustomPaint(
                  painter: _AmberTasbihPainter(
                    beadPos: _beadPos,
                    beadAngleStep: _beadAngleStep,
                    beadRadius: _beadRadius,
                    gatePulse: _gatePulse,
                    baseCount: widget.count,
                    target: widget.target > 0 ? widget.target : 33,
                    isDark: c.isDark,
                    accentGold: c.gold,
                    completed: widget.justCompletedRound,
                  ),
                ),
              ),

              // Subtle top & bottom silk vignette so only a close-up section appears
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 44,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        c.isDark
                            ? const Color(0xFF0A1424)
                            : const Color(0xFFF6F1E7),
                        (c.isDark
                                ? const Color(0xFF0A1424)
                                : const Color(0xFFF6F1E7))
                            .withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 48,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        c.isDark
                            ? const Color(0xFF0A1424)
                            : const Color(0xFFF6F1E7),
                        (c.isDark
                                ? const Color(0xFF0A1424)
                                : const Color(0xFFF6F1E7))
                            .withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),

              // Gentle drag cue pill
              Positioned(
                bottom: 12,
                left: 0,
                right: 0,
                child: Center(
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: c.card.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: c.line),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.swipe_rounded,
                              size: 14, color: c.main),
                          const SizedBox(width: 5),
                          Text(
                            'اسحب الخرزة بمقدار حبة أو اضغط',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: c.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AmberTasbihPainter extends CustomPainter {
  final double beadPos;
  final double beadAngleStep;
  final double beadRadius;
  final double gatePulse;
  final int baseCount;
  final int target;
  final bool isDark;
  final Color accentGold;
  final bool completed;

  _AmberTasbihPainter({
    required this.beadPos,
    required this.beadAngleStep,
    required this.beadRadius,
    required this.gatePulse,
    required this.baseCount,
    required this.target,
    required this.isDark,
    required this.accentGold,
    required this.completed,
  });

  // Quarter-circle arc centered outside lower-right corner so ~3/4 of the frame
  // showcases a sweeping curved strand of beads from top-right to bottom-left.
  Offset _arcCenter(Size size) =>
      Offset(size.width * 0.96, size.height * 0.98);

  double _arcRadius(Size size) =>
      math.min(size.width * 0.88, size.height * 0.88);

  // Focal golden resting gate sits right at the midpoint of the quarter-circle.
  static const double _gateAngle = -math.pi * 0.74;

  Offset _pointOnArc(double angle, Size size) {
    final c = _arcCenter(size);
    final r = _arcRadius(size);
    return Offset(c.dx + math.cos(angle) * r, c.dy + math.sin(angle) * r);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final arcCenter = _arcCenter(size);
    final arcR = _arcRadius(size);
    final gateCenter = _pointOnArc(_gateAngle, size);

    // 1. Soft decorative inner guide arc echoing a royal quarter-circle misbaha
    final guidePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = accentGold.withValues(alpha: isDark ? 0.16 : 0.22);
    canvas.drawArc(
      Rect.fromCircle(center: arcCenter, radius: arcR - beadRadius - 18),
      -math.pi * 1.12,
      math.pi * 0.76,
      false,
      guidePaint,
    );

    // 2. Golden focal resting-gate ring
    final gateRing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8 + gatePulse * 1.8
      ..color = (completed ? const Color(0xFFEFC87B) : accentGold)
          .withValues(alpha: 0.34 + gatePulse * 0.56);
    canvas.drawCircle(
      gateCenter,
      beadRadius + 9 + gatePulse * 8,
      gateRing,
    );

    // 3. Continuous braided dark-espresso cord following the quarter-circle arc
    final cordStart = -math.pi * 1.16;
    final cordSweep = math.pi * 0.84;
    final cordRect = Rect.fromCircle(center: arcCenter, radius: arcR);
    final cordPath = Path()..addArc(cordRect, cordStart, cordSweep);

    // Cord shadow
    canvas.drawPath(
      cordPath.shift(const Offset(3, 4)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round
        ..color = Colors.black.withValues(alpha: isDark ? 0.38 : 0.14)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    // Cord base
    canvas.drawPath(
      cordPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.6
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF281209),
    );
    // Subtle weave ticks advancing smoothly with the beads
    final weavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = const Color(0xFF6B3E26).withValues(alpha: 0.65);
    final weaveShift = (beadPos * beadAngleStep) % 0.05;
    for (var a = cordStart - weaveShift; a <= cordStart + cordSweep; a += 0.05) {
      final p = _pointOnArc(a, size);
      canvas.drawLine(
        Offset(p.dx - 2.0, p.dy - 2.0),
        Offset(p.dx + 2.0, p.dy + 2.0),
        weavePaint,
      );
    }

    // 4. Draw visible window of amber beads (~7-9 beads along the quarter-circle)
    final centerSlot = beadPos.floor();
    for (var slot = centerSlot - 6; slot <= centerSlot + 6; slot++) {
      // Angle advances counter-clockwise (down-left) as user drags beads forward
      final angle = _gateAngle - (beadPos - slot) * beadAngleStep;
      if (angle < -math.pi * 1.18 || angle > -math.pi * 0.32) continue;

      final pos = _pointOnArc(angle, size);
      final distFromGate = (angle - _gateAngle).abs() / (math.pi * 0.42);
      final scale = (1.10 - distFromGate * 0.28).clamp(0.76, 1.12);
      final r = beadRadius * scale;

      // Positive bead index mod target for divider/imam placement
      final logicalIdx = ((slot % target) + target) % target;
      final isImam = logicalIdx == 0;
      final isDivider = !isImam && (logicalIdx == 11 || logicalIdx == 22);

      if (isDivider) {
        _drawSpacerDisc(canvas, pos, r * 0.92);
      }

      if (isImam) {
        _drawCarvedImam(canvas, pos, r);
      } else {
        _drawAmberBead(
          canvas,
          pos,
          r,
          slot,
          isHighlighted: (angle - _gateAngle).abs() < beadAngleStep * 0.38,
        );
      }
    }
  }

  /// Turned flat golden-amber divider disc every 11 beads.
  void _drawSpacerDisc(Canvas canvas, Offset center, double r) {
    final discRect = Rect.fromCenter(
      center: center.translate(0, r * 0.92),
      width: r * 1.18,
      height: r * 0.34,
    );
    canvas.drawOval(
      discRect.shift(const Offset(2, 3)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawOval(
      discRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFF6B3210),
            Color(0xFFE09644),
            Color(0xFFF3C376),
            Color(0xFF9C4B18),
            Color(0xFF4A1F08),
          ],
        ).createShader(discRect),
    );
  }

  /// Turned wooden Imam handle matching the user's photo!
  void _drawCarvedImam(Canvas canvas, Offset center, double r) {
    final h = r * 2.15;
    final w = r * 1.24;
    final rect = Rect.fromCenter(center: center, width: w, height: h);

    // Shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          rect.shift(const Offset(5, 7)), Radius.circular(w * 0.5)),
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.55 : 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // Sculpted Imam silhouette (rounded knob + waist collar + tapered body)
    final path = Path()
      ..moveTo(center.dx, center.dy - h * 0.50)
      ..cubicTo(
        center.dx + w * 0.44, center.dy - h * 0.48,
        center.dx + w * 0.46, center.dy - h * 0.24,
        center.dx + w * 0.28, center.dy - h * 0.16,
      )
      ..cubicTo(
        center.dx + w * 0.40, center.dy - h * 0.11,
        center.dx + w * 0.40, center.dy - h * 0.04,
        center.dx + w * 0.28, center.dy + h * 0.01,
      )
      ..cubicTo(
        center.dx + w * 0.52, center.dy + h * 0.10,
        center.dx + w * 0.42, center.dy + h * 0.44,
        center.dx + w * 0.20, center.dy + h * 0.50,
      )
      ..lineTo(center.dx - w * 0.20, center.dy + h * 0.50)
      ..cubicTo(
        center.dx - w * 0.42, center.dy + h * 0.44,
        center.dx - w * 0.52, center.dy + h * 0.10,
        center.dx - w * 0.28, center.dy + h * 0.01,
      )
      ..cubicTo(
        center.dx - w * 0.40, center.dy - h * 0.04,
        center.dx - w * 0.40, center.dy - h * 0.11,
        center.dx - w * 0.28, center.dy - h * 0.16,
      )
      ..cubicTo(
        center.dx - w * 0.46, center.dy - h * 0.24,
        center.dx - w * 0.44, center.dy - h * 0.48,
        center.dx, center.dy - h * 0.50,
      )
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFF70310B),
            Color(0xFFC47028),
            Color(0xFFF1B362),
            Color(0xFFD17C2E),
            Color(0xFF5D2608),
          ],
          stops: [0.0, 0.24, 0.46, 0.72, 1.0],
        ).createShader(rect),
    );

    // Glossy longitudinal highlight streak
    canvas.drawLine(
      Offset(center.dx - w * 0.11, center.dy - h * 0.36),
      Offset(center.dx - w * 0.09, center.dy + h * 0.36),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.42)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8),
    );

    // Turned collar ring
    canvas.drawLine(
      Offset(center.dx - w * 0.28, center.dy - h * 0.08),
      Offset(center.dx + w * 0.28, center.dy - h * 0.08),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = const Color(0xFF5A2508).withValues(alpha: 0.55),
    );
  }

  /// Ultra-realistic glossy marbled amber-brown bead matched to the user photo.
  void _drawAmberBead(
    Canvas canvas,
    Offset center,
    double r,
    int seed, {
    required bool isHighlighted,
  }) {
    final rect = Rect.fromCircle(center: center, radius: r);

    // Soft cast shadow on surface
    canvas.drawCircle(
      center.translate(4.5, 6.5),
      r * 0.96,
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.58 : 0.24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7.5),
    );

    // Subtle warm glow under the active bead sitting in the gate
    if (isHighlighted && gatePulse > 0.02) {
      canvas.drawCircle(
        center,
        r * 1.18,
        Paint()
          ..color = const Color(0xFFEFC87B).withValues(alpha: gatePulse * 0.32)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
    }

    canvas.save();
    canvas.clipPath(Path()..addOval(rect));

    // Base deep-walnut to honey-amber spherical shading
    final toneShift = ((seed * 37) % 10) / 100.0; // subtle natural variation
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.32, -0.36),
          radius: 1.05,
          colors: [
            Color.lerp(const Color(0xFFE39A4A), const Color(0xFFCC7D32), toneShift)!,
            Color.lerp(const Color(0xFFA6501A), const Color(0xFF8B3F12), toneShift)!,
            const Color(0xFF6B2A0A),
            const Color(0xFF2D1004),
          ],
          stops: const [0.0, 0.34, 0.68, 1.0],
        ).createShader(rect),
    );

    // Organic marbled wood-grain swirls uniquely seeded per bead
    final phase = seed * 1.37;
    final swirlPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.4);

    for (var i = 0; i < 3; i++) {
      final yOff = (i - 1) * r * 0.44 + math.sin(phase + i) * 3.0;
      final path = Path()
        ..moveTo(center.dx - r * 1.1, center.dy + yOff)
        ..cubicTo(
          center.dx - r * 0.4,
          center.dy + yOff - r * 0.38 * math.cos(phase + i * 0.9),
          center.dx + r * 0.3,
          center.dy + yOff + r * 0.42 * math.sin(phase + i * 1.2),
          center.dx + r * 1.1,
          center.dy + yOff - 4,
        );
      swirlPaint
        ..strokeWidth = 3.2 - i * 0.6
        ..color = (i.isEven
                ? const Color(0xFFF3BA6B)
                : const Color(0xFF3E1806))
            .withValues(alpha: i.isEven ? 0.22 : 0.32);
      canvas.drawPath(path, swirlPaint);
    }

    // Bottom warm bounce reflection from the amber bead below
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx + r * 0.14, center.dy + r * 0.62),
        width: r * 1.05,
        height: r * 0.38,
      ),
      Paint()
        ..color = const Color(0xFFE69845).withValues(alpha: 0.26)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Primary window specular highlight (natural soft curve — zero boxy dots)
    canvas.save();
    canvas.translate(center.dx - r * 0.28, center.dy - r * 0.34);
    canvas.rotate(-0.55);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 0.62, height: r * 0.32),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.72),
            Colors.white.withValues(alpha: 0.08),
          ],
        ).createShader(
          Rect.fromCenter(
              center: Offset.zero, width: r * 0.62, height: r * 0.32),
        )
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.3),
    );
    canvas.restore();

    // Crisp rim highlight on opposite edge
    canvas.drawCircle(
      center,
      r - 1.0,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFF280D03).withValues(alpha: 0.45),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AmberTasbihPainter old) {
    return old.beadPos != beadPos ||
        old.gatePulse != gatePulse ||
        old.baseCount != baseCount ||
        old.target != target ||
        old.isDark != isDark ||
        old.completed != completed;
  }
}
