class HijriDate {
  final int year;
  final int month;
  final int day;

  const HijriDate({
    required this.year,
    required this.month,
    required this.day,
  });

  static const List<String> monthNames = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  String get monthName =>
      (month >= 1 && month <= 12) ? monthNames[month - 1] : '';

  String format() => '$day $monthName $year هـ';

  String shortFormat() => '$day $monthName';

  bool get isWhiteDay => day == 13 || day == 14 || day == 15;

  String? get occasion {
    if (month == 1 && day == 1) return 'رأس السنة الهجرية';
    if (month == 1 && day == 9) return 'تاسوعاء';
    if (month == 1 && day == 10) return 'يوم عاشوراء';
    if (month == 9 && day == 1) return 'أول شهر رمضان المبارك';
    if (month == 10 && day == 1) return 'عيد الفطر المبارك';
    if (month == 12 && day >= 1 && day <= 8) return 'أيام ذي الحجة المباركة';
    if (month == 12 && day == 9) return 'يوم عرفة';
    if (month == 12 && day == 10) return 'عيد الأضحى المبارك';
    if (isWhiteDay) return 'الأيام البيض (صيام مستحب)';
    return null;
  }
}

class HijriService {
  /// Accurate offline Gregorian -> Hijri conversion (Kuwaiti / tabular astronomical algorithm).
  static HijriDate fromGregorian(DateTime date, {int dayOffset = 0}) {
    final d = date.add(Duration(days: dayOffset));
    final jd = _gregorianToJulianDay(d.year, d.month, d.day);
    return _julianDayToHijri(jd);
  }

  static int _gregorianToJulianDay(int year, int month, int day) {
    var y = year;
    var m = month;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = y ~/ 100;
    final b = 2 - a + (a ~/ 4);
    return (365.25 * (y + 4716)).floor() +
        (30.6001 * (m + 1)).floor() +
        day +
        b -
        1524;
  }

  static HijriDate _julianDayToHijri(int jd) {
    final l = jd - 1948440 + 10632;
    final n = (l - 1) ~/ 10631;
    final l2 = l - 10631 * n + 354;
    final j = ((10985 - l2) ~/ 5316) * ((50 * l2) ~/ 17719) +
        (l2 ~/ 5670) * ((43 * l2) ~/ 15238);
    final l3 = l2 -
        ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) +
        29;
    final m = (24 * l3) ~/ 709;
    final day = l3 - (709 * m) ~/ 24;
    final year = 30 * n + j - 30;
    return HijriDate(year: year, month: m, day: day);
  }

  /// Returns upcoming blessed days in the next [daysAhead] days (offline).
  static List<({DateTime date, HijriDate hijri, String label})> upcomingBlessedDays({
    int daysAhead = 45,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final items = <({DateTime date, HijriDate hijri, String label})>[];

    for (var i = 0; i < daysAhead; i++) {
      final dt = today.add(Duration(days: i));
      final h = fromGregorian(dt);
      final occ = h.occasion;
      if (occ != null) {
        items.add((date: dt, hijri: h, label: occ));
      } else if (dt.weekday == DateTime.monday || dt.weekday == DateTime.thursday) {
        if (items.length < 18) {
          items.add((
            date: dt,
            hijri: h,
            label: dt.weekday == DateTime.monday
                ? 'صيام الاثنين (سنة نبوية)'
                : 'صيام الخميس (سنة نبوية)',
          ));
        }
      }
      if (items.length >= 24) break;
    }
    return items;
  }

  /// Returns days of the current Gregorian month with their Hijri counterpart.
  static List<({DateTime date, HijriDate hijri})> monthDays(int year, int month) {
    final lastDay = DateTime(year, month + 1, 0).day;
    return List.generate(lastDay, (i) {
      final dt = DateTime(year, month, i + 1);
      return (date: dt, hijri: fromGregorian(dt));
    });
  }
}
