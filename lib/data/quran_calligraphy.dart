/// Direct Private-Use-Area (`cmap`) calligraphy helpers for the patched
/// Elgharib Islamic calligraphy fonts in `assets/fonts/`:
///
/// Why PUA `cmap` instead of `GSUB` ligatures?
/// The original fonts registered their numeric ligature lookups only under
/// `script='latn'`, so HarfBuzz on Android/Flutter (Arabic/DFLT shaping)
/// skipped the ligature and rendered raw digits (`٠٠١`, `19`).
/// Both font files have been surgically patched with direct Unicode BMP PUA
/// `cmap` entries (Format 4, platform 0/3 & 3/1) verified with valid table
/// and whole-font checksums (`0xB1B0AFBA`), guaranteeing 100% deterministic
/// calligraphy rendering on every device without relying on `GSUB`.
///
/// - `assets/fonts/Elgharib-QCF4 SurahNames (1).ttf` (`ElgharibQCF4SurahNames`):
///   - `U+E000` → `gid=3` (`سورة` prefix)
///   - `U+E001..U+E072` → `gid=4..117` (ALL 114 Surahs in exact order)
/// - `assets/fonts/Elgharib-Al-Basmala.ttf` (`ElgharibAlBasmala`):
///   - `U+E100 + n` → exact Basmala glyph for key `n` (`0..300`)
///   - `U+E113` (`key = 19`) → `gid=22` (wide classic Madinah Mushaf Basmala)
abstract final class QuranCalligraphy {
  static const String surahNamesFont = 'ElgharibQCF4SurahNames';
  static const String basmalaFont = 'ElgharibAlBasmala';

  /// Direct PUA codepoint for the word "سورة" (`gid=3`).
  static const String surahWordGlyph = '\uE000';

  /// Direct PUA codepoint for the classic horizontal Madinah Mushaf Basmala
  /// (`key=19` → `gid=22`). Never renders digits on any device.
  static const String classicBasmalaKey = '\uE113';

  /// Returns the direct PUA codepoint (`U+E001..U+E072`) for Surah `1..114`.
  static String surahLigature(int surahNumber) {
    final safe = surahNumber.clamp(1, 114);
    return String.fromCharCode(0xE000 + safe);
  }
}
