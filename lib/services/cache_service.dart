import 'package:hive_flutter/hive_flutter.dart';

class CacheService {
  static const String quranBoxName = 'quran_box';
  static const String adhkarBoxName = 'adhkar_box';
  static const String timetableBoxName = 'timetable_box';
  static const String bookmarksBoxName = 'bookmarks_box';

  late Box quranBox;
  late Box adhkarBox;
  late Box timetableBox;
  late Box bookmarksBox;

  Future<void> init() async {
    await Hive.initFlutter();
    quranBox = await Hive.openBox(quranBoxName);
    adhkarBox = await Hive.openBox(adhkarBoxName);
    timetableBox = await Hive.openBox(timetableBoxName);
    bookmarksBox = await Hive.openBox(bookmarksBoxName);
  }

  Map<String, dynamic> getBookmarks() {
    final raw = bookmarksBox.get('items');
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k.toString(), Map<String, dynamic>.from(v as Map)));
    }
    return {};
  }

  Future<void> toggleBookmark({
    required String key,
    required String label,
    required String text,
    required int page,
  }) async {
    final map = getBookmarks();
    if (map.containsKey(key)) {
      map.remove(key);
    } else {
      map[key] = {
        'label': label,
        'text': text,
        'page': page,
        'savedAt': DateTime.now().toIso8601String(),
      };
    }
    await bookmarksBox.put('items', map);
  }

  bool isBookmarked(String key) => getBookmarks().containsKey(key);
}
