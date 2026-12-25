import 'dart:io';
import 'dart:ui' show Color;
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../data/adhan_voices.dart';
import '../data/voice_dhikr.dart';
import 'hijri_service.dart';
import 'prayer_service.dart';
import 'settings_service.dart';
import 'widget_service.dart';

const String kAzanChannelId = 'taaa_azan_channel_v2';
const String kAzanChannelName = 'تنبيهات الأذان';
const String kAzanSilentChannelId = 'taaa_azan_silent_v2';
const String kPrePrayerChannelId = 'taaa_pre_prayer_v1';
const String kAdhkarChannelId = 'taaa_adhkar_v1';
const String kFastingChannelId = 'taaa_fasting_v1';
const Color _kNotifAccent = Color(0xFF282A30);
const String kLegacyAlarmManagerCleanupKey = 'taaa_legacy_alarm_mgr_cleanup_v1';

@pragma('vm:entry-point')
Future<void> azanBackgroundAlarmCallback(int id) async {
  // Intentionally a safe no-op.
  // Legacy AndroidAlarmManager alarms (2000..2005) scheduled by older releases
  // with rescheduleOnReboot: true may fire after an app update and before the
  // user opens the app for the first time. Keeping this entry-point avoids
  // callback resolution crashes while guaranteeing zero duplicate notifications
  // or audio playback.
}

class NotificationService {
  static const String _lastScheduleKey = 'taaa_notifications_last_scheduled_at';
  static const int _nativePrayerHorizonDays = 370;
  static const int _localReminderHorizonDays = 7;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  Future<bool>? _legacyCleanupInFlight;

  Future<void> init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );

    if (Platform.isAndroid) {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.createNotificationChannel(
        const AndroidNotificationChannel(
          kAzanChannelId,
          kAzanChannelName,
          description: 'تنبيهات مواقيت الصلاة بصوت الأذان',
          importance: Importance.max,
          sound: RawResourceAndroidNotificationSound('azan'),
          playSound: true,
          enableVibration: true,
        ),
      );
      await androidImpl?.createNotificationChannel(
        const AndroidNotificationChannel(
          kAzanSilentChannelId,
          'تنبيهات الصلاة (صامت)',
          description: 'تنبيهات مواقيت الصلاة بدون صوت',
          importance: Importance.high,
          playSound: false,
          enableVibration: true,
        ),
      );
      await androidImpl?.createNotificationChannel(
        const AndroidNotificationChannel(
          kPrePrayerChannelId,
          'تذكير قبل الصلاة',
          description: 'تنبيه لطيف قبل دخول وقت الصلاة',
          importance: Importance.high,
          playSound: false,
          enableVibration: true,
        ),
      );
      await androidImpl?.createNotificationChannel(
        const AndroidNotificationChannel(
          kAdhkarChannelId,
          'تذكير الأذكار الأساسية',
          description: 'أذكار الصباح والمساء وما بعد الصلاة وقبل النوم',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );
      await androidImpl?.createNotificationChannel(
        const AndroidNotificationChannel(
          kFastingChannelId,
          'تذكير صيام السنن',
          description: 'تنبيهات الأيام البيض والاثنين والخميس',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );
      for (final item in kVoiceDhikrCatalog) {
        await androidImpl?.createNotificationChannel(
          AndroidNotificationChannel(
            item.channelId,
            'ذكر صوتي: ${item.shortTitle}',
            description: 'تذكير يومي — ${item.shortTitle}',
            importance: Importance.high,
            sound: RawResourceAndroidNotificationSound(item.rawName),
            playSound: true,
            enableVibration: true,
          ),
        );
      }
      try {
        await AndroidAlarmManager.initialize();
      } catch (_) {}
    }

    _initialized = true;
  }

  Future<bool> requestPermissions() async {
    await init();
    if (Platform.isAndroid) {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final notifOk =
          await androidImpl?.requestNotificationsPermission() ?? true;
      try {
        await androidImpl?.requestExactAlarmsPermission();
      } catch (_) {}
      return notifOk;
    }
    if (Platform.isIOS) {
      final iosImpl = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return await iosImpl?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          true;
    }
    return true;
  }

  /// UTC-normalized calendar day index so notification IDs stay stable
  /// across midnight and match AdhanOverlayReceiver.prayerNotificationId.
  static int _epochDay(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day)
          .difference(DateTime.utc(1970, 1, 1))
          .inDays;

  /// Exact-prayer notification IDs: strictly 1000..1069 (7 days x 10 slots).
  static int _prayerNotificationId(int epochDay, int prayerIndex) =>
      1000 + (((epochDay % 7) + 7) % 7) * 10 + prayerIndex;

  /// Pre-prayer reminder IDs: strictly 3000..3069 (never collide with exact prayers).
  static int _prePrayerNotificationId(int epochDay, int prayerIndex) =>
      3000 + (((epochDay % 7) + 7) % 7) * 10 + prayerIndex;

  /// One-time cleanup of legacy AndroidAlarmManager prayer alarms (2000..2005)
  /// scheduled by older app versions. Serialized to prevent concurrent runs.
  /// Returns `true` only when cleanup is already complete or every cancel
  /// succeeds without exceptions; otherwise leaves [kLegacyAlarmManagerCleanupKey]
  /// unset and returns `false` so callers abort new scheduling and retry later.
  Future<bool> _cleanupLegacyAlarmManagerAlarms() {
    if (!Platform.isAndroid) return Future.value(true);
    final inFlight = _legacyCleanupInFlight;
    if (inFlight != null) return inFlight;

    final future = _runLegacyAlarmManagerCleanup();
    _legacyCleanupInFlight = future;
    return future.whenComplete(() {
      if (identical(_legacyCleanupInFlight, future)) {
        _legacyCleanupInFlight = null;
      }
    });
  }

  Future<bool> _runLegacyAlarmManagerCleanup() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(kLegacyAlarmManagerCleanupKey) == true) return true;

      var allSucceeded = true;

      try {
        await AndroidAlarmManager.initialize();
      } catch (_) {
        allSucceeded = false;
      }

      if (allSucceeded) {
        for (var id = 2000; id <= 2005; id++) {
          try {
            await AndroidAlarmManager.cancel(id);
          } catch (_) {
            allSucceeded = false;
          }
        }
      }

      for (var id = 2000; id <= 2005; id++) {
        try {
          await _plugin.cancel(id);
        } catch (_) {
          allSucceeded = false;
        }
      }

      if (allSucceeded) {
        await prefs.setBool(kLegacyAlarmManagerCleanupKey, true);
        return true;
      }
      return false;
    } catch (_) {
      // Leave migration flag unset so it will retry on next scheduling pass.
      return false;
    }
  }

  Future<void> scheduleIfStale({
    required SettingsService settings,
    required PrayerService prayerService,
    Duration maxAge = const Duration(hours: 12),
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getInt(_lastScheduleKey) ?? 0;
    final age = DateTime.now().millisecondsSinceEpoch - last;
    if (last == 0 || age >= maxAge.inMilliseconds) {
      await scheduleDailyPrayers(settings: settings, prayerService: prayerService);
    }
  }

  Future<void> scheduleDailyPrayers({
    required SettingsService settings,
    required PrayerService prayerService,
  }) async {
    await init();
    // Run legacy AndroidAlarmManager cleanup BEFORE scheduling any new alarms.
    // Abort new scheduling if cleanup fails so the migration remains retryable.
    final legacyCleanupOk = await _cleanupLegacyAlarmManagerAlarms();
    if (!legacyCleanupOk) return;
    await _plugin.cancelAll();

    const overlayCh = MethodChannel('app.mr1.taaa/overlay');
    if (!settings.notifEnabled) {
      if (Platform.isAndroid) {
        try {
          await overlayCh.invokeMethod('cancelOverlayAlarms');
        } catch (_) {}
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_lastScheduleKey, DateTime.now().millisecondsSinceEpoch);
      return;
    }

    // Native Android owns exact prayer alarms regardless of overlay permission.
    // It selects the best presentation available when each alarm fires.
    final useNativePrayerAlarms = Platform.isAndroid;

    final now = DateTime.now();
    // Keep a rolling week of local/iOS prayer notices.
    for (var dayOffset = 0; dayOffset < _localReminderHorizonDays; dayOffset++) {
      final targetDate = now.add(Duration(days: dayOffset));
      final epochDay = _epochDay(targetDate);
      final entries = prayerService.calculateForDate(targetDate);

      for (final p in entries) {
        if (!p.isPrayer) continue;
        if (settings.prayerToggles[p.index] == false) continue;

        final fireTime = p.time;
        if (fireTime.isBefore(now.add(const Duration(seconds: 10)))) continue;

        final id = _prayerNotificationId(epochDay, p.index);
        final scheduled = tz.TZDateTime.from(fireTime, tz.local);

        // Skip competing local notification at exact prayer time when the
        // full-screen native Adhan overlay owns that moment on Android.
        if (!useNativePrayerAlarms) {
          final details = NotificationDetails(
            android: AndroidNotificationDetails(
              settings.notifSound ? kAzanChannelId : kAzanSilentChannelId,
              settings.notifSound ? kAzanChannelName : 'تنبيهات الصلاة (صامت)',
              importance: Importance.max,
              priority: Priority.max,
              playSound: settings.notifSound,
              sound: settings.notifSound
                  ? const RawResourceAndroidNotificationSound('azan')
                  : null,
              enableVibration: true,
              fullScreenIntent: true,
              category: AndroidNotificationCategory.alarm,
              visibility: NotificationVisibility.public,
              color: _kNotifAccent,
              subText: 'نداء الصلاة',
              largeIcon: const DrawableResourceAndroidBitmap(
                  'ic_notification_large'),
              styleInformation: BigTextStyleInformation(
                'حَيَّ عَلَى الصَّلَاةِ • حَيَّ عَلَى الْفَلَاحِ\nأقبل إلى صلاة ${p.name} بطمأنينة وخشوع.',
                contentTitle: 'حان الآن وقت صلاة ${p.name}',
                summaryText: 'تطبيق طاعة',
              ),
            ),
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentBanner: true,
              presentList: true,
              presentSound: settings.notifSound,
              sound: settings.notifSound ? 'azan.caf' : null,
            ),
          );

          try {
            await _plugin.zonedSchedule(
              id,
              'حان وقت صلاة ${p.name}',
              'حَيَّ عَلَى الصَّلَاةِ • حَيَّ عَلَى الْفَلَاحِ',
              scheduled,
              details,
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
            );
          } catch (_) {
            try {
              await _plugin.zonedSchedule(
                id,
                'حان وقت صلاة ${p.name}',
                'حَيَّ عَلَى الصَّلَاةِ • حَيَّ عَلَى الْفَلَاحِ',
                scheduled,
                details,
                androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
                uiLocalNotificationDateInterpretation:
                    UILocalNotificationDateInterpretation.absoluteTime,
              );
            } catch (_) {}
          }
        }

        // Optional pre-prayer reminder (separate 3000..3069 range)
        if (settings.preMinutes > 0) {
          final preTime =
              fireTime.subtract(Duration(minutes: settings.preMinutes));
          if (preTime.isAfter(now.add(const Duration(seconds: 10)))) {
            try {
              await _plugin.zonedSchedule(
                _prePrayerNotificationId(epochDay, p.index),
                'تذكير قبل صلاة ${p.name}',
                'متبقٍ ${settings.preMinutes} دقائق على أذان ${p.name}',
                tz.TZDateTime.from(preTime, tz.local),
                NotificationDetails(
                  android: AndroidNotificationDetails(
                    kPrePrayerChannelId,
                    'تذكير قبل الصلاة',
                    importance: Importance.high,
                    priority: Priority.high,
                    color: _kNotifAccent,
                    subText: 'تذكير مبكر',
                    largeIcon: const DrawableResourceAndroidBitmap(
                        'ic_notification_large'),
                    styleInformation: BigTextStyleInformation(
                      'متبقٍ ${settings.preMinutes} دقائق على أذان ${p.name} — استعد للوضوء والصلاة.',
                      contentTitle: 'اقتربت صلاة ${p.name}',
                      summaryText: 'تطبيق طاعة',
                    ),
                  ),
                  iOS: const DarwinNotificationDetails(
                    presentAlert: true,
                    presentBanner: true,
                    presentList: true,
                    presentSound: false,
                  ),
                ),
                androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
                uiLocalNotificationDateInterpretation:
                    UILocalNotificationDateInterpretation.absoluteTime,
              );
            } catch (_) {}
          }
        }
      }
    }

    // Optional fasting reminders: الأيام البيض & الاثنين والخميس
    if (settings.whiteDaysReminder || settings.monThuReminder) {
      for (var d = 1; d <= 32; d++) {
        final target = DateTime(now.year, now.month, now.day).add(Duration(days: d));
        final tomorrow = target.add(const Duration(days: 1));
        final tomorrowHijri = HijriService.fromGregorian(tomorrow);
        String? title;
        String? body;
        if (settings.whiteDaysReminder && tomorrowHijri.isWhiteDay) {
          title = 'تذكير بصيام الأيام البيض';
          body = 'غداً ${tomorrowHijri.format()} — صيامه من السنن المباركة';
        } else if (settings.monThuReminder &&
            (tomorrow.weekday == DateTime.monday ||
                tomorrow.weekday == DateTime.thursday)) {
          final dayName =
              tomorrow.weekday == DateTime.monday ? 'الاثنين' : 'الخميس';
          title = 'تذكير بصيام يوم $dayName';
          body = 'غداً يوم $dayName — تُعرض فيه الأعمال فكن من الصائمين';
        }
        if (title != null && body != null) {
          final fireAt = DateTime(target.year, target.month, target.day, 20, 30);
          if (fireAt.isAfter(now.add(const Duration(seconds: 30)))) {
            try {
              await _plugin.zonedSchedule(
                4000 + d,
                title,
                body,
                tz.TZDateTime.from(fireAt, tz.local),
                NotificationDetails(
                  android: AndroidNotificationDetails(
                    kFastingChannelId,
                    'تذكير صيام السنن',
                    importance: Importance.high,
                    priority: Priority.high,
                    color: _kNotifAccent,
                    subText: 'سنة الصيام',
                    largeIcon: const DrawableResourceAndroidBitmap(
                        'ic_notification_large'),
                    styleInformation: BigTextStyleInformation(
                      body,
                      contentTitle: title,
                      summaryText: 'تطبيق طاعة',
                    ),
                  ),
                  iOS: const DarwinNotificationDetails(
                    presentAlert: true,
                    presentBanner: true,
                    presentList: true,
                    presentSound: true,
                  ),
                ),
                androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
                uiLocalNotificationDateInterpretation:
                    UILocalNotificationDateInterpretation.absoluteTime,
              );
            } catch (_) {}
          }
        }
      }
    }

    // Core daily adhkar reminders (separate collision-free 5000..5099 ID range):
    // - 5000..5001: Morning adhkar (15 min after Fajr)
    // - 5010..5011: Evening adhkar (15 min after Asr)
    // - 5020..5021: Before sleep adhkar (23:00 daily)
    // - 5030..5045: Post-prayer adhkar (10 min after each prayer Adhan)
    Future<void> scheduleAdhkar(
      int id,
      DateTime fireAt,
      String title,
      String body,
    ) async {
      if (!fireAt.isAfter(now.add(const Duration(seconds: 15)))) return;
      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          tz.TZDateTime.from(fireAt, tz.local),
          NotificationDetails(
            android: AndroidNotificationDetails(
              kAdhkarChannelId,
              'تذكير الأذكار الأساسية',
              importance: Importance.high,
              priority: Priority.high,
              color: _kNotifAccent,
              subText: 'الأذكار اليومية',
              largeIcon: const DrawableResourceAndroidBitmap(
                  'ic_notification_large'),
              styleInformation: BigTextStyleInformation(
                body,
                contentTitle: title,
                summaryText: 'تطبيق طاعة',
              ),
            ),
            iOS: const DarwinNotificationDetails(
              presentAlert: true,
              presentBanner: true,
              presentList: true,
              presentSound: true,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      } catch (_) {}
    }

    for (var dayOffset = 0; dayOffset < _localReminderHorizonDays; dayOffset++) {
      final targetDate = now.add(Duration(days: dayOffset));
      final entries = prayerService.calculateForDate(targetDate);

      if (settings.morningAdhkarReminder) {
        final fajr = entries.where((e) => e.index == 0).firstOrNull;
        if (fajr != null) {
          await scheduleAdhkar(
            5000 + dayOffset,
            fajr.time.add(const Duration(minutes: 15)),
            'أذكار الصباح',
            'حافظ على وردك اليومي من أذكار الصباح بعد الفجر',
          );
        }
      }

      if (settings.eveningAdhkarReminder) {
        final asr = entries.where((e) => e.index == 3).firstOrNull;
        if (asr != null) {
          await scheduleAdhkar(
            5010 + dayOffset,
            asr.time.add(const Duration(minutes: 15)),
            'أذكار المساء',
            'حافظ على وردك اليومي من أذكار المساء بعد العصر',
          );
        }
      }

      if (settings.sleepAdhkarReminder) {
        final sleepAt =
            DateTime(targetDate.year, targetDate.month, targetDate.day, 23, 0);
        await scheduleAdhkar(
          5020 + dayOffset,
          sleepAt,
          'أذكار قبل النوم',
          'لا تنم قبل أن تتحصن بأذكار النوم',
        );
      }

      if (settings.afterPrayerAdhkarReminder) {
        for (final p in entries) {
          if (!p.isPrayer) continue;
          if (settings.prayerToggles[p.index] == false) continue;
          await scheduleAdhkar(
            5030 + dayOffset * 10 + p.index,
            p.time.add(const Duration(minutes: 10)),
            'أذكار بعد صلاة ${p.name}',
            'حان وقت أذكار ما بعد الصلاة — تقبل الله منك',
          );
        }
      }
    }

    await WidgetService.updatePrayerWidget(
      settings: settings,
      prayerService: prayerService,
    );

    await scheduleVoiceDhikrReminders(settings);

    // Store a 370-day native prayer inventory. Android activates only the
    // next 16 alarms and replenishes them whenever one is delivered.
    if (useNativePrayerAlarms) {
      try {
        final documents = await getApplicationDocumentsDirectory();
        final voiceDirectory = Directory('${documents.path}/adhan_voices');
        final items = <Map<String, dynamic>>[];
        for (var dayOffset = 0; dayOffset < _nativePrayerHorizonDays; dayOffset++) {
          final targetDate = DateTime(now.year, now.month, now.day)
              .add(Duration(days: dayOffset));
          final epochDay = _epochDay(targetDate);
          final entries = prayerService.calculateForDate(targetDate);
          for (final p in entries) {
            if (!p.isPrayer || settings.prayerToggles[p.index] == false) continue;
            if (!p.time.isAfter(now.add(const Duration(seconds: 10)))) continue;

            final selectedVoice =
                findAdhanVoice(settings.adhanVoiceForPrayer(p.index));
            String voicePath = '';
            if (!selectedVoice.bundled) {
              final file = File('${voiceDirectory.path}/${selectedVoice.file}');
              if (await file.exists() && await file.length() > 1024) {
                voicePath = file.path;
              }
            }
            // Old saved selections may point to a voice that was later deleted.
            // Keep the displayed voice label consistent with the audio fallback.
            final voice = selectedVoice.bundled || voicePath.isNotEmpty
                ? selectedVoice
                : findAdhanVoice(kDefaultAdhanId);
            items.add({
              'timestampMs': p.time.millisecondsSinceEpoch,
              'prayerName': p.name,
              'prayerIndex': p.index,
              'epochDay': epochDay,
              'playSound': settings.notifSound,
              'playDuaa': settings.postAdhanDuaaEnabled,
              'voiceName': voice.name,
              'voicePath': voicePath,
            });
          }
        }
        await overlayCh.invokeMethod('scheduleOverlayAlarms', {'items': items});
      } catch (_) {}
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastScheduleKey, DateTime.now().millisecondsSinceEpoch);
  }

  /// Schedules customizable daily real-voice dhikr reminders across the user's
  /// active waking window using collision-free IDs in 6000..6699 (seven days).
  Future<void> scheduleVoiceDhikrReminders(SettingsService settings) async {
    await init();
    const prefsKey = 'taaa_voice_dhikr_scheduled_ids';
    final prefs = await SharedPreferences.getInstance();
    final oldIds = prefs.getStringList(prefsKey) ?? const [];
    for (final rawId in oldIds) {
      final parsed = int.tryParse(rawId);
      if (parsed != null) {
        try {
          await _plugin.cancel(parsed);
        } catch (_) {}
      }
    }

    if (!settings.notifEnabled || !settings.voiceDhikrEnabled) {
      await prefs.setStringList(prefsKey, const []);
      return;
    }

    final now = DateTime.now();
    final startMin = settings.voiceDhikrStartHour * 60;
    final endMin = settings.voiceDhikrEndHour * 60;
    final windowSpan = (endMin - startMin).clamp(120, 18 * 60);

    // Build an evenly interleaved list of dhikr items for natural variety.
    final queues = <List<VoiceDhikrItem>>[];
    for (final item in kVoiceDhikrCatalog) {
      final count = settings.voiceDhikrCountFor(item.id);
      if (count > 0) {
        queues.add(List<VoiceDhikrItem>.filled(count, item, growable: true));
      }
    }
    final dailySequence = <VoiceDhikrItem>[];
    var added = true;
    while (added && dailySequence.length < 100) {
      added = false;
      for (final q in queues) {
        if (q.isNotEmpty && dailySequence.length < 100) {
          dailySequence.add(q.removeLast());
          added = true;
        }
      }
    }

    if (dailySequence.isEmpty) {
      await prefs.setStringList(prefsKey, const []);
      return;
    }

    final newIds = <String>[];
    var nextId = 6000;
    final total = dailySequence.length;

    for (var dayOffset = 0; dayOffset < _localReminderHorizonDays; dayOffset++) {
      final baseDate =
          DateTime(now.year, now.month, now.day).add(Duration(days: dayOffset));
      for (var i = 0; i < total; i++) {
        if (nextId > 6699) break;
        final item = dailySequence[i];
        final offsetMin = total == 1
            ? (windowSpan ~/ 2)
            : ((i * windowSpan) / (total - 1)).round().clamp(0, windowSpan);
        final fireAt = baseDate.add(Duration(minutes: startMin + offsetMin));
        if (!fireAt.isAfter(now.add(const Duration(seconds: 20)))) continue;

        final id = nextId++;
        try {
          await _plugin.zonedSchedule(
            id,
            item.shortTitle,
            item.arabicText,
            tz.TZDateTime.from(fireAt, tz.local),
            NotificationDetails(
              android: AndroidNotificationDetails(
                item.channelId,
                'ذكر صوتي: ${item.shortTitle}',
                importance: Importance.high,
                priority: Priority.high,
                sound: RawResourceAndroidNotificationSound(item.rawName),
                playSound: true,
                enableVibration: true,
                color: _kNotifAccent,
                subText: 'ذكر يومي',
                largeIcon: const DrawableResourceAndroidBitmap(
                    'ic_notification_large'),
                styleInformation: BigTextStyleInformation(
                  item.arabicText,
                  contentTitle: item.shortTitle,
                  summaryText: 'تطبيق طاعة • حصن المسلم',
                ),
              ),
              iOS: const DarwinNotificationDetails(
                presentAlert: true,
                presentBanner: true,
                presentList: true,
                presentSound: true,
              ),
            ),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
          newIds.add('$id');
        } catch (_) {}
      }
    }

    await prefs.setStringList(prefsKey, newIds);
  }

  Future<void> showTestNotification(String prayerName) async {
    await init();
    await _plugin.show(
      999,
      'اختبار أذان $prayerName',
      'التنبيهات والأذان تعمل بنجاح',
      NotificationDetails(
        android: AndroidNotificationDetails(
          kAzanChannelId,
          kAzanChannelName,
          importance: Importance.max,
          priority: Priority.max,
          sound: const RawResourceAndroidNotificationSound('azan'),
          playSound: true,
          enableVibration: true,
          color: _kNotifAccent,
          subText: 'اختبار التنبيهات',
          largeIcon:
              const DrawableResourceAndroidBitmap('ic_notification_large'),
          styleInformation: BigTextStyleInformation(
            'التنبيهات والأذان تعمل بنجاح على جهازك بالشكل الجديد.',
            contentTitle: 'اختبار أذان $prayerName',
            summaryText: 'تطبيق طاعة',
          ),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentBanner: true,
          presentList: true,
          presentSound: true,
          sound: 'azan.caf',
        ),
      ),
    );
  }
}
