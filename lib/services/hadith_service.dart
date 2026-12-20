import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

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

  static Future<File> _cacheFile(String collection) async {
    final dir = await getApplicationSupportDirectory();
    final folder = Directory('${dir.path}/hadith_cache');
    await folder.create(recursive: true);
    final fileName = collection == 'muslim' ? 'muslim.json' : 'bukhari.json';
    return File('${folder.path}/$fileName');
  }

  static List<HadithEntry> _parse(String rawJson) {
    final rawList = jsonDecode(rawJson) as List<dynamic>;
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
    return parsed;
  }

  /// Online-first Hadith loader (never bundled inside APK), with automatic
  /// local caching after first download so previously read Hadiths stay accessible offline.
  static Future<List<HadithEntry>> loadCollection(String collection) async {
    final cached = _memoryCache[collection];
    if (cached != null && cached.isNotEmpty) return cached;

    final file = await _cacheFile(collection);
    final fileName = collection == 'muslim' ? 'muslim.json' : 'bukhari.json';
    final uri = Uri.parse('$_baseUrl/$fileName');

    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 25));
      if (res.statusCode == 200) {
        final raw = utf8.decode(res.bodyBytes);
        final parsed = _parse(raw);
        _memoryCache[collection] = parsed;
        try {
          await file.writeAsString(raw, flush: true);
        } catch (_) {}
        return parsed;
      }
    } catch (_) {
      // Fallback to local cache when offline
    }

    if (await file.exists()) {
      final localRaw = await file.readAsString();
      if (localRaw.isNotEmpty) {
        final parsed = _parse(localRaw);
        _memoryCache[collection] = parsed;
        return parsed;
      }
    }
    throw Exception('تعذر تحميل الأحاديث — تحقق من اتصال الإنترنت');
  }
}
