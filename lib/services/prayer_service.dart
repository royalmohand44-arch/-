import 'dart:convert';
import 'package:adhan/adhan.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../data/cities.dart';
import '../models/prayer_models.dart';
import 'cache_service.dart';
import 'settings_service.dart';

class PrayerService {
  final SettingsService settings;
  final CacheService cache;

  PrayerService(this.settings, this.cache);

  CalculationParameters _buildParams(String methodKey, String madhabKey) {
    final CalculationParameters params;
    switch (methodKey) {
      case 'ummAlQura':
        params = CalculationMethod.umm_al_qura.getParameters();
        break;
      case 'muslimWorldLeague':
        params = CalculationMethod.muslim_world_league.getParameters();
        break;
      case 'dubai':
        params = CalculationMethod.dubai.getParameters();
        break;
      case 'kuwait':
        params = CalculationMethod.kuwait.getParameters();
        break;
      case 'qatar':
        params = CalculationMethod.qatar.getParameters();
        break;
      case 'karachi':
        params = CalculationMethod.karachi.getParameters();
        break;
      case 'northAmerica':
        params = CalculationMethod.north_america.getParameters();
        break;
      case 'egyptian':
      default:
        params = CalculationMethod.egyptian.getParameters();
        break;
    }
    params.madhab = madhabKey == 'hanafi' ? Madhab.hanafi : Madhab.shafi;
    return params;
  }

  /// Primary offline-first prayer times calculation using `adhan` Dart package.
  List<PrayerEntry> calculateForDate(DateTime date, {double? lat, double? lng}) {
    final coords = Coordinates(lat ?? settings.lat, lng ?? settings.lng);
    final params = _buildParams(settings.calcMethod, settings.madhab);
    final components = DateComponents.from(date);
    final pt = PrayerTimes(coords, components, params);

    DateTime adj(DateTime base, int idx) =>
        base.add(Duration(minutes: settings.prayerOffset(idx)));

    return [
      PrayerEntry(index: 0, name: kPrayerNames[0], time: adj(pt.fajr, 0)),
      PrayerEntry(index: 1, name: kPrayerNames[1], time: adj(pt.sunrise, 1)),
      PrayerEntry(index: 2, name: kPrayerNames[2], time: adj(pt.dhuhr, 2)),
      PrayerEntry(index: 3, name: kPrayerNames[3], time: adj(pt.asr, 3)),
      PrayerEntry(index: 4, name: kPrayerNames[4], time: adj(pt.maghrib, 4)),
      PrayerEntry(index: 5, name: kPrayerNames[5], time: adj(pt.isha, 5)),
    ];
  }

  /// Next upcoming obligatory prayer (skips sunrise).
  PrayerEntry nextPrayer(DateTime now) {
    final today = calculateForDate(now);
    for (final p in today) {
      if (p.isPrayer && p.time.isAfter(now)) return p;
    }
    final tomorrow = calculateForDate(now.add(const Duration(days: 1)));
    return tomorrow.firstWhere((p) => p.index == 0);
  }

  /// Monthly prayer timetable cached in Hive for instant offline viewing.
  List<Map<String, dynamic>> getMonthlyTimetable(int year, int month) {
    final offsetSig = [for (var i = 0; i < 6; i++) settings.prayerOffset(i)].join(',');
    final cacheKey =
        '${year}_${month}_${settings.lat.toStringAsFixed(2)}_${settings.lng.toStringAsFixed(2)}_${settings.calcMethod}_${settings.madhab}_$offsetSig';
    final cached = cache.timetableBox.get(cacheKey);
    if (cached is List && cached.isNotEmpty) {
      return cached.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }

    final daysInMonth = DateTime(year, month + 1, 0).day;
    final rows = <Map<String, dynamic>>[];
    for (var d = 1; d <= daysInMonth; d++) {
      final date = DateTime(year, month, d);
      final times = calculateForDate(date);
      rows.add({
        'day': d,
        'times': times.map((t) => formatTime(t.time)).toList(),
      });
    }
    cache.timetableBox.put(cacheKey, rows);
    return rows;
  }

  /// Secondary online fallback via AlAdhan API (optional sync verification).
  Future<List<String>?> fetchAlAdhanFallback(DateTime date) async {
    try {
      final method = kCalcMethods.firstWhere(
        (m) => m.key == settings.calcMethod,
        orElse: () => kCalcMethods.first,
      );
      final school = settings.madhab == 'hanafi' ? 1 : 0;
      final dateStr =
          '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
      final uri = Uri.parse(
        'https://api.aladhan.com/v1/timings/$dateStr'
        '?latitude=${settings.lat}&longitude=${settings.lng}'
        '&method=${method.aladhanId}&school=$school',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 7));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final t = (data['data']?['timings'] as Map<String, dynamic>?);
      if (t == null) return null;
      return [
        t['Fajr']?.toString() ?? '',
        t['Sunrise']?.toString() ?? '',
        t['Dhuhr']?.toString() ?? '',
        t['Asr']?.toString() ?? '',
        t['Maghrib']?.toString() ?? '',
        t['Isha']?.toString() ?? '',
      ];
    } catch (_) {
      return null;
    }
  }

  /// Request GPS location via `geolocator` and persist coordinates.
  Future<bool> detectGpsLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return false;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return false;
      }
      if (permission == LocationPermission.deniedForever) return false;

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      await settings.setLocation(
        name: 'موقعي الحالي (GPS)',
        latitude: pos.latitude,
        longitude: pos.longitude,
        gps: true,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  static String formatTime(DateTime t) {
    final h12 = t.hour == 0 ? 12 : (t.hour > 12 ? t.hour - 12 : t.hour);
    final mm = t.minute.toString().padLeft(2, '0');
    final suffix = t.hour >= 12 ? 'م' : 'ص';
    return '${h12.toString().padLeft(2, '0')}:$mm $suffix';
  }

  static String formatCountdown(Duration d) {
    if (d.isNegative) return '00:00:00';
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}
