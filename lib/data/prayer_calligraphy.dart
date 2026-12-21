/// Verified glyph mapping for `assets/fonts/Elgharib-5 Prayers.ttf`.
///
/// The font maps ASCII digits `'0'..'5'` to royal Thuluth calligraphy ligatures:
/// - `'0'` → الفروض الخمس
/// - `'1'` → صلاة الفجر
/// - `'2'` → صلاة الظهر
/// - `'3'` → صلاة العصر
/// - `'4'` → صلاة المغرب
/// - `'5'` → صلاة العشاء
abstract final class PrayerCalligraphy {
  static const String fontFamily = 'Elgharib5Prayers';

  /// Header glyph: الفروض الخمس
  static const String fivePrayersHeader = '0';

  /// Returns the calligraphy glyph for a prayer index (0=Fajr, 2=Dhuhr,
  /// 3=Asr, 4=Maghrib, 5=Isha), or null for Sunrise/unknown.
  static String? glyphForIndex(int prayerIndex) {
    return switch (prayerIndex) {
      0 => '1',
      2 => '2',
      3 => '3',
      4 => '4',
      5 => '5',
      _ => null,
    };
  }

  /// Returns the calligraphy glyph matching an Arabic prayer name.
  static String? glyphForName(String name) {
    final n = name.trim();
    if (n.contains('الفجر')) return '1';
    if (n.contains('الظهر')) return '2';
    if (n.contains('العصر')) return '3';
    if (n.contains('المغرب')) return '4';
    if (n.contains('العشاء')) return '5';
    return null;
  }

  /// True for night prayers (Fajr, Maghrib, Isha) that use the night backdrop.
  static bool isNightPrayerName(String name) {
    final n = name.trim();
    return n.contains('الفجر') || n.contains('المغرب') || n.contains('العشاء');
  }
}
