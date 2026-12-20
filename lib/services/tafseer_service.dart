import 'dart:convert';
import 'package:flutter/services.dart';

/// Offline Tafseer Al-Muyassar (التفسير الميسر) covering all 6,236 ayahs.
/// Loaded lazily once from `assets/data/tafseer_muyassar.json` (compressed
/// ~0.53 MB inside the APK) so every lookup is instant and works offline.
class TafseerService {
  TafseerService._();

  static final TafseerService instance = TafseerService._();

  Map<String, String>? _cache;
  Future<Map<String, String>>? _loading;

  Future<Map<String, String>> _ensureLoaded() {
    if (_cache != null) return Future.value(_cache!);
    return _loading ??= _load();
  }

  Future<Map<String, String>> _load() async {
    final raw = await rootBundle.loadString('assets/data/tafseer_muyassar.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final map = decoded.map((k, v) => MapEntry(k, v.toString()));
    _cache = map;
    return map;
  }

  /// Returns the Tafseer Al-Muyassar text for `(surahId, ayahNumber)` offline.
  Future<String?> getMuyassar(int surahId, int ayahNumber) async {
    final map = await _ensureLoaded();
    return map['$surahId:$ayahNumber'];
  }
}
