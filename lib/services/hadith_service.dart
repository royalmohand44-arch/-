import 'dart:convert';
import 'package:http/http.dart' as http;

class HadithEntry {
  final int number;
  final int book;
  final String text;
  final String normalized;

  HadithEntry({
    required this.number,
    required this.book,
    required this.text,
  }) : normalized = normalizeArabic(text);

  static String normalizeArabic(String input) {
    return input
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
        .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .toLowerCase();
  }
}

class HadithService {
  static const String _baseUrl =
      'https://raw.githubusercontent.com/royalmohand44-arch/-/main/hadith-packs';

  static final Map<String, List<HadithEntry>> _memoryCache = {};

  static bool isLoaded(String collection) => _memoryCache.containsKey(collection);

  /// Loads Hadith collection online only (never bundled inside APK).
  static Future<List<HadithEntry>> loadCollection(String collection) async {
    final cached = _memoryCache[collection];
    if (cached != null && cached.isNotEmpty) return cached;

    final fileName = collection == 'muslim' ? 'muslim.json' : 'bukhari.json';
    final uri = Uri.parse('$_baseUrl/$fileName');
    final res = await http.get(uri).timeout(const Duration(seconds: 25));
    if (res.statusCode != 200) {
      throw Exception('HTTP ${res.statusCode}');
    }
    final rawList = jsonDecode(utf8.decode(res.bodyBytes)) as List<dynamic>;
    final parsed = <HadithEntry>[];
    for (final item in rawList) {
      if (item is List && item.length >= 3) {
        final numVal = (item[0] as num?)?.toInt() ?? 0;
        final bookVal = (item[1] as num?)?.toInt() ?? 0;
        final txt = (item[2] ?? '').toString().trim();
        if (txt.isNotEmpty) {
          parsed.add(HadithEntry(number: numVal, book: bookVal, text: txt));
        }
      }
    }
    _memoryCache[collection] = parsed;
    return parsed;
  }
}
