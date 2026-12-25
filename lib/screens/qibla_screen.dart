import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';
import '../services/qibla_service.dart';
import '../theme/app_theme.dart';
import '../widgets/luxury_toggles.dart';
import '../widgets/ambient_soft_backdrop.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  StreamSubscription<double>? _sub;
  double _heading = 0.0;
  // Unwrapped continuous heading angle (degrees) to avoid 359° -> 0° needle flips
  double _unwrappedHeading = 0.0;
  bool _sensorActive = false;
  bool _sensorFailed = false;
  bool _started = false;
  bool _lockedAligned = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final services = AppServices.of(context);
    final bearing = QiblaService.calculateBearing(
      services.settings.lat,
      services.settings.lng,
    );
    _sub = services.qibla.headingStream().listen(
      (deg) {
        if (!mounted) return;
        // Shortest signed angular delta (-180..+180)
        final delta = ((deg - _heading + 540) % 360) - 180;
        final nextUnwrapped = _sensorActive ? _unwrappedHeading + delta : deg;

        final diff = ((bearing - deg + 540) % 360) - 180;
        final absDiff = diff.abs();

        // Haptic lock at ±2.5° with hysteresis release at ±5.5°
        if (!_lockedAligned && absDiff <= 2.5) {
          _lockedAligned = true;
          if (services.settings.hapticEnabled) {
            HapticFeedback.heavyImpact();
            Future.delayed(const Duration(milliseconds: 90), () {
              if (mounted && _lockedAligned) HapticFeedback.lightImpact();
            });
          }
        } else if (_lockedAligned && absDiff > 5.5) {
          _lockedAligned = false;
        }

        setState(() {
          _heading = deg;
          _unwrappedHeading = nextUnwrapped;
          _sensorActive = true;
        });
      },
      onError: (_) {
        if (!mounted) return;
        setState(() => _sensorFailed = true);
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final c = context.appColors;
    final lat = services.settings.lat;
    final lng = services.settings.lng;
    final bearing = QiblaService.calculateBearing(lat, lng);
    final distanceKm = QiblaService.calculateDistanceKm(lat, lng);
    final diff = ((bearing - _heading + 540) % 360) - 180;
    final aligned = _sensorActive && _lockedAligned;
    final nearAligned = _sensorActive && diff.abs() < 12;

    final targetDialDeg = -_unwrappedHeading;
    final targetQiblaDeg = bearing - _unwrappedHeading;

    String statusLabel;
    if (_sensorFailed) {
      statusLabel = 'المستشعر غير متاح — استخدم زاوية القبلة أدناه';
    } else if (aligned) {
      statusLabel = 'تطابق تام مع اتجاه الكعبة المشرفة';
    } else if (_sensorActive) {
      final dir = diff > 0 ? 'يميناً' : 'يساراً';
      statusLabel = 'انحرف ${diff.abs().round()}° $dir نحو السهم الذهبي';
    } else {
      statusLabel = 'جارٍ معايرة البوصلة…';
    }

    return AmbientSoftBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('اتجاه القبلة')),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                LuxuryStatusBadge(
                  label: statusLabel,
                  active: aligned,
                  icon: _sensorFailed
                      ? Icons.info_outline_rounded
                      : (aligned
                          ? Icons.lock_rounded
                          : Icons.explore_rounded),
                ),
                const SizedBox(height: 28),

                // Isolated RepaintBoundary compass with smooth spring-damped motion
                RepaintBoundary(
                  child: SizedBox(
                    width: 294,
                    height: 294,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Outer pulsing halo when locked onto Kaaba
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          width: aligned ? 290 : 272,
                          height: aligned ? 290 : 272,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: aligned
                                ? c.gold.withValues(alpha: 0.10)
                                : Colors.transparent,
                            boxShadow: aligned
                                ? [
                                    BoxShadow(
                                      color: c.gold.withValues(alpha: 0.35),
                                      blurRadius: 34,
                                      spreadRadius: 2,
                                    ),
                                  ]
                                : [],
                          ),
                        ),

                        // Main dial disc
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          width: 270,
                          height: 270,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: c.card,
                            border: Border.all(
                              color: aligned
                                  ? c.gold
                                  : (nearAligned ? c.main : c.line),
                              width: aligned ? 3.8 : (nearAligned ? 2.6 : 1.8),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: aligned
                                    ? c.gold.withValues(alpha: 0.25)
                                    : Colors.black.withValues(
                                        alpha: c.isDark ? 0.42 : 0.06),
                                blurRadius: 24,
                              ),
                            ],
                          ),
                        ),

                        // Degree tick marks ring + cardinal letters (smoothly damped)
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: targetDialDeg),
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          builder: (context, animDeg, _) {
                            return Transform.rotate(
                              angle: animDeg * math.pi / 180.0,
                              child: SizedBox(
                                width: 256,
                                height: 256,
                                child: CustomPaint(
                                  painter: _CompassTicksPainter(
                                    primary: c.main,
                                    muted: c.muted.withValues(alpha: 0.45),
                                    gold: c.gold,
                                    aligned: aligned,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Stack(
                                      children: [
                                        Align(
                                          alignment: Alignment.topCenter,
                                          child: Text('ش',
                                              style: TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 15,
                                                  color: c.main)),
                                        ),
                                        Align(
                                          alignment: Alignment.bottomCenter,
                                          child: Text('ج',
                                              style: TextStyle(
                                                  color: c.muted,
                                                  fontWeight: FontWeight.w700)),
                                        ),
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: Text('شر',
                                              style: TextStyle(
                                                  color: c.muted,
                                                  fontWeight: FontWeight.w700)),
                                        ),
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child: Text('غ',
                                              style: TextStyle(
                                                  color: c.muted,
                                                  fontWeight: FontWeight.w700)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),

                        // Top fixed alignment notch
                        Positioned(
                          top: 8,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: aligned ? c.gold : c.main,
                            ),
                          ),
                        ),

                        // Smoothly damped Qibla pointer needle
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: targetQiblaDeg),
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          builder: (context, animQiblaDeg, _) {
                            return Transform.rotate(
                              angle: animQiblaDeg * math.pi / 180.0,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.navigation_rounded,
                                    size: aligned ? 78 : 72,
                                    color: aligned ? c.gold : c.main,
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      color: aligned ? c.gold : const Color(0xFF0F2027),
                                      borderRadius: BorderRadius.circular(5),
                                      border: Border.all(
                                        color: aligned
                                            ? Colors.white
                                            : c.gold,
                                        width: 1.6,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.mosque_rounded,
                                      size: 14,
                                      color: aligned
                                          ? (c.isDark
                                              ? TaaaBrand.deepTrenchStart
                                              : TaaaBrand.blueSteelEnd)
                                          : (c.isDark
                                              ? c.gold
                                              : TaaaBrand.blueSteelEnd),
                                    ),
                                  ),
                                  const SizedBox(height: 54),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 26),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _metric(c, 'زاوية القبلة',
                            '${bearing.toStringAsFixed(1)}°'),
                        _metric(c, 'المسافة للكعبة',
                            '${distanceKm.toStringAsFixed(0)} كم'),
                        _metric(c, 'الموقع', services.settings.cityName),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'ضع الهاتف أفقياً وبعيداً عن المعادن. سيهتز الهاتف بلطف فور تطابق اتجاهك مع الكعبة المشرفة (±2.5°).',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: c.muted, height: 1.6),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }

  Widget _metric(AppColors c, String label, String value) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 11.5, color: c.muted)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: c.text,
            fontSize: 14,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _CompassTicksPainter extends CustomPainter {
  final Color primary;
  final Color muted;
  final Color gold;
  final bool aligned;

  _CompassTicksPainter({
    required this.primary,
    required this.muted,
    required this.gold,
    required this.aligned,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = size.width / 2 - 4;
    for (var i = 0; i < 72; i++) {
      final isMajor = i % 9 == 0;
      final isMid = i % 3 == 0;
      final len = isMajor ? 10.0 : (isMid ? 6.5 : 3.5);
      final ang = i * math.pi / 36 - math.pi / 2;
      final p1 = Offset(
        center.dx + math.cos(ang) * outer,
        center.dy + math.sin(ang) * outer,
      );
      final p2 = Offset(
        center.dx + math.cos(ang) * (outer - len),
        center.dy + math.sin(ang) * (outer - len),
      );
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..strokeWidth = isMajor ? 2.2 : 1.1
          ..strokeCap = StrokeCap.round
          ..color = isMajor ? (aligned ? gold : primary) : muted,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CompassTicksPainter old) =>
      old.aligned != aligned || old.primary != primary;
}
