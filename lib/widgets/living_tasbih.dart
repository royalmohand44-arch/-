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
  static const double _beadSpacing = 66.0;
  static const double _beadRadius = 28.0;

  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;

  /// Continuous strand offset in pixels (increases as user pulls down).
  double _offset = 0.0;
  /// Current vertical velocity in px/sec for momentum & spring snap.
  double _velocity = 0.0;
  /// Lateral sway angle (radians) driven by drag/inertia pendulum physics.
  double _sway = 0.0;
  double _swayVel = 0.0;
  /// Subtle pulse flash (0..1) whenever a bead crosses the resting gate.
  double _gatePulse = 0.0;
  /// Which integer bead index last crossed the gate.
  int _lastNotch = 0;
  bool _dragging = false;
  double _dragAccum = 0.0;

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
      // Find nearest bead notch ahead or closest
      final nearest = (_offset / _beadSpacing).round() * _beadSpacing;
      final displacement = nearest - _offset;

      // Smooth damped spring toward nearest bead notch
      const stiffness = 210.0;
      const damping = 22.0;
      final accel = stiffness * displacement - damping * _velocity;
      _velocity += accel * dt;
      _offset += _velocity * dt;

      if (displacement.abs() < 0.08 && _velocity.abs() < 1.2) {
        _offset = nearest;
        _velocity = 0.0;
      } else {
        dirty = true;
      }
      _checkNotch();
    }

    // Pendulum sway spring returning smoothly to vertical
    const swayK = 140.0;
    const swayC = 14.0;
    final swayAccel = -swayK * _sway - swayC * _swayVel;
    _swayVel += swayAccel * dt;
    _sway += _swayVel * dt;
    if (_sway.abs() > 0.0005 || _swayVel.abs() > 0.005) {
      dirty = true;
    } else {
      _sway = 0;
      _swayVel = 0;
    }

    if (_gatePulse > 0.005) {
      _gatePulse = math.max(0.0, _gatePulse - dt * 3.2);
      dirty = true;
    }

    if (dirty && mounted) {
      setState(() {});
    }
  }

  void _checkNotch() {
    final notch = (_offset / _beadSpacing).round();
    if (notch > _lastNotch) {
      final delta = notch - _lastNotch;
      _lastNotch = notch;
      _gatePulse = 1.0;
      // Gently knock pendulum on bead impact
      _swayVel += 0.22 * (notch.isEven ? 1 : -1);
      for (var i = 0; i < delta; i++) {
        widget.onAdvance();
      }
    } else if (notch < _lastNotch) {
      // Allow pulling gently back without decrementing count
      _lastNotch = notch;
    }
  }

  void _onDragStart(DragStartDetails details) {
    _dragging = true;
    _velocity = 0.0;
    _dragAccum = 0.0;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final dy = details.delta.dy;
    final dx = details.delta.dx;
    setState(() {
      // Smooth slight resistance if dragging upward past resting bead
      final scale = dy >= 0 ? 1.0 : 0.45;
      _offset += dy * scale;
      _dragAccum += dy.abs();
      _velocity = dy * 48.0;
      _sway = (_sway + dx * 0.0022).clamp(-0.14, 0.14);
      _swayVel = dx * 0.08;
    });
    _checkNotch();
  }

  void _onDragEnd(DragEndDetails details) {
    _dragging = false;
    final vy = details.velocity.pixelsPerSecond.dy;
    if (vy > 120) {
      // Natural forward momentum carry
      _velocity = (vy * 0.52).clamp(0.0, 920.0);
    } else if (_dragAccum < 6) {
      _advanceOneByTap();
    } else {
      _velocity = vy * 0.22;
    }
  }

  void _advanceOneByTap() {
    _dragging = false;
    final targetOffset = (_lastNotch + 1) * _beadSpacing;
    _velocity = (targetOffset - _offset) * 10.5 + 160.0;
    _swayVel += 0.28 * ((_lastNotch.isEven) ? 1 : -1);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: _onDragStart,
      onVerticalDragUpdate: _onDragUpdate,
      onVerticalDragEnd: _onDragEnd,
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
                    const Color(0xFF0E1815),
                    const Color(0xFF172621),
                    const Color(0xFF0E1815),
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

              // Living curved Tasbih strand
              Positioned.fill(
                child: CustomPaint(
                  painter: _AmberTasbihPainter(
                    offset: _offset,
                    beadSpacing: _beadSpacing,
                    beadRadius: _beadRadius,
                    sway: _sway,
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
                            ? const Color(0xFF0E1815)
                            : const Color(0xFFF6F1E7),
                        (c.isDark
                                ? const Color(0xFF0E1815)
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
                            ? const Color(0xFF0E1815)
                            : const Color(0xFFF6F1E7),
                        (c.isDark
                                ? const Color(0xFF0E1815)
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
                          Icon(Icons.swipe_vertical_rounded,
                              size: 14, color: c.main),
                          const SizedBox(width: 5),
                          Text(
                            'اسحب الخرزة للأسفل أو اضغط',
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
  final double offset;
  final double beadSpacing;
  final double beadRadius;
  final double sway;
  final double gatePulse;
  final int baseCount;
  final int target;
  final bool isDark;
  final Color accentGold;
  final bool completed;

  _AmberTasbihPainter({
    required this.offset,
    required this.beadSpacing,
    required this.beadRadius,
    required this.sway,
    required this.gatePulse,
    required this.baseCount,
    required this.target,
    required this.isDark,
    required this.accentGold,
    required this.completed,
  });

  /// Gentle organic S-curve path down the viewing frame for realistic drape.
  double _curveX(double y, Size size) {
    final normY = (y / size.height) - 0.5; // -0.5 .. +0.5
    final baseCurve = math.sin(normY * math.pi * 1.15) * 18.0;
    final swayShift = math.sin(normY * math.pi * 0.8 + 0.4) * sway * 110.0;
    return size.width * 0.5 + baseCurve + swayShift;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final centerY = size.height * 0.52;

    // 1. Subtle golden resting-gate ring
    final gateCenter = Offset(_curveX(centerY, size), centerY);
    final gateRing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 + gatePulse * 1.6
      ..color = (completed ? const Color(0xFFEFC87B) : accentGold)
          .withValues(alpha: 0.25 + gatePulse * 0.55);
    canvas.drawCircle(
      gateCenter,
      beadRadius + 9 + gatePulse * 8,
      gateRing,
    );

    // 2. Continuous braided dark-brown cord
    final cordPath = Path();
    const steps = 40;
    for (var i = 0; i <= steps; i++) {
      final y = (i / steps) * (size.height + 60) - 30;
      final x = _curveX(y, size);
      if (i == 0) {
        cordPath.moveTo(x, y);
      } else {
        cordPath.lineTo(x, y);
      }
    }
    // Cord shadow
    canvas.drawPath(
      cordPath.shift(const Offset(3, 4)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round
        ..color = Colors.black.withValues(alpha: isDark ? 0.35 : 0.14)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    // Cord base (dark espresso braid matching user photo)
    canvas.drawPath(
      cordPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.6
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF281209),
    );
    // Cord highlight weave
    final weaveShift = offset % 12;
    final weavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = const Color(0xFF6B3E26).withValues(alpha: 0.65);
    for (var y = weaveShift - 12; y < size.height + 12; y += 9) {
      final x = _curveX(y, size);
      canvas.drawLine(
        Offset(x - 2.2, y - 2.2),
        Offset(x + 2.2, y + 2.2),
        weavePaint,
      );
    }

    // 3. Draw only the visible window of amber beads (~7 beads)
    final centerSlot = (offset / beadSpacing).floor();
    final minSlot = centerSlot - 5;
    final maxSlot = centerSlot + 5;

    for (var slot = minSlot; slot <= maxSlot; slot++) {
      final y = centerY + (offset - slot * beadSpacing);
      if (y < -beadRadius * 2 || y > size.height + beadRadius * 2) continue;

      final x = _curveX(y, size);
      final distFromGate = (y - centerY).abs() / (size.height * 0.55);
      final scale = (1.06 - distFromGate * 0.24).clamp(0.76, 1.08);
      final r = beadRadius * scale;

      // Positive bead index mod target for divider/imam placement
      final logicalIdx = ((slot % target) + target) % target;
      final isImam = logicalIdx == 0;
      final isDivider = !isImam && (logicalIdx == 11 || logicalIdx == 22);

      if (isDivider) {
        _drawSpacerDisc(canvas, Offset(x, y), r * 0.92);
      }

      if (isImam) {
        _drawCarvedImam(canvas, Offset(x, y), r);
      } else {
        _drawAmberBead(
          canvas,
          Offset(x, y),
          r,
          slot,
          isHighlighted: (y - centerY).abs() < beadSpacing * 0.34,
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
    return old.offset != offset ||
        old.sway != sway ||
        old.gatePulse != gatePulse ||
        old.baseCount != baseCount ||
        old.target != target ||
        old.isDark != isDark ||
        old.completed != completed;
  }
}
