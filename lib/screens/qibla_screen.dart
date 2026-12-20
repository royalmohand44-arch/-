import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../services/qibla_service.dart';
import '../theme/app_theme.dart';
import '../widgets/luxury_toggles.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  StreamSubscription<double>? _sub;
  double _heading = 0.0;
  bool _sensorActive = false;
  bool _sensorFailed = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _sub = AppServices.of(context).qibla.headingStream().listen(
      (deg) {
        if (!mounted) return;
        setState(() {
          _heading = deg;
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
    final diff = (bearing - _heading + 540) % 360 - 180;
    final aligned = _sensorActive && diff.abs() < 6;
    final qiblaAngle = ((bearing - _heading) * math.pi) / 180.0;
    final dialAngle = (-_heading * math.pi) / 180.0;

    return Scaffold(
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
                  label: _sensorFailed
                      ? 'المستشعر غير متاح — استخدم زاوية القبلة أدناه'
                      : aligned
                          ? 'أنت الآن باتجاه القبلة'
                          : _sensorActive
                              ? 'حرّك الهاتف أفقياً حتى يتجه السهم للأعلى'
                              : 'جارٍ معايرة البوصلة…',
                  active: aligned,
                  icon: _sensorFailed
                      ? Icons.info_outline_rounded
                      : Icons.verified_rounded,
                ),
                const SizedBox(height: 26),

                // Isolated RepaintBoundary compass so sensor ticks never jank parent UI
                RepaintBoundary(
                  child: SizedBox(
                    width: 280,
                    height: 280,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          width: 270,
                          height: 270,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: c.card,
                            border: Border.all(
                              color: aligned ? c.main : c.line,
                              width: aligned ? 4 : 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: aligned
                                    ? c.main.withValues(alpha: 0.25)
                                    : Colors.black
                                        .withValues(alpha: c.isDark ? 0.4 : 0.06),
                                blurRadius: 24,
                              ),
                            ],
                          ),
                        ),
                        Transform.rotate(
                          angle: dialAngle,
                          child: SizedBox(
                            width: 236,
                            height: 236,
                            child: Stack(
                              children: [
                                Align(
                                  alignment: Alignment.topCenter,
                                  child: Text('ش',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: c.main)),
                                ),
                                Align(
                                  alignment: Alignment.bottomCenter,
                                  child: Text('ج',
                                      style: TextStyle(color: c.muted)),
                                ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Text('شر',
                                      style: TextStyle(color: c.muted)),
                                ),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text('غ',
                                      style: TextStyle(color: c.muted)),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Transform.rotate(
                          angle: qiblaAngle,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.navigation_rounded,
                                  size: 72, color: c.gold),
                              const SizedBox(height: 6),
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: c.main,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                              const SizedBox(height: 54),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),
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
                  'ضع الهاتف أفقياً وبعيداً عن المعادن أو المغناطيس للحصول على أدق قراءة (يمكنك أيضاً تحريكه على شكل رقم 8 للمعايرة).',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: c.muted, height: 1.6),
                ),
              ],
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
          ),
        ),
      ],
    );
  }
}
