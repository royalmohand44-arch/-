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

  /// Single persistent stop-highlight marker ("علامة الوقوف") key ("surah:ayah").
  String? getStopHighlightKey() {
    final raw = bookmarksBox.get('stop_highlight');
    if (raw is String && raw.trim().isNotEmpty) return raw.trim();
    return null;
  }

  /// Toggles the stop-highlight marker on [key]. Returns true when now marked.
  Future<bool> toggleStopHighlight(String key) async {
    if (getStopHighlightKey() == key) {
      await bookmarksBox.delete('stop_highlight');
      return false;
    }
    await bookmarksBox.put('stop_highlight', key);
    return true;
  }

  /// Personal notes per ayah key ("surah:ayah").
  Map<String, Map<String, dynamic>> getNotes() {
    final raw = bookmarksBox.get('notes');
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k.toString(), Map<String, dynamic>.from(v as Map)));
    }
    return {};
  }

  String? getNote(String key) {
    final note = getNotes()[key]?['note']?.toString().trim();
    return (note == null || note.isEmpty) ? null : note;
  }

  Future<void> saveNote({
    required String key,
    required String label,
    required String text,
    required int page,
    required String note,
  }) async {
    final map = getNotes();
    final cleaned = note.trim();
    if (cleaned.isEmpty) {
      map.remove(key);
    } else {
      map[key] = {
        'label': label,
        'text': text,
        'page': page,
        'note': cleaned,
        'updatedAt': DateTime.now().toIso8601String(),
      };
    }
    await bookmarksBox.put('notes', map);
  }

  Future<void> replaceAll({
    Map<String, dynamic>? bookmarks,
    Map<String, dynamic>? notes,
  }) async {
    if (bookmarks != null) {
      await bookmarksBox.put('items', bookmarks);
    }
    if (notes != null) {
      await bookmarksBox.put('notes', notes);
    }
  }
}
