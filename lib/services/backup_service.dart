import 'dart:convert';
import 'cache_service.dart';
import 'settings_service.dart';

/// Pure local JSON backup & restore for user worship data (no cloud, no extra permissions).
class BackupService {
  static const int schemaVersion = 1;

  static String createBackupJson({
    required SettingsService settings,
    required CacheService cache,
  }) {
    final payload = {
      'app': 'TAAA',
      'schemaVersion': schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': settings.exportData(),
      'bookmarks': cache.getBookmarks(),
      'notes': cache.getNotes(),
    };
    return jsonEncode(payload);
  }

  static Future<void> restoreFromJson({
    required String rawJson,
    required SettingsService settings,
    required CacheService cache,
  }) async {
    final decoded = jsonDecode(rawJson.trim());
    if (decoded is! Map<String, dynamic> || decoded['app'] != 'TAAA') {
      throw const FormatException('ملف النسخة الاحتياطية غير صالح.');
    }
    final settingsData = decoded['settings'];
    if (settingsData is Map<String, dynamic>) {
      await settings.importData(settingsData);
    }
    final bookmarks = decoded['bookmarks'];
    final notes = decoded['notes'];
    await cache.replaceAll(
      bookmarks: bookmarks is Map<String, dynamic> ? bookmarks : null,
      notes: notes is Map<String, dynamic> ? notes : null,
    );
  }
}
