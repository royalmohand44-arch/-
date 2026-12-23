import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';
import '../data/adhan_voices.dart';
import '../data/cities.dart';
import '../services/prayer_service.dart';
import '../theme/app_theme.dart';
import '../widgets/adhan_overlay.dart';
import '../widgets/floating_pill_nav.dart';
import '../widgets/luxury_toggles.dart';
import '../widgets/prayer_day_curve.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen>
    with WidgetsBindingObserver {
  static const MethodChannel _overlayChannel =
      MethodChannel('app.mr1.taaa/overlay');

  int _tab = 0; // 0 = adhan & voices, 1 = log, 2 = monthly & calc
  bool _gpsLoading = false;
  bool _overlayGranted = false;
  bool _batteryIgnoring = false;
  List<String>? _aladhanTimes;
  bool _apiLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkOverlayPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkOverlayPermission();
    }
  }

  Future<void> _checkOverlayPermission() async {
    if (!Platform.isAndroid) return;
    try {
      final ok = await _overlayChannel.invokeMethod<bool>('canDrawOverlays');
      final bat = await _overlayChannel
          .invokeMethod<bool>('isIgnoringBatteryOptimizations');
      if (mounted) {
        setState(() {
          _overlayGranted = ok == true;
          _batteryIgnoring = bat == true;
        });
      }
    } catch (_) {}
  }

  Future<void> _openBatterySettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _overlayChannel.invokeMethod('openBatteryOptimizationSettings');
    } catch (_) {}
  }

  Future<void> _testNativeOverlay() async {
    if (!Platform.isAndroid) return;
    try {
      final services = AppServices.of(context);
      final voice = findAdhanVoice(services.settings.adhanVoiceForPrayer(3));
      final ok = await _overlayChannel.invokeMethod<bool>(
        'testOverlayNow',
        {
          'prayerName': 'العصر',
          'prayerIndex': 3,
          'playSound': true,
          'playDuaa': services.settings.postAdhanDuaaEnabled,
          'voiceName': voice.name,
        },
      );
      if (!mounted) return;
      if (ok != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تأكد من تفعيل إذن «العرض فوق التطبيقات» أولاً'),
          ),
        );
      }
    } catch (_) {}
  }

  void _showPerPrayerVoiceSheet(
    BuildContext context,
    AppServices services,
    int prayerIndex,
    String prayerName,
  ) {
    final settings = services.settings;
    showModalBottomSheet(
      context: context,
      backgroundColor: context.appColors.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetCtx) {
        final c = context.appColors;
        final maxH = MediaQuery.sizeOf(sheetCtx).height * 0.72;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: ListenableBuilder(
            listenable: settings,
            builder: (_, __) {
              final customId = settings.prayerAdhanVoices[prayerIndex];
              final defaultVoice = findAdhanVoice(settings.adhanVoice);
              return SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'اختيار مؤذن لصلاة $prayerName',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: c.text,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'يمكنك تعيين أذان خاص بهذه الصلاة أو استخدام المؤذن الافتراضي.',
                            style: TextStyle(fontSize: 12, color: c.muted),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                        children: [
                          ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            selected: customId == null,
                            selectedTileColor: c.soft,
                            leading: Icon(
                              customId == null
                                  ? Icons.check_circle_rounded
                                  : Icons.circle_outlined,
                              color: customId == null ? c.main : c.muted,
                            ),
                            title: const Text(
                              'المؤذن الافتراضي للتطبيق',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(defaultVoice.name,
                                style:
                                    TextStyle(fontSize: 12, color: c.muted)),
                            onTap: () async {
                              await settings.setPrayerAdhanVoice(
                                  prayerIndex, null);
                              if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                            },
                          ),
                          const SizedBox(height: 4),
                          ...kAdhanVoices.map((v) {
                            final selected = customId == v.id;
                            return ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              selected: selected,
                              selectedTileColor: c.soft,
                              leading: Icon(
                                selected
                                    ? Icons.check_circle_rounded
                                    : Icons.volume_up_outlined,
                                color: selected ? c.main : c.muted,
                                size: 21,
                              ),
                              title: Text(
                                v.name,
                                style: TextStyle(
                                  fontWeight: selected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: selected ? c.main : c.text,
                                ),
                              ),
                              subtitle: Text(
                                v.bundled
                                    ? 'مدمج ويعمل بدون إنترنت'
                                    : (v.fajr
                                        ? 'موصى به للفجر • ${v.sizeLabel}'
                                        : v.sizeLabel),
                                style:
                                    TextStyle(fontSize: 11.5, color: c.muted),
                              ),
                              trailing: IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'معاينة الصوت',
                                icon: Icon(Icons.play_circle_outline_rounded,
                                    color: c.gold),
                                onPressed: () =>
                                    services.audio.playAdhan(v.id),
                              ),
                              onTap: () async {
                                await settings.setPrayerAdhanVoice(
                                    prayerIndex, v.id);
                                if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                              },
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _showOffsetsSheet(BuildContext context, AppServices services) {
    final names = ['الفجر', 'الشروق', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
    showModalBottomSheet(
      context: context,
      backgroundColor: context.appColors.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetCtx) {
        final c = context.appColors;
        return ListenableBuilder(
          listenable: services.settings,
          builder: (_, __) => Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'تعديل مواقيت الصلاة (±15 دقيقة)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: c.text,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'اضبط كل صلاة بدقائق إضافية أو ناقصة لتطابق مسجدك المحلي.',
                  style: TextStyle(fontSize: 12, color: c.muted),
                ),
                const SizedBox(height: 12),
                ...List.generate(6, (idx) {
                  final off = services.settings.prayerOffset(idx);
                  final sign = off > 0 ? '+$off' : '$off';
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 68,
                          child: Text(
                            names[idx],
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: c.text,
                            ),
                          ),
                        ),
                        IconButton.outlined(
                          visualDensity: VisualDensity.compact,
                          onPressed: () async {
                            await services.settings
                                .setPrayerOffset(idx, off - 1);
                            await services.notifications.scheduleDailyPrayers(
                              settings: services.settings,
                              prayerService: services.prayer,
                            );
                          },
                          icon: const Icon(Icons.remove_rounded, size: 18),
                        ),
                        Expanded(
                          child: Text(
                            '$sign د',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                              color: off == 0 ? c.muted : c.main,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                        ),
                        IconButton.outlined(
                          visualDensity: VisualDensity.compact,
                          onPressed: () async {
                            await services.settings
                                .setPrayerOffset(idx, off + 1);
                            await services.notifications.scheduleDailyPrayers(
                              settings: services.settings,
                              prayerService: services.prayer,
                            );
                          },
                          icon: const Icon(Icons.add_rounded, size: 18),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () async {
                    await services.settings.resetPrayerOffsets();
                    await services.notifications.scheduleDailyPrayers(
                      settings: services.settings,
                      prayerService: services.prayer,
                    );
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('إعادة التصفير للكل'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _requestOverlayPermission() async {
    if (!Platform.isAndroid) return;
    try {
      await _overlayChannel.invokeMethod('requestOverlayPermission');
    } catch (_) {}
  }

  void _openOverlay(int prayerIdx, String name, String timeLabel) {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => AdhanOverlayScreen(
          prayerName: name,
          prayerIndex: prayerIdx,
          timeLabel: timeLabel,
        ),
      ),
    );
  }

  Future<void> _detectGps() async {
    final services = AppServices.of(context);
    setState(() => _gpsLoading = true);
    final ok = await services.prayer.detectGpsLocation();
    if (ok) {
      await services.notifications.scheduleDailyPrayers(
        settings: services.settings,
        prayerService: services.prayer,
      );
    }
    if (mounted) {
      setState(() => _gpsLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok
              ? 'تم تحديد موقعك وتحديث المواقيت والتنبيهات'
              : 'تعذر الوصول إلى GPS، اختر مدينتك يدوياً'),
        ),
      );
    }
  }

  Future<void> _fetchFallback() async {
    final services = AppServices.of(context);
    setState(() => _apiLoading = true);
    final res = await services.prayer.fetchAlAdhanFallback(DateTime.now());
    if (mounted) {
      setState(() {
        _apiLoading = false;
        _aladhanTimes = res;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res != null
              ? 'تمت مطابقة المواقيت بنجاح مع AlAdhan API'
              : 'تعذر الاتصال بالخادم، التطبيق يعمل بالحساب المحلي بدقة'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final settings = services.settings;
    final c = context.appColors;

    return ListenableBuilder(
      listenable: Listenable.merge([settings, services.audio]),
      builder: (context, _) {
        final now = DateTime.now();
        final times = services.prayer.calculateForDate(now);
        final next = services.prayer.nextPrayer(now);
        final hasAudio = services.audio.currentTitle != null;
        final topPad = systemTopInset(context) + 12;
        final bottomPad = navBottomClearance(context, hasAudio: hasAudio);

        return ListView(
          padding: EdgeInsets.fromLTRB(16, topPad, 16, bottomPad),
          children: [
              Row(
                children: [
                  Text(
                    'مواقيت الصلاة والأذان',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: c.text,
                    ),
                  ),
                  const Spacer(),
                  FilledButton.tonalIcon(
                    onPressed: _gpsLoading ? null : _detectGps,
                    icon: _gpsLoading
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location_rounded, size: 16),
                    label: Text(settings.useGps ? 'GPS' : settings.cityName),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Physics-inspired Prayer Day Curve with gradually faded photo
              PrayerDayCurveCard(times: times, next: next),
              const SizedBox(height: 12),

              // Daily prayer times list
              Card(
                child: Column(
                  children: times.map((p) {
                    final isNext = p.index == next.index;
                    final isLast = p.index == 5;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 13),
                      decoration: BoxDecoration(
                        color: isNext ? c.soft : Colors.transparent,
                        border: isLast
                            ? null
                            : Border(bottom: BorderSide(color: c.line)),
                        borderRadius: BorderRadius.vertical(
                          top: p.index == 0
                              ? const Radius.circular(20)
                              : Radius.zero,
                          bottom:
                              isLast ? const Radius.circular(20) : Radius.zero,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            p.isNight
                                ? Icons.nightlight_round
                                : Icons.wb_sunny_rounded,
                            size: 18,
                            color: isNext ? c.main : c.muted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  p.name,
                                  style: TextStyle(
                                    fontWeight: isNext
                                        ? FontWeight.w800
                                        : FontWeight.w700,
                                    color: isNext ? c.main : c.text,
                                    fontSize: 15,
                                  ),
                                ),
                                if (p.isPrayer &&
                                    settings.prayerAdhanVoices[p.index] != null)
                                  Text(
                                    'مؤذن: ${findAdhanVoice(settings.prayerAdhanVoices[p.index]!).name}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: c.gold,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (p.isPrayer)
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'تعيين مؤذن خاص بصلاة ${p.name}',
                              onPressed: () => _showPerPrayerVoiceSheet(
                                context,
                                services,
                                p.index,
                                p.name,
                              ),
                              icon: Icon(
                                Icons.record_voice_over_rounded,
                                size: 18,
                                color:
                                    settings.prayerAdhanVoices[p.index] != null
                                        ? c.gold
                                        : c.muted,
                              ),
                            ),
                          if (p.isPrayer)
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () async {
                                await settings.togglePrayerNotif(p.index);
                                await services.notifications
                                    .scheduleDailyPrayers(
                                  settings: settings,
                                  prayerService: services.prayer,
                                );
                              },
                              icon: Icon(
                                settings.prayerToggles[p.index] != false
                                    ? Icons.notifications_active_rounded
                                    : Icons.notifications_off_outlined,
                                size: 19,
                                color: settings.prayerToggles[p.index] != false
                                    ? c.main
                                    : c.muted,
                              ),
                            ),
                          Text(
                            PrayerService.formatTime(p.time),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: isNext ? c.main : c.text,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),

              // Full-width balanced segmented control (no awkward horizontal clipping)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: c.line),
                ),
                child: Row(
                  children: [
                    _segmentedTab(0, 'الأذان والأصوات', Icons.volume_up_rounded),
                    _segmentedTab(1, 'سجل الصلوات', Icons.task_alt_rounded),
                    _segmentedTab(2, 'الحساب والشهري', Icons.calendar_month_rounded),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              if (_tab == 0) ...[
                // Clean 2x2 quick action buttons grid
                Row(
                  children: [
                    Expanded(
                      child: _actionTile(
                        icon: settings.notifEnabled
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_off_rounded,
                        label: settings.notifEnabled
                            ? 'التنبيهات مفعّلة'
                            : 'تفعيل التنبيهات',
                        highlighted: settings.notifEnabled,
                        onTap: () async {
                          final nextVal = !settings.notifEnabled;
                          if (nextVal) {
                            await services.notifications.requestPermissions();
                          }
                          await settings.setNotifEnabled(nextVal);
                          await services.notifications.scheduleDailyPrayers(
                            settings: settings,
                            prayerService: services.prayer,
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _actionTile(
                        icon: Icons.alarm_on_rounded,
                        label: 'اختبار إشعار',
                        onTap: () =>
                            services.notifications.showTestNotification('الظهر'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _actionTile(
                        icon: Icons.wb_sunny_rounded,
                        label: 'معاينة أذان نهاري',
                        onTap: () => _openOverlay(
                          2,
                          'الظهر',
                          PrayerService.formatTime(times[2].time),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _actionTile(
                        icon: Icons.nightlight_round,
                        label: 'معاينة أذان ليلي',
                        onTap: () => _openOverlay(
                          4,
                          'المغرب',
                          PrayerService.formatTime(times[4].time),
                        ),
                      ),
                    ),
                  ],
                ),
                if (Platform.isAndroid) ...[
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      child: Column(
                        children: [
                          LuxuryToggleTile(
                            title: 'العرض فوق التطبيقات للأذان',
                            subtitle: _overlayGranted
                                ? 'مفعّل — تظهر نافذة الأذان تلقائياً فوق التطبيقات'
                                : 'اضغط لمنح الإذن لتشغيل نافذة الأذان فوق التطبيقات',
                            icon: Icons.layers_rounded,
                            value: _overlayGranted,
                            onChanged: (_) => _requestOverlayPermission(),
                          ),
                          if (_overlayGranted) ...[
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: _testNativeOverlay,
                                icon: const Icon(Icons.open_in_new_rounded,
                                    size: 16),
                                label: const Text('تجربة نافذة الأذان الآن'),
                              ),
                            ),
                          ],
                          const Divider(height: 12),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.battery_charging_full_rounded,
                              color: _batteryIgnoring ? c.main : c.gold,
                            ),
                            title: Text(
                              'استثناء من توفير البطارية',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: c.text,
                              ),
                            ),
                            subtitle: Text(
                              _batteryIgnoring
                                  ? 'مُستثنى — الأذان سيعمل بدقة في الخلفية'
                                  : 'يُنصح باستثناء «طاعة» لمنع النظام من إيقاف الأذان',
                              style: TextStyle(fontSize: 11.5, color: c.muted),
                            ),
                            trailing: Icon(
                              _batteryIgnoring
                                  ? Icons.check_circle_rounded
                                  : Icons.arrow_back_ios_new_rounded,
                              size: _batteryIgnoring ? 20 : 14,
                              color: _batteryIgnoring ? c.main : c.muted,
                            ),
                            onTap: _openBatterySettings,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Card(
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    leading: CircleAvatar(
                      backgroundColor: c.soft,
                      foregroundColor: c.main,
                      child: const Icon(Icons.tune_rounded, size: 20),
                    ),
                    title: Text(
                      'تعديل مواقيت الصلاة (±15 دقيقة)',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: c.text,
                      ),
                    ),
                    subtitle: Text(
                      'لمطابقة أذان مسجدك المحلي بالدقيقة',
                      style: TextStyle(fontSize: 11.5, color: c.muted),
                    ),
                    trailing: Icon(Icons.arrow_back_ios_new_rounded,
                        size: 14, color: c.muted),
                    onTap: () => _showOffsetsSheet(context, services),
                  ),
                ),
                const SizedBox(height: 14),

                // 14 Adhan Voices library
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'أصوات الأذان (14 مؤذناً)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: c.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'ناصر القطامي مُدمج مع التطبيق ويعمل بدون إنترنت — ويمكنك تحميل أي مؤذن آخر براحتك.',
                          style: TextStyle(fontSize: 12, color: c.muted),
                        ),
                        const SizedBox(height: 10),
                        ...kAdhanVoices.map((voice) {
                          final ready = voice.bundled ||
                              services.audio.downloadedVoices
                                  .contains(voice.id);
                          final active = settings.adhanVoice == voice.id;
                          final pct = services.audio.downloadProgress[voice.id];
                          final playingThis =
                              services.audio.currentId == 'adhan:${voice.id}' &&
                                  services.audio.isPlaying;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: active ? c.soft : c.bg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: active ? c.main : c.line),
                            ),
                            child: Row(
                              children: [
                                IconButton.filledTonal(
                                  style: IconButton.styleFrom(
                                    backgroundColor:
                                        playingThis ? c.main : c.card,
                                    foregroundColor:
                                        playingThis ? Colors.white : c.main,
                                    minimumSize: const Size(36, 36),
                                  ),
                                  onPressed: ready
                                      ? () {
                                          if (playingThis) {
                                            services.audio.stop();
                                          } else {
                                            services.audio.playAdhan(voice.id);
                                          }
                                        }
                                      : null,
                                  icon: Icon(
                                    playingThis
                                        ? Icons.stop_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        voice.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: c.text,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      Text(
                                        voice.bundled
                                            ? 'مُدمج • يعمل بدون إنترنت'
                                            : ready
                                                ? 'محمّل • ${voice.sizeLabel}'
                                                : voice.sizeLabel,
                                        style: TextStyle(
                                            fontSize: 11, color: c.muted),
                                      ),
                                    ],
                                  ),
                                ),
                                if (ready) ...[
                                  FilledButton.tonal(
                                    style: FilledButton.styleFrom(
                                      backgroundColor:
                                          active ? c.main : c.card,
                                      foregroundColor:
                                          active ? Colors.white : c.text,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12),
                                    ),
                                    onPressed: () =>
                                        settings.setAdhanVoice(voice.id),
                                    child: Text(
                                      active ? 'مُفعّل' : 'اختيار',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  if (!voice.bundled)
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => services.audio
                                          .deleteAdhanVoice(voice),
                                      icon: Icon(Icons.delete_outline_rounded,
                                          size: 18, color: c.muted),
                                    ),
                                ] else
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 6),
                                    ),
                                    onPressed: pct != null
                                        ? null
                                        : () async {
                                            final ok = await services.audio
                                                .downloadAdhanVoice(voice);
                                            if (mounted && !ok) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                      'تعذر التحميل، تأكد من الاتصال بالإنترنت'),
                                                ),
                                              );
                                            }
                                          },
                                    icon: const Icon(Icons.download_rounded,
                                        size: 15),
                                    label: Text(
                                      pct != null ? '$pct%' : 'تحميل',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ],

              if (_tab == 1)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'سجل صلوات اليوم (${settings.todayLoggedCount()} / 5)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: c.text,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...kActualPrayerIndices.map((idx) {
                          final done = settings.isPrayerLogged(idx);
                          final p = times.firstWhere((e) => e.index == idx);
                          return LuxuryCheckTile(
                            title: p.name,
                            subtitle: PrayerService.formatTime(p.time),
                            checked: done,
                            doneLabel: 'تُقُبِّل الله',
                            onTap: () => settings.togglePrayerLogged(idx),
                          );
                        }),
                      ],
                    ),
                  ),
                ),

              if (_tab == 2) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'إعدادات الحساب والمدينة',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: c.text,
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: settings.cityName,
                          decoration:
                              const InputDecoration(labelText: 'المدينة'),
                          items: kCities
                              .map((city) => DropdownMenuItem(
                                    value: city.name,
                                    child: Text(city.name),
                                  ))
                              .toList(),
                          onChanged: (name) async {
                            if (name == null) return;
                            final city =
                                kCities.firstWhere((x) => x.name == name);
                            await settings.setLocation(
                              name: city.name,
                              latitude: city.lat,
                              longitude: city.lng,
                              gps: false,
                            );
                            await services.notifications.scheduleDailyPrayers(
                              settings: settings,
                              prayerService: services.prayer,
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: settings.calcMethod,
                          decoration:
                              const InputDecoration(labelText: 'طريقة الحساب'),
                          items: kCalcMethods
                              .map((m) => DropdownMenuItem(
                                    value: m.key,
                                    child: Text(m.label),
                                  ))
                              .toList(),
                          onChanged: (key) async {
                            if (key == null) return;
                            await settings.setCalcMethod(key);
                            await services.notifications.scheduleDailyPrayers(
                              settings: settings,
                              prayerService: services.prayer,
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: settings.madhab,
                          decoration:
                              const InputDecoration(labelText: 'مذهب العصر'),
                          items: const [
                            DropdownMenuItem(
                                value: 'shafi',
                                child: Text('الجمهور (شافعي / مالكي / حنبلي)')),
                            DropdownMenuItem(
                                value: 'hanafi', child: Text('الحنفي')),
                          ],
                          onChanged: (v) async {
                            if (v == null) return;
                            await settings.setMadhab(v);
                            await services.notifications.scheduleDailyPrayers(
                              settings: settings,
                              prayerService: services.prayer,
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _apiLoading ? null : _fetchFallback,
                          icon: const Icon(Icons.sync_rounded, size: 16),
                          label: Text(_apiLoading
                              ? 'جارٍ المطابقة…'
                              : 'مطابقة احتياطية عبر AlAdhan API'),
                        ),
                        if (_aladhanTimes != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'مطابقة اليوم: ${_aladhanTimes!.take(6).join(' • ')}',
                            style: TextStyle(fontSize: 11.5, color: c.muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _monthlyTimetableCard(context, services),
              ],
            ],
          );
      },
    );
  }

  Widget _segmentedTab(int index, String label, IconData icon) {
    final c = context.appColors;
    final active = _tab == index;
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _tab = index);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            decoration: BoxDecoration(
              color: active ? c.main : Colors.transparent,
              borderRadius: BorderRadius.circular(24),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: c.main.withValues(alpha: 0.28),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: active ? (c.isDark ? c.bg : Colors.white) : c.muted,
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    color: active ? (c.isDark ? c.bg : Colors.white) : c.text,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool highlighted = false,
  }) {
    final c = context.appColors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: highlighted ? c.main : c.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: highlighted ? c.main : c.line,
            ),
            boxShadow: highlighted
                ? [
                    BoxShadow(
                      color: c.main.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: highlighted ? (c.isDark ? c.bg : Colors.white) : c.main,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: highlighted
                        ? (c.isDark ? c.bg : Colors.white)
                        : c.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _monthlyTimetableCard(BuildContext context, AppServices services) {
    final c = context.appColors;
    final now = DateTime.now();
    final rows = services.prayer.getMonthlyTimetable(now.year, now.month);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: c.isDark
                    ? [const Color(0xFF282A30), const Color(0xFF212328)]
                    : [const Color(0xFF282A30), const Color(0xFF212328)],
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.table_chart_rounded,
                    color: Color(0xFFEFC87B), size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'إمساكية الشهر (${now.month} / ${now.year})',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'دون إنترنت',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFEFC87B),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 15,
              horizontalMargin: 12,
              headingRowHeight: 40,
              headingRowColor: WidgetStatePropertyAll(c.soft),
              dataRowMinHeight: 36,
              dataRowMaxHeight: 40,
              dividerThickness: 0.6,
              columns: [
                'اليوم',
                'الفجر',
                'الشروق',
                'الظهر',
                'العصر',
                'المغرب',
                'العشاء',
              ]
                  .map(
                    (h) => DataColumn(
                      label: Text(
                        h,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: c.main,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              rows: rows.asMap().entries.map((entry) {
                final i = entry.key;
                final r = entry.value;
                final isToday = r['day'] == now.day;
                final tList = (r['times'] as List).cast<String>();
                final rowColor = isToday
                    ? c.gold.withValues(alpha: 0.22)
                    : (i.isEven
                        ? Colors.transparent
                        : c.soft.withValues(alpha: 0.35));
                return DataRow(
                  color: WidgetStatePropertyAll(rowColor),
                  cells: [
                    DataCell(
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: isToday
                            ? BoxDecoration(
                                color: c.main,
                                borderRadius: BorderRadius.circular(10),
                              )
                            : null,
                        child: Text(
                          '${r['day']}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: isToday
                                ? (c.isDark ? c.bg : Colors.white)
                                : c.text,
                          ),
                        ),
                      ),
                    ),
                    ...tList.map(
                      (t) => DataCell(
                        Text(
                          t,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                isToday ? FontWeight.w800 : FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: c.text,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
