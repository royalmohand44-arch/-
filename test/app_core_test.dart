import 'package:flutter_test/flutter_test.dart';
import 'package:taaa/data/sajdah_ayahs.dart';
import 'package:taaa/models/prayer_models.dart';
import 'package:taaa/widgets/daily_checkin_cards.dart';
import 'package:taaa/services/hadith_service.dart';
import 'package:taaa/services/hijri_service.dart';
import 'package:taaa/services/prayer_service.dart';
import 'package:taaa/services/qibla_service.dart';

void main() {
  group('QiblaService math', () {
    test('Cairo bearing toward Kaaba is southeast (~136 deg)', () {
      final bearing = QiblaService.calculateBearing(30.0444, 31.2357);
      expect(bearing, inInclusiveRange(133.0, 140.0));
    });

    test('Cairo distance to Kaaba is ~1285 km', () {
      final km = QiblaService.calculateDistanceKm(30.0444, 31.2357);
      expect(km, inInclusiveRange(1240.0, 1330.0));
    });

    test('Kaaba itself distance is ~0 km', () {
      final km = QiblaService.calculateDistanceKm(21.4225, 39.8262);
      expect(km, lessThan(1.0));
    });
  });

  group('Sajdah detection', () {
    test('Contains all 15 known Qur’anic Sajdah positions', () {
      expect(kSajdahAyahKeys.length, 15);
      expect(isSajdahAyah(32, 15), isTrue);
      expect(isSajdahAyah(96, 19), isTrue);
      expect(isSajdahAyah(1, 1), isFalse);
    });
  });

  group('Arabic normalization', () {
    test('Strips tashkeel and unifies hamzas/taa marbuta/yaa', () {
      final norm = HadithEntry.normalizeArabic('بِسْمِ اللَّهِ الرَّحْمَٰنِ إِنَّمَا الأَعْمَالُ');
      expect(norm.contains('بسم'), isTrue);
      expect(norm.contains('انما'), isTrue);
      expect(norm.contains('الاعمال'), isTrue);
    });
  });

  group('Daily prayer check-in selection', () {
    final prayers = [
      PrayerEntry(index: 0, name: 'الفجر', time: DateTime(2026, 12, 25, 5)),
      PrayerEntry(index: 1, name: 'الشروق', time: DateTime(2026, 12, 25, 6)),
      PrayerEntry(index: 2, name: 'الظهر', time: DateTime(2026, 12, 25, 12)),
      PrayerEntry(index: 3, name: 'العصر', time: DateTime(2026, 12, 25, 15)),
      PrayerEntry(index: 4, name: 'المغرب', time: DateTime(2026, 12, 25, 17)),
      PrayerEntry(index: 5, name: 'العشاء', time: DateTime(2026, 12, 25, 19)),
    ];

    test('does not show yesterday Isha before today Fajr', () {
      expect(currentDuePrayer(prayers, DateTime(2026, 12, 25, 4, 30)), isNull);
    });

    test('returns the most recent prayer already due today', () {
      expect(currentDuePrayer(prayers, DateTime(2026, 12, 25, 13))?.index, 2);
    });
  });

  group('PrayerService formatting', () {
    test('Formats countdown accurately', () {
      expect(
        PrayerService.formatCountdown(const Duration(hours: 2, minutes: 5, seconds: 9)),
        '02:05:09',
      );
      expect(
        PrayerService.formatCountdown(const Duration(seconds: -5)),
        '00:00:00',
      );
    });

    test('Formats morning/evening 12-hour times in Arabic', () {
      expect(PrayerService.formatTime(DateTime(2026, 1, 1, 5, 12)), '05:12 ص');
      expect(PrayerService.formatTime(DateTime(2026, 1, 1, 17, 30)), '05:30 م');
    });
  });

  group('HijriService conversion', () {
    test('Converts valid Gregorian dates cleanly', () {
      final h = HijriService.fromGregorian(DateTime(2026, 12, 19));
      expect(h.year, greaterThan(1440));
      expect(h.month, inInclusiveRange(1, 12));
      expect(h.day, inInclusiveRange(1, 30));
    });
  });
}
