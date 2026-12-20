import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Ambient animated backdrop painted softly inside the Cairo Mosque hero card:
/// twinkling stars + crescent moon at night, gentle warm drifting motes by day,
/// and a faintly rotating Islamic geometric rosette (Rub el Hizb).
class LivingHeroAtmosphere extends StatefulWidget {
  final DateTime now;

  const LivingHeroAtmosphere({super.key, required this.now});

  @override
  State<LivingHeroAtmosphere> createState() => _LivingHeroAtmosphereState();
}

class _LivingHeroAtmosphereState extends State<LivingHeroAtmosphere>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hour = widget.now.hour;
    final isNight = hour >= 19 || hour < 5;
    final isSunset = hour >= 16 && hour < 19;

    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) => CustomPaint(
            painter: _AtmospherePainter(
              progress: _ctrl.value,
              isNight: isNight,
              isSunset: isSunset,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _AtmospherePainter extends CustomPainter {
  final double progress;
  final bool isNight;
  final bool isSunset;

  _AtmospherePainter({
    required this.progress,
    required this.isNight,
    required this.isSunset,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final angle = progress * 2 * math.pi;

    // 1. Faintly rotating sacred 8-point Islamic star (astrolabe motif)
    final starCenter = Offset(size.width * 0.14, size.height * 0.30);
    final starRadius = math.min(size.width, size.height) * 0.42;
    canvas.save();
    canvas.translate(starCenter.dx, starCenter.dy);
    canvas.rotate(angle * 0.35);
    final starPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = const Color(0xFFEFC87B).withValues(alpha: isNight ? 0.14 : 0.10);
    final s = starRadius * 0.72;
    canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: s, height: s), starPaint);
    canvas.rotate(math.pi / 4);
    canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: s, height: s), starPaint);
    canvas.restore();

    // 2. Soft crescent moon glow at night
    if (isNight) {
      final moonCenter = Offset(size.width * 0.12, size.height * 0.24);
      final pulse = 0.85 + 0.15 * math.sin(angle * 2);
      canvas.drawCircle(
        moonCenter,
        24 * pulse,
        Paint()
          ..color = const Color(0xFFEFC87B).withValues(alpha: 0.13)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
      final moonPath = Path()
        ..addOval(Rect.fromCircle(center: moonCenter, radius: 10.5));
      final cutout = Path()
        ..addOval(
          Rect.fromCircle(
            center: moonCenter.translate(4.2, -2.5),
            radius: 9.2,
          ),
        );
      canvas.drawPath(
        Path.combine(PathOperation.difference, moonPath, cutout),
        Paint()..color = const Color(0xFFF6DCA0).withValues(alpha: 0.78),
      );
    }

    // 3. Drifting luminous motes / twinkling stars
    const particleCount = 14;
    for (var i = 0; i < particleCount; i++) {
      final seed = i * 1.73;
      final baseX = ((math.sin(seed * 7.1) * 0.5 + 0.5) * size.width);
      final baseY = ((math.cos(seed * 5.3) * 0.5 + 0.5) * size.height);
      final driftX = math.sin(angle + seed) * 10.0;
      final driftY = isNight
          ? math.cos(angle * 0.8 + seed) * 5.0
          : -((progress * 48 + i * 11) % size.height) * 0.25 + 14.0;
      final twinkle = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(angle * 3 + seed * 2));
      final radius = isNight ? (1.1 + (i % 3) * 0.55) : (1.5 + (i % 3) * 0.75);

      final color = isSunset
          ? const Color(0xFFFFC978)
          : (isNight ? const Color(0xFFFFF2CF) : const Color(0xFFEFC87B));

      canvas.drawCircle(
        Offset(baseX + driftX, (baseY + driftY).clamp(6.0, size.height - 6.0)),
        radius,
        Paint()..color = color.withValues(alpha: (isNight ? 0.65 : 0.30) * twinkle),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AtmospherePainter old) =>
      old.progress != progress || old.isNight != isNight || old.isSunset != isSunset;
}

/// Sleek horizontal celestial sun/moon arc showing exact live progress between
/// Fajr and Maghrib (day) or Maghrib and Fajr (night).
class LivingCelestialArc extends StatelessWidget {
  final DateTime now;
  final DateTime fajr;
  final DateTime maghrib;

  const LivingCelestialArc({
    super.key,
    required this.now,
    required this.fajr,
    required this.maghrib,
  });

  @override
  Widget build(BuildContext context) {
    final isDay = now.isAfter(fajr) && now.isBefore(maghrib);
    final total = isDay
        ? maghrib.difference(fajr).inSeconds.clamp(1, 86400)
        : 12 * 3600;
    final elapsed = isDay
        ? now.difference(fajr).inSeconds
        : now.isAfter(maghrib)
            ? now.difference(maghrib).inSeconds
            : (12 * 3600 - fajr.difference(now).inSeconds);
    final t = (elapsed / total).clamp(0.0, 1.0);

    return SizedBox(
      height: 36,
      width: double.infinity,
      child: CustomPaint(
        painter: _CelestialArcPainter(progress: t, isDay: isDay),
      ),
    );
  }
}

class _CelestialArcPainter extends CustomPainter {
  final double progress;
  final bool isDay;

  _CelestialArcPainter({required this.progress, required this.isDay});

  @override
  void paint(Canvas canvas, Size size) {
    final start = Offset(10, size.height - 6);
    final end = Offset(size.width - 10, size.height - 6);
    final control = Offset(size.width / 2, -6);

    Offset pointAt(double t) {
      final inv = 1 - t;
      final x = inv * inv * start.dx + 2 * inv * t * control.dx + t * t * end.dx;
      final y = inv * inv * start.dy + 2 * inv * t * control.dy + t * t * end.dy;
      return Offset(x, y);
    }

    // Track arc
    final track = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
    canvas.drawPath(
      track,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.22),
    );

    // Illuminated elapsed arc
    final lit = Path();
    const segs = 28;
    final maxSeg = (progress * segs).round().clamp(1, segs);
    for (var i = 0; i <= maxSeg; i++) {
      final pt = pointAt((i / segs).clamp(0.0, progress));
      if (i == 0) {
        lit.moveTo(pt.dx, pt.dy);
      } else {
        lit.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(
      lit,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = isDay
            ? const Color(0xFFEFC87B)
            : const Color(0xFFD7E5F5),
    );

    // Horizon endpoints
    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.55);
    canvas.drawCircle(start, 2.5, dotPaint);
    canvas.drawCircle(end, 2.5, dotPaint);

    // Live sun / moon glowing orb
    final orb = pointAt(progress);
    final orbColor = isDay ? const Color(0xFFFFD87A) : const Color(0xFFEBF2FC);
    canvas.drawCircle(
      orb,
      10,
      Paint()
        ..color = orbColor.withValues(alpha: 0.36)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawCircle(orb, 5.2, Paint()..color = orbColor);
    if (isDay) {
      canvas.drawCircle(orb, 2.8, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _CelestialArcPainter old) =>
      old.progress != progress || old.isDay != isDay;
}

/// Calm breathing Dhikr ticker cycling Prophetic phrases smoothly;
/// tapping launches the Living Tasbih screen directly.
class LivingDhikrTicker extends StatefulWidget {
  final VoidCallback onTap;

  const LivingDhikrTicker({super.key, required this.onTap});

  @override
  State<LivingDhikrTicker> createState() => _LivingDhikrTickerState();
}

class _LivingDhikrTickerState extends State<LivingDhikrTicker>
    with SingleTickerProviderStateMixin {
  static const _phrases = [
    ('سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', 'سُبْحَانَ اللَّهِ العَظِيمِ'),
    ('الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ', 'تملأ الميزان'),
    ('لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ', 'كنز من كنوز الجنة'),
    ('أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ', 'غفران وطمأنينة'),
    ('اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ', 'عشر صلوات بها'),
  ];

  int _idx = 0;
  Timer? _timer;
  late final AnimationController _breathCtrl;

  @override
  void initState() {
    super.initState();
    _breathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (mounted) {
        setState(() => _idx = (_idx + 1) % _phrases.length);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _breathCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final current = _phrases[_idx];

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Breathing luminous lantern orb
              AnimatedBuilder(
                animation: _breathCtrl,
                builder: (_, __) {
                  final s = 0.88 + _breathCtrl.value * 0.24;
                  return Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.main.withValues(alpha: 0.12 + _breathCtrl.value * 0.10),
                      boxShadow: [
                        BoxShadow(
                          color: c.gold.withValues(alpha: 0.16 * _breathCtrl.value),
                          blurRadius: 12 * s,
                        ),
                      ],
                    ),
                    child: Transform.scale(
                      scale: s,
                      child: Icon(
                        Icons.spa_rounded,
                        color: c.main,
                        size: 20,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 600),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.25),
                        end: Offset.zero,
                      ).animate(CurvedAnimation(
                        parent: anim,
                        curve: Curves.easeOutCubic,
                      )),
                      child: child,
                    ),
                  ),
                  child: Column(
                    key: ValueKey(_idx),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        current.$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'UthmanicHafs',
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: c.text,
                        ),
                      ),
                      Text(
                        '${current.$2} • اضغط للتسبيح',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: c.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Icon(Icons.arrow_back_ios_new_rounded, size: 14, color: c.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Animated circular prayer progress ring showing logged daily prayers (0..5).
class LivingPrayerRing extends StatelessWidget {
  final int logged;

  const LivingPrayerRing({super.key, required this.logged});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final ratio = (logged / 5.0).clamp(0.0, 1.0);
    final complete = logged >= 5;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: ratio),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, val, _) => SizedBox(
        width: 48,
        height: 48,
        child: CustomPaint(
          painter: _RingPainter(
            value: val,
            trackColor: c.soft,
            fillColor: complete ? c.gold : c.main,
          ),
          child: Center(
            child: Text(
              '$logged/5',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: complete ? c.gold : c.text,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final Color trackColor;
  final Color fillColor;

  _RingPainter({
    required this.value,
    required this.trackColor,
    required this.fillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = trackColor,
    );
    if (value > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        value * 2 * math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..color = fillColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.value != value || old.fillColor != fillColor;
}

/// Wraps a card with a subtle periodic golden light sheen sweep.
class LivingSheenCard extends StatefulWidget {
  final Widget child;
  final double borderRadius;

  const LivingSheenCard({
    super.key,
    required this.child,
    this.borderRadius = 22,
  });

  @override
  State<LivingSheenCard> createState() => _LivingSheenCardState();
}

class _LivingSheenCardState extends State<LivingSheenCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6800),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: Stack(
        children: [
          widget.child,
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (_, __) {
                  // Sweep gently for the first 28% of the cycle, then rest peacefully
                  final raw = _ctrl.value;
                  if (raw > 0.28) return const SizedBox.shrink();
                  final t = raw / 0.28;
                  final x = -1.6 + t * 3.2;
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment(x - 0.5, -0.6),
                        end: Alignment(x + 0.5, 0.6),
                        colors: [
                          Colors.transparent,
                          const Color(0xFFEFC87B).withValues(alpha: 0.14),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
