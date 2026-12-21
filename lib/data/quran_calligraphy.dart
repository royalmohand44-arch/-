/// Verified OpenType `GSUB` ligature helpers for the user-supplied Islamic
/// calligraphy fonts:
/// - `assets/fonts/Elgharib-QCF4 SurahNames (1).ttf` (`ElgharibQCF4SurahNames`):
///   Maps 3-digit Eastern Arabic-Indic numerals (`'٠٠١'`..`'١١٤'`) to all 114
///   royal Madinah Mushaf surah-name calligraphies.
/// - `assets/fonts/Elgharib-Al-Basmala.ttf` (`ElgharibAlBasmala`):
///   Maps ASCII integer strings (`'1'`..`'300'`) to ornate Basmala calligraphies.
///   `'19'` (gid=22) is verified as the classic horizontal Madinah Mushaf Basmala.
abstract final class QuranCalligraphy {
  static const String surahNamesFont = 'ElgharibQCF4SurahNames';
  static const String basmalaFont = 'ElgharibAlBasmala';

  /// Verified wide horizontal Madinah Mushaf Basmala (`gid=22`).
  static const String classicBasmalaKey = '19';

  static const List<String> _arabicIndicDigits = [
    '٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩',
  ];

  /// Converts Surah number `1..114` to the exact 3-digit Eastern Arabic-Indic
  /// ligature sequence (`'٠٠١'`..`'١١٤'`) expected by `ElgharibQCF4SurahNames`.
  static String surahLigature(int surahNumber) {
    final safe = surahNumber.clamp(1, 114);
    final padded = safe.toString().padLeft(3, '0');
    final buf = StringBuffer();
    for (var i = 0; i < padded.length; i++) {
      final d = padded.codeUnitAt(i) - 48;
      buf.write(_arabicIndicDigits[d]);
    }
    return buf.toString();
  }
}
