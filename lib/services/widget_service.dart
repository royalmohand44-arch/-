import 'dart:io';
import 'package:flutter/services.dart';
import 'hijri_service.dart';
import 'prayer_service.dart';
import 'settings_service.dart';

class WidgetService {
  static const MethodChannel _channel = MethodChannel('app.mr1.taaa/widget');

  /// Pushes the next prayer & Hijri date to the native Android home screen widget.
  static Future<void> updatePrayerWidget({
    required SettingsService settings,
    required PrayerService prayerService,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      final now = DateTime.now();
      final next = prayerService.nextPrayer(now);
      final hijri = HijriService.fromGregorian(now).format();
      await _channel.invokeMethod('updateWidget', {
        'city': settings.cityName,
        'nextName': next.name,
        'nextTime': PrayerService.formatTime(next.time),
        'hijri': hijri,
      });
    } catch (_) {}
  }
}
