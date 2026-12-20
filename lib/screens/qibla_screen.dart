import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../services/qibla_service.dart';
import '../theme/app_theme.dart';

class QiblaScreen extends StatelessWidget {
  const QiblaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final c = context.appColors;
    final lat = services.settings.lat;
    final lng = services.settings.lng;
    final bearing = QiblaService.calculateBearing(lat, lng);
    final distanceKm = QiblaService.calculateDistanceKm(lat, lng);

    return Scaffold(
      appBar: AppBar(title: const Text('اتجاه القبلة')),
      body: SafeArea(
        child: StreamBuilder<double>(
          stream: services.qibla.headingStream(),
          builder: (context, snap) {
            final heading = snap.data ?? 0.0;
            final qiblaAngle = ((bearing - heading) * math.pi) / 180.0;
            final aligned = ((bearing - heading + 540) % 360 - 180).abs() < 6;

            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: aligned ? c.main : c.soft,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Text(
                        aligned
                            ? 'أنت الآن باتجاه القبلة ✓'
                            : 'حرّك الهاتف حتى يتجه السهم للأعلى',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: aligned ? Colors.white : c.main,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    // Animated Compass Dial
                    SizedBox(
                      width: 280,
                      height: 280,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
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
                                  color: Colors.black
                                      .withValues(alpha: c.isDark ? 0.4 : 0.06),
                                  blurRadius: 24,
                                ),
                              ],
                            ),
                          ),
                          Transform.rotate(
                            angle: (-heading * math.pi) / 180.0,
                            child: SizedBox(
                              width: 240,
                              height: 240,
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
                    const SizedBox(height: 28),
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
                  ],
                ),
              ),
            );
          },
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
              fontWeight: FontWeight.w800, color: c.text, fontSize: 14),
        ),
      ],
    );
  }
}
