import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/adhan_voices.dart';
import '../data/cities.dart';
import '../data/voice_dhikr.dart';
import '../theme/app_theme.dart';

class SettingsService extends ChangeNotifier {
  static const _kDark = 'taaa_dark';
  static const _kPalette = 'taaa_palette';
  static const _kCalcMethod = 'taaa_calc_method';
  static const _kMadhab = 'taaa_madhab';
  static const _kAdhanVoice = 'taaa_adhan_voice';
  static const _kNotifEnabled = 'taaa_notif_enabled';
  static const _kNotifSound = 'taaa_notif_sound';
  static const _kPreMinutes = 'taaa_pre_minutes';
  static const _kPrayerToggles = 'taaa_prayer_toggles';
  static const _kCityName = 'taaa_city_name';
  static const _kLat = 'taaa_lat';
  static const _kLng = 'taaa_lng';
  static const _kUseGps = 'taaa_use_gps';
  static const _kLastPage = 'taaa_last_page';
  static const _kTasbih = 'taaa_tasbih';
  static const _kTasbihTarget = 'taaa_tasbih_target';
  static const _kPrayerLog = 'taaa_prayer_log';
  static const _kKhatmaDays = 'taaa_khatma_days';
  static const _kKhatmaPages = 'taaa_khatma_pages';
  static const _kFontScale = 'taaa_mushaf_scale';
  static const _kWhiteDaysReminder = 'taaa_white_days_rem';
  static const _kMonThuReminder = 'taaa_mon_thu_rem';
  static const _kMorningAdhkarRem = 'taaa_morning_adhkar_rem';
  static const _kEveningAdhkarRem = 'taaa_evening_adhkar_rem';
  static const _kAfterPrayerAdhkarRem = 'taaa_after_prayer_adhkar_rem';
  static const _kSleepAdhkarRem = 'taaa_sleep_adhkar_rem';
  static const _kPostAdhanDuaa = 'taaa_post_adhan_duaa';
  static const _kKeepScreenOn = 'taaa_keep_screen_on';
  static const _kHapticEnabled = 'taaa_haptic_enabled';
  static const _kReaderToneDefault = 'taaa_reader_tone_default';
  static const _kAutoAdvanceAdhkar = 'taaa_auto_advance_adhkar';
  static const _kShowDailyAyahCard = 'taaa_show_daily_ayah';
  static const _kTasbihSound = 'taaa_tasbih_sound';
  static const _kDailyActivity = 'taaa_daily_activity';
  static const _kAyahReciter = 'taaa_ayah_reciter';
  static const _kAyahRepeat = 'taaa_ayah_repeat';
  static const _kPrayerOffsets = 'taaa_prayer_offsets';
  static const _kTasbihByPhrase = 'taaa_tasbih_by_phrase';
  static const _kTasbihPhraseIdx = 'taaa_tasbih_phrase_idx';
  static const _kPrayerAdhanVoices = 'taaa_prayer_adhan_voices';
  static const _kAdhkarLog = 'taaa_adhkar_log';
  static const _kVoiceDhikrEnabled = 'taaa_voice_dhikr_enabled';
  static const _kVoiceDhikrCounts = 'taaa_voice_dhikr_counts';
  static const _kVoiceDhikrStartHour = 'taaa_voice_dhikr_start_hour';
  static const _kVoiceDhikrEndHour = 'taaa_voice_dhikr_end_hour';

  late SharedPreferences _prefs;

  bool dark = true;
  AppPalette palette = AppPalette.emerald;
  String calcMethod = 'egyptian';
  String madhab = 'shafi';
  String adhanVoice = kDefaultAdhanId;
  bool notifEnabled = true;
  bool notifSound = true;
  int preMinutes = 0;
  Map<int, bool> prayerToggles = {0: true, 2: true, 3: true, 4: true, 5: true};
  String cityName = kCities.first.name;
  double lat = kCities.first.lat;
  double lng = kCities.first.lng;
  bool useGps = false;
  int lastPage = 1;
  int tasbihCount = 0;
  int tasbihTarget = 33;
  Map<String, List<int>> prayerLog = {};
  int khatmaDays = 30;
  Set<int> khatmaPages = {};
  double mushafFontScale = 1.0;
  bool whiteDaysReminder = false;
  bool monThuReminder = false;
  // Core daily adhkar reminders — enabled by default.
  bool morningAdhkarReminder = true;
  bool eveningAdhkarReminder = true;
  bool afterPrayerAdhkarReminder = true;
  bool sleepAdhkarReminder = true;
  // Post-Adhan Duaa ("اللهم رب هذه الدعوة التامة") by Sheikh Al-Shaarawi — ON by default.
  bool postAdhanDuaaEnabled = true;
  bool keepScreenOn = true;
  bool hapticEnabled = true;
  String readerToneDefault = 'auto'; // auto, parchment, pure, night
  bool autoAdvanceAdhkar = true;
  bool showDailyAyahCard = true;
  bool tasbihSound = true;
  String ayahReciter = 'Alafasy_128kbps';
  int ayahRepeat = 1; // 1, 3, 5, or 0 for infinite loop
  Map<String, Map<String, int>> dailyActivity = {};
  /// Per-prayer minute adjustments (-15..+15) to match local mosque Adhan.
  Map<int, int> prayerOffsets = {0: 0, 1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
  /// Independent tasbih count per dhikr phrase index.
  Map<int, int> tasbihCountsByPhrase = {};
  int tasbihSelectedPhrase = 0;
  /// Optional per-prayer custom Adhan voice override (0=Fajr, 2=Dhuhr, 3=Asr, 4=Maghrib, 5=Isha).
  Map<int, String> prayerAdhanVoices = {};
  /// Daily completed adhkar check-in keys per YYYY-MM-DD ('morning', 'evening', 'sleep', 'after_prayer').
  Map<String, List<String>> adhkarLog = {};
  /// Master switch for scheduled real-voice dhikr reminders.
  bool voiceDhikrEnabled = true;
  /// Per-dhikr daily notification count (0..24).
  Map<String, int> voiceDhikrCounts = defaultVoiceDhikrCounts();
  /// Active waking hours for voice dhikr notifications (inclusive start, inclusive end).
  int voiceDhikrStartHour = 8;
  int voiceDhikrEndHour = 22;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    dark = _prefs.getBool(_kDark) ?? true;
    final palIdx = _prefs.getInt(_kPalette) ?? 0;
    palette = AppPalette.values[palIdx.clamp(0, AppPalette.values.length - 1)];
    calcMethod = _prefs.getString(_kCalcMethod) ?? 'egyptian';
    madhab = _prefs.getString(_kMadhab) ?? 'shafi';
    adhanVoice = _prefs.getString(_kAdhanVoice) ?? kDefaultAdhanId;
    notifEnabled = _prefs.getBool(_kNotifEnabled) ?? true;
    notifSound = _prefs.getBool(_kNotifSound) ?? true;
    preMinutes = _prefs.getInt(_kPreMinutes) ?? 0;
    cityName = _prefs.getString(_kCityName) ?? kCities.first.name;
    lat = _prefs.getDouble(_kLat) ?? kCities.first.lat;
    lng = _prefs.getDouble(_kLng) ?? kCities.first.lng;
    useGps = _prefs.getBool(_kUseGps) ?? false;
    lastPage = (_prefs.getInt(_kLastPage) ?? 1).clamp(1, 604);
    tasbihCount = _prefs.getInt(_kTasbih) ?? 0;
    tasbihTarget = _prefs.getInt(_kTasbihTarget) ?? 33;
    khatmaDays = _prefs.getInt(_kKhatmaDays) ?? 30;
    mushafFontScale = (_prefs.getDouble(_kFontScale) ?? 1.0).clamp(0.75, 1.5);
    whiteDaysReminder = _prefs.getBool(_kWhiteDaysReminder) ?? false;
    monThuReminder = _prefs.getBool(_kMonThuReminder) ?? false;
    morningAdhkarReminder = _prefs.getBool(_kMorningAdhkarRem) ?? true;
    eveningAdhkarReminder = _prefs.getBool(_kEveningAdhkarRem) ?? true;
    afterPrayerAdhkarReminder =
        _prefs.getBool(_kAfterPrayerAdhkarRem) ?? true;
    sleepAdhkarReminder = _prefs.getBool(_kSleepAdhkarRem) ?? true;
    postAdhanDuaaEnabled = _prefs.getBool(_kPostAdhanDuaa) ?? true;
    keepScreenOn = _prefs.getBool(_kKeepScreenOn) ?? true;
    hapticEnabled = _prefs.getBool(_kHapticEnabled) ?? true;
    readerToneDefault = _prefs.getString(_kReaderToneDefault) ?? 'auto';
    autoAdvanceAdhkar = _prefs.getBool(_kAutoAdvanceAdhkar) ?? true;
    showDailyAyahCard = _prefs.getBool(_kShowDailyAyahCard) ?? true;
    tasbihSound = _prefs.getBool(_kTasbihSound) ?? true;
    ayahReciter = _prefs.getString(_kAyahReciter) ?? 'Alafasy_128kbps';
    ayahRepeat = _prefs.getInt(_kAyahRepeat) ?? 1;
    tasbihSelectedPhrase = _prefs.getInt(_kTasbihPhraseIdx) ?? 0;

    final rawOffsets = _prefs.getString(_kPrayerOffsets);
    if (rawOffsets != null) {
      try {
        final decoded = jsonDecode(rawOffsets) as Map<String, dynamic>;
        prayerOffsets = {
          for (var i = 0; i < 6; i++)
            i: ((decoded['$i'] as num?)?.toInt() ?? 0).clamp(-15, 15),
        };
      } catch (_) {}
    }

    final rawTasbihMap = _prefs.getString(_kTasbihByPhrase);
    if (rawTasbihMap != null) {
      try {
        final decoded = jsonDecode(rawTasbihMap) as Map<String, dynamic>;
        tasbihCountsByPhrase = decoded.map(
          (k, v) => MapEntry(int.tryParse(k) ?? 0, (v as num).toInt()),
        );
      } catch (_) {}
    } else if (tasbihCount > 0) {
      tasbihCountsByPhrase = {0: tasbihCount};
    }

    final rawActivity = _prefs.getString(_kDailyActivity);
    if (rawActivity != null) {
      try {
        final decoded = jsonDecode(rawActivity) as Map<String, dynamic>;
        dailyActivity = decoded.map(
          (k, v) => MapEntry(
            k,
            (v as Map<String, dynamic>).map(
              (mk, mv) => MapEntry(mk, (mv as num).toInt()),
            ),
          ),
        );
      } catch (_) {}
    }

    final rawToggles = _prefs.getString(_kPrayerToggles);
    if (rawToggles != null) {
      final decoded = jsonDecode(rawToggles) as Map<String, dynamic>;
      prayerToggles = {
        for (final idx in kActualPrayerIndices)
          idx: decoded['$idx'] != false,
      };
    }

    final rawLog = _prefs.getString(_kPrayerLog);
    if (rawLog != null) {
      final decoded = jsonDecode(rawLog) as Map<String, dynamic>;
      prayerLog = decoded.map(
        (k, v) => MapEntry(k, (v as List).map((e) => (e as num).toInt()).toList()),
      );
    }

    final rawKhatma = _prefs.getStringList(_kKhatmaPages);
    if (rawKhatma != null) {
      khatmaPages = rawKhatma.map((e) => int.tryParse(e) ?? 0).where((e) => e > 0).toSet();
    }

    final rawAdhanMap = _prefs.getString(_kPrayerAdhanVoices);
    if (rawAdhanMap != null) {
      try {
        final decoded = jsonDecode(rawAdhanMap) as Map<String, dynamic>;
        prayerAdhanVoices = decoded.map(
          (k, v) => MapEntry(int.tryParse(k) ?? 0, v.toString()),
        );
      } catch (_) {}
    }

    final rawAdhkarLog = _prefs.getString(_kAdhkarLog);
    if (rawAdhkarLog != null) {
      try {
        final decoded = jsonDecode(rawAdhkarLog) as Map<String, dynamic>;
        adhkarLog = decoded.map(
          (k, v) => MapEntry(k, (v as List).map((e) => e.toString()).toList()),
        );
      } catch (_) {}
    }

    voiceDhikrEnabled = _prefs.getBool(_kVoiceDhikrEnabled) ?? true;
    voiceDhikrStartHour = (_prefs.getInt(_kVoiceDhikrStartHour) ?? 8).clamp(4, 14);
    voiceDhikrEndHour = (_prefs.getInt(_kVoiceDhikrEndHour) ?? 22).clamp(16, 23);
    final rawVoiceCounts = _prefs.getString(_kVoiceDhikrCounts);
    if (rawVoiceCounts != null) {
      try {
        final decoded = jsonDecode(rawVoiceCounts) as Map<String, dynamic>;
        final merged = defaultVoiceDhikrCounts();
        for (final entry in decoded.entries) {
          if (merged.containsKey(entry.key)) {
            merged[entry.key] = ((entry.value as num).toInt()).clamp(0, 24);
          }
        }
        voiceDhikrCounts = merged;
      } catch (_) {}
    }
  }

  /// Returns the effective Adhan voice id for [prayerIndex], falling back to
  /// the global default [adhanVoice] when no custom voice is assigned.
  String adhanVoiceForPrayer(int prayerIndex) {
    final custom = prayerAdhanVoices[prayerIndex];
    if (custom != null && custom.isNotEmpty) return custom;
    return adhanVoice;
  }

  /// Assigns a custom Adhan voice for [prayerIndex], or clears the override
  /// when [voiceId] is null/empty.
  Future<void> setPrayerAdhanVoice(int prayerIndex, String? voiceId) async {
    if (voiceId == null || voiceId.isEmpty) {
      prayerAdhanVoices.remove(prayerIndex);
    } else {
      prayerAdhanVoices[prayerIndex] = voiceId;
    }
    await _prefs.setString(
      _kPrayerAdhanVoices,
      jsonEncode(prayerAdhanVoices.map((k, v) => MapEntry('$k', v))),
    );
    notifyListeners();
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  bool isPrayerLogged(int idx) => (prayerLog[_todayKey()] ?? []).contains(idx);

  int todayLoggedCount() => (prayerLog[_todayKey()] ?? []).length;

  Future<void> togglePrayerLogged(int idx) async {
    final key = _todayKey();
    final cur = List<int>.from(prayerLog[key] ?? []);
    if (cur.contains(idx)) {
      cur.remove(idx);
    } else {
      cur.add(idx);
    }
    prayerLog[key] = cur;
    await _prefs.setString(_kPrayerLog, jsonEncode(prayerLog));
    notifyListeners();
  }

  bool isAdhkarLogged(String adhkarKey) =>
      (adhkarLog[_todayKey()] ?? []).contains(adhkarKey);

  Future<void> setAdhkarLogged(String adhkarKey, bool done) async {
    final key = _todayKey();
    final cur = List<String>.from(adhkarLog[key] ?? []);
    if (done) {
      if (!cur.contains(adhkarKey)) cur.add(adhkarKey);
    } else {
      cur.remove(adhkarKey);
    }
    adhkarLog[key] = cur;
    await _prefs.setString(_kAdhkarLog, jsonEncode(adhkarLog));
    notifyListeners();
  }

  int voiceDhikrCountFor(String id) => voiceDhikrCounts[id] ?? 0;

  int get totalDailyVoiceDhikrCount =>
      voiceDhikrCounts.values.fold<int>(0, (a, b) => a + b);

  Future<void> setVoiceDhikrEnabled(bool v) async {
    voiceDhikrEnabled = v;
    await _prefs.setBool(_kVoiceDhikrEnabled, v);
    notifyListeners();
  }

  Future<void> setVoiceDhikrCount(String id, int count) async {
    voiceDhikrCounts[id] = count.clamp(0, 24);
    await _prefs.setString(_kVoiceDhikrCounts, jsonEncode(voiceDhikrCounts));
    notifyListeners();
  }

  Future<void> setVoiceDhikrWindow(int startHour, int endHour) async {
    final s = startHour.clamp(4, 14);
    final e = endHour.clamp(s + 2, 23);
    voiceDhikrStartHour = s;
    voiceDhikrEndHour = e;
    await _prefs.setInt(_kVoiceDhikrStartHour, s);
    await _prefs.setInt(_kVoiceDhikrEndHour, e);
    notifyListeners();
  }

  Future<void> setDark(bool v) async {
    dark = v;
    await _prefs.setBool(_kDark, v);
    notifyListeners();
  }

  Future<void> setPalette(AppPalette p) async {
    palette = p;
    await _prefs.setInt(_kPalette, p.index);
    notifyListeners();
  }

  Future<void> setCalcMethod(String method) async {
    calcMethod = method;
    await _prefs.setString(_kCalcMethod, method);
    notifyListeners();
  }

  Future<void> setMadhab(String value) async {
    madhab = value;
    await _prefs.setString(_kMadhab, value);
    notifyListeners();
  }

  Future<void> setAdhanVoice(String id) async {
    adhanVoice = id;
    await _prefs.setString(_kAdhanVoice, id);
    notifyListeners();
  }

  Future<void> setNotifEnabled(bool v) async {
    notifEnabled = v;
    await _prefs.setBool(_kNotifEnabled, v);
    notifyListeners();
  }

  Future<void> setNotifSound(bool v) async {
    notifSound = v;
    await _prefs.setBool(_kNotifSound, v);
    notifyListeners();
  }

  Future<void> setPreMinutes(int mins) async {
    preMinutes = mins;
    await _prefs.setInt(_kPreMinutes, mins);
    notifyListeners();
  }

  Future<void> togglePrayerNotif(int idx) async {
    prayerToggles[idx] = !(prayerToggles[idx] ?? true);
    await _prefs.setString(
      _kPrayerToggles,
      jsonEncode(prayerToggles.map((k, v) => MapEntry('$k', v))),
    );
    notifyListeners();
  }

  Future<void> setLocation({
    required String name,
    required double latitude,
    required double longitude,
    required bool gps,
  }) async {
    cityName = name;
    lat = latitude;
    lng = longitude;
    useGps = gps;
    await _prefs.setString(_kCityName, name);
    await _prefs.setDouble(_kLat, latitude);
    await _prefs.setDouble(_kLng, longitude);
    await _prefs.setBool(_kUseGps, gps);
    notifyListeners();
  }

  Future<void> setLastPage(int page) async {
    final safe = page.clamp(1, 604);
    if (safe == lastPage) return;
    lastPage = safe;
    await _prefs.setInt(_kLastPage, safe);
    notifyListeners();
  }

  Future<void> setMushafFontScale(double scale) async {
    mushafFontScale = scale.clamp(0.75, 1.5);
    await _prefs.setDouble(_kFontScale, mushafFontScale);
    notifyListeners();
  }

  Future<void> setTasbih(int count) async {
    final delta = count > tasbihCount ? (count - tasbihCount) : 0;
    tasbihCount = count;
    await _prefs.setInt(_kTasbih, count);
    if (delta > 0) {
      await _bumpActivity('t', delta);
    } else {
      notifyListeners();
    }
  }

  Future<void> setTasbihSound(bool v) async {
    tasbihSound = v;
    await _prefs.setBool(_kTasbihSound, v);
    notifyListeners();
  }

  Future<void> setAyahReciter(String slug) async {
    ayahReciter = slug;
    await _prefs.setString(_kAyahReciter, slug);
    notifyListeners();
  }

  Future<void> setAyahRepeat(int count) async {
    ayahRepeat = count;
    await _prefs.setInt(_kAyahRepeat, count);
    notifyListeners();
  }

  Future<void> _bumpActivity(String field, int amount) async {
    final key = _todayKey();
    final bucket = Map<String, int>.from(dailyActivity[key] ?? {});
    bucket[field] = (bucket[field] ?? 0) + amount;
    dailyActivity[key] = bucket;
    // Prune older than 60 days to keep preferences lean
    if (dailyActivity.length > 60) {
      final sorted = dailyActivity.keys.toList()..sort();
      for (final oldKey in sorted.take(dailyActivity.length - 60)) {
        dailyActivity.remove(oldKey);
      }
    }
    await _prefs.setString(_kDailyActivity, jsonEncode(dailyActivity));
    notifyListeners();
  }

  Future<void> recordPageRead() => _bumpActivity('p', 1);
  Future<void> recordAdhkar() => _bumpActivity('a', 1);

  String _keyForDate(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  int todayActivity(String field) => dailyActivity[_todayKey()]?[field] ?? 0;

  /// Consecutive days with any recorded worship (prayer, Quran, Tasbih, Adhkar).
  int currentStreakDays() {
    var streak = 0;
    final now = DateTime.now();
    for (var i = 0; i < 60; i++) {
      final day = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      final key = _keyForDate(day);
      final act = dailyActivity[key];
      final prayers = prayerLog[key]?.length ?? 0;
      final hasAny = prayers > 0 ||
          (act?['p'] ?? 0) > 0 ||
          (act?['t'] ?? 0) > 0 ||
          (act?['a'] ?? 0) > 0;
      if (hasAny) {
        streak++;
      } else if (i == 0) {
        // Still allow counting up from yesterday before the user finishes today
        continue;
      } else {
        break;
      }
    }
    return streak;
  }

  /// Last 7 days ending today, each containing date, prayers, pages, tasbih, adhkar.
  List<Map<String, dynamic>> last7DaysStats() {
    final now = DateTime.now();
    final list = <Map<String, dynamic>>[];
    for (var i = 6; i >= 0; i--) {
      final d = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      final key = _keyForDate(d);
      final act = dailyActivity[key];
      list.add({
        'date': d,
        'key': key,
        'prayers': prayerLog[key]?.length ?? 0,
        'pages': act?['p'] ?? 0,
        'tasbih': act?['t'] ?? 0,
        'adhkar': act?['a'] ?? 0,
      });
    }
    return list;
  }

  Future<void> setTasbihTarget(int target) async {
    tasbihTarget = target;
    await _prefs.setInt(_kTasbihTarget, target);
    notifyListeners();
  }

  int tasbihCountForPhrase(int idx) => tasbihCountsByPhrase[idx] ?? 0;

  Future<void> setTasbihSelectedPhrase(int idx) async {
    tasbihSelectedPhrase = idx;
    await _prefs.setInt(_kTasbihPhraseIdx, idx);
    notifyListeners();
  }

  Future<void> setTasbihForPhrase(int idx, int count) async {
    final prev = tasbihCountsByPhrase[idx] ?? 0;
    final delta = count > prev ? (count - prev) : 0;
    tasbihCountsByPhrase[idx] = count;
    tasbihCount = count;
    await _prefs.setString(
      _kTasbihByPhrase,
      jsonEncode(tasbihCountsByPhrase.map((k, v) => MapEntry('$k', v))),
    );
    await _prefs.setInt(_kTasbih, count);
    if (delta > 0) {
      await _bumpActivity('t', delta);
    } else {
      notifyListeners();
    }
  }

  int prayerOffset(int idx) => (prayerOffsets[idx] ?? 0).clamp(-15, 15);

  Future<void> setPrayerOffset(int idx, int minutes) async {
    prayerOffsets[idx] = minutes.clamp(-15, 15);
    await _prefs.setString(
      _kPrayerOffsets,
      jsonEncode(prayerOffsets.map((k, v) => MapEntry('$k', v))),
    );
    notifyListeners();
  }

  Future<void> resetPrayerOffsets() async {
    prayerOffsets = {0: 0, 1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
    await _prefs.remove(_kPrayerOffsets);
    notifyListeners();
  }

  Map<String, dynamic> exportData() => {
        'dark': dark,
        'palette': palette.index,
        'calcMethod': calcMethod,
        'madhab': madhab,
        'adhanVoice': adhanVoice,
        'notifEnabled': notifEnabled,
        'notifSound': notifSound,
        'preMinutes': preMinutes,
        'prayerToggles': prayerToggles.map((k, v) => MapEntry('$k', v)),
        'prayerOffsets': prayerOffsets.map((k, v) => MapEntry('$k', v)),
        'cityName': cityName,
        'lat': lat,
        'lng': lng,
        'lastPage': lastPage,
        'tasbihCount': tasbihCount,
        'tasbihTarget': tasbihTarget,
        'tasbihCountsByPhrase':
            tasbihCountsByPhrase.map((k, v) => MapEntry('$k', v)),
        'tasbihSelectedPhrase': tasbihSelectedPhrase,
        'prayerLog': prayerLog,
        'khatmaDays': khatmaDays,
        'khatmaPages': khatmaPages.toList(),
        'mushafFontScale': mushafFontScale,
        'readerToneDefault': readerToneDefault,
        'dailyActivity': dailyActivity,
      };

  Future<void> importData(Map<String, dynamic> data) async {
    if (data['calcMethod'] is String) {
      calcMethod = data['calcMethod'] as String;
      await _prefs.setString(_kCalcMethod, calcMethod);
    }
    if (data['madhab'] is String) {
      madhab = data['madhab'] as String;
      await _prefs.setString(_kMadhab, madhab);
    }
    if (data['lastPage'] is num) {
      lastPage = (data['lastPage'] as num).toInt().clamp(1, 604);
      await _prefs.setInt(_kLastPage, lastPage);
    }
    if (data['tasbihTarget'] is num) {
      tasbihTarget = (data['tasbihTarget'] as num).toInt();
      await _prefs.setInt(_kTasbihTarget, tasbihTarget);
    }
    if (data['tasbihCountsByPhrase'] is Map) {
      tasbihCountsByPhrase = (data['tasbihCountsByPhrase'] as Map).map(
        (k, v) => MapEntry(int.tryParse(k.toString()) ?? 0, (v as num).toInt()),
      );
      await _prefs.setString(
        _kTasbihByPhrase,
        jsonEncode(tasbihCountsByPhrase.map((k, v) => MapEntry('$k', v))),
      );
    }
    if (data['prayerOffsets'] is Map) {
      prayerOffsets = {
        for (var i = 0; i < 6; i++)
          i: (((data['prayerOffsets'] as Map)['$i'] as num?)?.toInt() ?? 0)
              .clamp(-15, 15),
      };
      await _prefs.setString(
        _kPrayerOffsets,
        jsonEncode(prayerOffsets.map((k, v) => MapEntry('$k', v))),
      );
    }
    if (data['prayerLog'] is Map) {
      prayerLog = (data['prayerLog'] as Map).map(
        (k, v) => MapEntry(
          k.toString(),
          (v as List).map((e) => (e as num).toInt()).toList(),
        ),
      );
      await _prefs.setString(_kPrayerLog, jsonEncode(prayerLog));
    }
    if (data['khatmaPages'] is List) {
      khatmaPages = (data['khatmaPages'] as List)
          .map((e) => (e as num).toInt())
          .where((e) => e >= 1 && e <= 604)
          .toSet();
      await _prefs.setStringList(
        _kKhatmaPages,
        khatmaPages.map((e) => e.toString()).toList(),
      );
    }
    if (data['dailyActivity'] is Map) {
      dailyActivity = (data['dailyActivity'] as Map).map(
        (k, v) => MapEntry(
          k.toString(),
          (v as Map).map((mk, mv) => MapEntry(mk.toString(), (mv as num).toInt())),
        ),
      );
      await _prefs.setString(_kDailyActivity, jsonEncode(dailyActivity));
    }
    notifyListeners();
  }

  Future<void> setKhatmaDays(int days) async {
    khatmaDays = days;
    await _prefs.setInt(_kKhatmaDays, days);
    notifyListeners();
  }

  Future<void> toggleKhatmaPage(int page) async {
    if (khatmaPages.contains(page)) {
      khatmaPages.remove(page);
    } else {
      khatmaPages.add(page);
    }
    await _prefs.setStringList(
      _kKhatmaPages,
      khatmaPages.map((e) => e.toString()).toList(),
    );
    notifyListeners();
  }

  Future<void> resetKhatma() async {
    khatmaPages.clear();
    await _prefs.remove(_kKhatmaPages);
    notifyListeners();
  }

  Future<void> setWhiteDaysReminder(bool v) async {
    whiteDaysReminder = v;
    await _prefs.setBool(_kWhiteDaysReminder, v);
    notifyListeners();
  }

  Future<void> setMonThuReminder(bool v) async {
    monThuReminder = v;
    await _prefs.setBool(_kMonThuReminder, v);
    notifyListeners();
  }

  Future<void> setMorningAdhkarReminder(bool v) async {
    morningAdhkarReminder = v;
    await _prefs.setBool(_kMorningAdhkarRem, v);
    notifyListeners();
  }

  Future<void> setEveningAdhkarReminder(bool v) async {
    eveningAdhkarReminder = v;
    await _prefs.setBool(_kEveningAdhkarRem, v);
    notifyListeners();
  }

  Future<void> setAfterPrayerAdhkarReminder(bool v) async {
    afterPrayerAdhkarReminder = v;
    await _prefs.setBool(_kAfterPrayerAdhkarRem, v);
    notifyListeners();
  }

  Future<void> setSleepAdhkarReminder(bool v) async {
    sleepAdhkarReminder = v;
    await _prefs.setBool(_kSleepAdhkarRem, v);
    notifyListeners();
  }

  Future<void> setPostAdhanDuaaEnabled(bool v) async {
    postAdhanDuaaEnabled = v;
    await _prefs.setBool(_kPostAdhanDuaa, v);
    notifyListeners();
  }

  Future<void> setKeepScreenOn(bool v) async {
    keepScreenOn = v;
    await _prefs.setBool(_kKeepScreenOn, v);
    notifyListeners();
  }

  Future<void> setHapticEnabled(bool v) async {
    hapticEnabled = v;
    await _prefs.setBool(_kHapticEnabled, v);
    notifyListeners();
  }

  Future<void> setReaderToneDefault(String value) async {
    readerToneDefault = value;
    await _prefs.setString(_kReaderToneDefault, value);
    notifyListeners();
  }

  Future<void> setAutoAdvanceAdhkar(bool v) async {
    autoAdvanceAdhkar = v;
    await _prefs.setBool(_kAutoAdvanceAdhkar, v);
    notifyListeners();
  }

  Future<void> setShowDailyAyahCard(bool v) async {
    showDailyAyahCard = v;
    await _prefs.setBool(_kShowDailyAyahCard, v);
    notifyListeners();
  }

  /// Resets UI/reading preferences safely without wiping saved bookmarks,
  /// prayer history, or khatma progress.
  Future<void> resetDisplayPreferences() async {
    dark = false;
    palette = AppPalette.emerald;
    mushafFontScale = 1.0;
    keepScreenOn = true;
    hapticEnabled = true;
    readerToneDefault = 'auto';
    autoAdvanceAdhkar = true;
    showDailyAyahCard = true;
    tasbihTarget = 33;
    await _prefs.setBool(_kDark, dark);
    await _prefs.setInt(_kPalette, palette.index);
    await _prefs.setDouble(_kFontScale, mushafFontScale);
    await _prefs.setBool(_kKeepScreenOn, keepScreenOn);
    await _prefs.setBool(_kHapticEnabled, hapticEnabled);
    await _prefs.setString(_kReaderToneDefault, readerToneDefault);
    await _prefs.setBool(_kAutoAdvanceAdhkar, autoAdvanceAdhkar);
    await _prefs.setBool(_kShowDailyAyahCard, showDailyAyahCard);
    await _prefs.setInt(_kTasbihTarget, tasbihTarget);
    notifyListeners();
  }
}
