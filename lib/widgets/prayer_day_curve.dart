import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../data/prayer_calligraphy.dart';
import '../models/prayer_models.dart';
import '../services/prayer_service.dart';
import '../theme/app_theme.dart';
import 'photo_card.dart';

/// Luxury prayer-times hero card featuring:
/// 1. The section photo softly blurred on one half and gradually faded across
///    into the emerald surface (`ShaderMask` + `ImageFiltered`).
/// 2. Royal `Elgharib5Prayers` calligraphy (`الفروض الخمس` / next prayer).
/// 3. A physics-inspired smooth sine/Bézier curve plotting all 6 daily prayer
///    stations with a live breathing sun/moon orb gliding along real time.
class PrayerDayCurveCard extends StatefulWidget {
  final List<PrayerEntry> times;
  final PrayerEntry next;

  const PrayerDayCurveCard({
    super.key,
    required this.times,
    required this.next,
  });

  @override
  State<PrayerDayCurveCard> createState() => _PrayerDayCurveCardState();
}

class _PrayerDayCurveCardState extends State<PrayerDayCurveCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  Timer? _clock;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  String _formatCountdown(Duration d) {
    final safe = d.isNegative ? Duration.zero : d;
    final h = safe.inHours.toString().padLeft(2, '0');
    final m = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final s = (safe.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  /// Normalized progress [0.0 .. 1.0] across the 6 stations using piecewise
  /// interpolation between consecutive prayer timestamps.
  double _computeNormalizedProgress() {
    final times = widget.times;
    if (times.length < 2) return 0.5;
    final n = times.length;
    if (_now.isBefore(times.first.time)) {
      return 0.0;
    }
    if (_now.isAfter(times.last.time)) {
      return 1.0;
    }
    for (var i = 0; i < n - 1; i++) {
      final a = times[i].time;
      final b = times[i + 1].time;
      if (!_now.isBefore(a) && !_now.isAfter(b)) {
        final totalMs = math.max(1, b.difference(a).inMilliseconds);
        final elapsedMs = _now.difference(a).inMilliseconds;
        final segT = (elapsedMs / totalMs).clamp(0.0, 1.0);
        return ((i + segT) / (n - 1)).clamp(0.0, 1.0);
      }
    }
    return 0.5;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final nextGlyph = PrayerCalligraphy.glyphForIndex(widget.next.index);
    final countdown = _formatCountdown(widget.next.time.difference(_now));
    final progress = _computeNormalizedProgress();
    final isNightNow = _now.hour >= 18 || _now.hour < 5;

    final baseDark = c.isDark
        ? const Color(0xFF061E18)
        : const Color(0xFF044437);
    final baseDeep = c.isDark
        ? const Color(0xFF04130F)
        : const Color(0xFF052E26);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFEFC87B).withValues(alpha: 0.28),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: c.isDark ? 0.34 : 0.14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Base deep emerald gradient
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [baseDark, baseDeep],
                  ),
                ),
              ),
            ),

            // Half-blurred, gradually faded section photo (fades smoothly from
            // visible-blurred on the left side to transparent on the right).
            Positioned.fill(
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rect) => const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  stops: [0.0, 0.32, 0.62, 0.85],
                  colors: [
                    Color(0xDDFFFFFF),
                    Color(0x99FFFFFF),
                    Color(0x28FFFFFF),
                    Color(0x00FFFFFF),
                  ],
                ).createShader(rect),
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 2.2, sigmaY: 2.2),
                  child: Opacity(
                    opacity: 0.68,
                    child: Image.asset(
                      TaaaPhotos.prayerInterior,
                      fit: BoxFit.cover,
                      alignment: const Alignment(-0.2, 0.0),
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),

            // Subtle vertical vignette so text and curve stay razor-crisp
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.14),
                      Colors.transparent,
                      const Color(0xFF031712).withValues(alpha: 0.72),
                    ],
                  ),
                ),
              ),
            ),

            // Foreground content
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top row: Calligraphy title + next prayer countdown pill
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'الصلاة القادمة',
                                  style: TextStyle(
                                    color: const Color(0xFFEFC87B)
                                        .withValues(alpha: 0.92),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFC87B)
                                        .withValues(alpha: 0.6),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  PrayerCalligraphy.fivePrayersHeader,
                                  style: TextStyle(
                                    fontFamily: PrayerCalligraphy.fontFamily,
                                    fontSize: 18,
                                    height: 1.0,
                                    color: Colors.white.withValues(alpha: 0.68),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            if (nextGlyph != null)
                              Text(
                                nextGlyph,
                                style: const TextStyle(
                                  fontFamily: PrayerCalligraphy.fontFamily,
                                  fontSize: 34,
                                  height: 1.05,
                                  color: Colors.white,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black54,
                                      blurRadius: 10,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Text(
                                widget.next.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.36),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFFEFC87B)
                                    .withValues(alpha: 0.55),
                              ),
                            ),
                            child: Text(
                              PrayerService.formatTime(widget.next.time),
                              style: const TextStyle(
                                color: Color(0xFFEFC87B),
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.timelapse_rounded,
                                  size: 12, color: Colors.white70),
                              const SizedBox(width: 4),
                              Text(
                                countdown,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Physics-inspired interactive Prayer Curve Canvas
                  SizedBox(
                    height: 108,
                    child: AnimatedBuilder(
                      animation: _pulse,
                      builder: (context, _) => CustomPaint(
                        painter: _PrayerCurvePainter(
                          times: widget.times,
                          now: _now,
                          nextIndex: widget.next.index,
                          progress: progress,
                          pulse: _pulse.value,
                          isNightNow: isNightNow,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),

                  // Crisp prayer names & times aligned along the curve (RTL)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: widget.times.map((p) {
                      final isNext = p.index == widget.next.index;
                      final passed = p.time.isBefore(_now);
                      return Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              p.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: isNext ? 11.2 : 10.2,
                                fontWeight:
                                    isNext ? FontWeight.w800 : FontWeight.w600,
                                color: isNext
                                    ? const Color(0xFFEFC87B)
                                    : (passed
                                        ? Colors.white.withValues(alpha: 0.92)
                                        : Colors.white.withValues(alpha: 0.56)),
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              _compactTime(p.time),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 9.2,
                                fontWeight:
                                    isNext ? FontWeight.w700 : FontWeight.w500,
                                color: isNext
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.58),
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _compactTime(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _PrayerCurvePainter extends CustomPainter {
  final List<PrayerEntry> times;
  final DateTime now;
  final int nextIndex;
  final double progress;
  final double pulse;
  final bool isNightNow;

  _PrayerCurvePainter({
    required this.times,
    required this.now,
    required this.nextIndex,
    required this.progress,
    required this.pulse,
    required this.isNightNow,
  });

  /// Smooth physical bell/sine wave peaking at Dhuhr (noon) and dipping softly
  /// at Fajr and Isha, plotted right-to-left to match Arabic reading flow.
  Offset _pointAt(double t, Size size) {
    final padX = size.width * 0.083;
    final usableW = size.width - padX * 2;
    // RTL: t=0 (Fajr) starts on the right edge, t=1 (Isha) ends on the left.
    final x = size.width - padX - t * usableW;
    final baseY = size.height * 0.80;
    final amp = size.height * 0.56;
    // Smooth cosine-shaped daylight arc with gentle horizon shoulders
    final elev = math.pow(math.sin(t * math.pi), 1.15).toDouble();
    final y = baseY - elev * amp;
    return Offset(x, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    const samples = 90;
    final fullPath = Path();
    final activePath = Path();
    final fillPath = Path();

    final baseLineY = size.height * 0.82;

    // Subtle horizon reference line
    final horizonPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(size.width * 0.05, baseLineY),
      Offset(size.width * 0.95, baseLineY),
      horizonPaint,
    );

    // Subtle vertical tick lines from each station to horizon
    final n = times.length;
    for (var i = 0; i < n; i++) {
      final t = n <= 1 ? 0.5 : i / (n - 1);
      final pt = _pointAt(t, size);
      canvas.drawLine(
        pt,
        Offset(pt.dx, baseLineY),
        Paint()
          ..color = Colors.white.withValues(
              alpha: times[i].index == nextIndex ? 0.28 : 0.08)
          ..strokeWidth = 0.8,
      );
    }

    // Build full curve path + elapsed active path + area fill
    for (var i = 0; i <= samples; i++) {
      final t = i / samples;
      final pt = _pointAt(t, size);
      if (i == 0) {
        fullPath.moveTo(pt.dx, pt.dy);
        activePath.moveTo(pt.dx, pt.dy);
        fillPath.moveTo(pt.dx, baseLineY);
        fillPath.lineTo(pt.dx, pt.dy);
      } else {
        fullPath.lineTo(pt.dx, pt.dy);
        if (t <= progress) {
          activePath.lineTo(pt.dx, pt.dy);
          fillPath.lineTo(pt.dx, pt.dy);
        }
      }
    }

    final orbPt = _pointAt(progress, size);
    activePath.lineTo(orbPt.dx, orbPt.dy);
    fillPath.lineTo(orbPt.dx, orbPt.dy);
    fillPath.lineTo(orbPt.dx, baseLineY);
    fillPath.close();

    // Soft golden fill under elapsed path
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFEFC87B).withValues(alpha: 0.28),
            const Color(0xFFEFC87B).withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    // Remaining dim dashed-like translucent track
    canvas.drawPath(
      fullPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    // Glowing elapsed gold arc
    canvas.drawPath(
      activePath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [Color(0xFF4CD3A9), Color(0xFFEFC87B)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    // Station nodes
    for (var i = 0; i < n; i++) {
      final p = times[i];
      final t = n <= 1 ? 0.5 : i / (n - 1);
      final pt = _pointAt(t, size);
      final isNext = p.index == nextIndex;
      final passed = p.time.isBefore(now);

      if (isNext) {
        final ringR = 9.0 + pulse * 4.5;
        canvas.drawCircle(
          pt,
          ringR,
          Paint()
            ..color = const Color(0xFFEFC87B).withValues(alpha: 0.22 * (1 - pulse * 0.4))
            ..style = PaintingStyle.fill,
        );
        canvas.drawCircle(
          pt,
          5.6,
          Paint()..color = const Color(0xFFEFC87B),
        );
        canvas.drawCircle(
          pt,
          2.6,
          Paint()..color = const Color(0xFF042B23),
        );
      } else if (passed) {
        canvas.drawCircle(
          pt,
          4.0,
          Paint()..color = const Color(0xFF4CD3A9),
        );
      } else {
        canvas.drawCircle(
          pt,
          3.4,
          Paint()
            ..color = const Color(0xFF0A3329)
            ..style = PaintingStyle.fill,
        );
        canvas.drawCircle(
          pt,
          3.4,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.45)
            ..strokeWidth = 1.2
            ..style = PaintingStyle.stroke,
        );
      }
    }

    // Live breathing sun/moon orb gliding on the exact current time position
    final orbGlow = Paint()
      ..color = (isNightNow ? const Color(0xFFA7C7FF) : const Color(0xFFFFDE8A))
          .withValues(alpha: 0.26 + pulse * 0.14)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);
    canvas.drawCircle(orbPt, 12 + pulse * 4, orbGlow);

    canvas.drawCircle(
      orbPt,
      6.8,
      Paint()
        ..color = isNightNow ? const Color(0xFFEBF2FF) : const Color(0xFFFFE59A),
    );
    if (isNightNow) {
      // Tiny crescent cutout
      canvas.drawCircle(
        orbPt + const Offset(-2.6, -1.2),
        5.0,
        Paint()..color = const Color(0xFF06251D),
      );
    } else {
      canvas.drawCircle(
        orbPt,
        3.4,
        Paint()..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PrayerCurvePainter old) =>
      old.progress != progress ||
      old.pulse != pulse ||
      old.nextIndex != nextIndex ||
      old.isNightNow != isNightNow;
}
