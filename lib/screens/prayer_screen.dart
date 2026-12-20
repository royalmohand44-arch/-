import 'package:flutter/material.dart';
import '../app_state.dart';
import '../data/adhan_voices.dart';
import '../data/cities.dart';
import '../services/prayer_service.dart';
import '../theme/app_theme.dart';
import '../widgets/adhan_overlay.dart';
import '../widgets/floating_pill_nav.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  int _tab = 0; // 0 = adhan & voices, 1 = log, 2 = monthly & calc
  bool _gpsLoading = false;
  List<String>? _aladhanTimes;
  bool _apiLoading = false;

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
                            child: Text(
                              p.name,
                              style: TextStyle(
                                fontWeight: isNext
                                    ? FontWeight.w800
                                    : FontWeight.w700,
                                color: isNext ? c.main : c.text,
                                fontSize: 15,
                              ),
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

              // Horizontal pill tabs
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _pillTab(0, 'الأذان والأصوات', Icons.volume_up_rounded),
                    const SizedBox(width: 8),
                    _pillTab(1, 'سجل الصلوات', Icons.check_circle_outline),
                    const SizedBox(width: 8),
                    _pillTab(2, 'الحساب والشهري', Icons.calendar_month_rounded),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              if (_tab == 0) ...[
                // Quick controls & preview row
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: () async {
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
                        icon: Icon(settings.notifEnabled
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_off_rounded),
                        label: Text(settings.notifEnabled
                            ? 'التنبيهات مفعّلة'
                            : 'تفعيل التنبيهات'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => _openOverlay(
                          2,
                          'الظهر',
                          PrayerService.formatTime(times[2].time),
                        ),
                        icon: const Icon(Icons.wb_sunny_rounded, size: 16),
                        label: const Text('معاينة نهاري'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => _openOverlay(
                          4,
                          'المغرب',
                          PrayerService.formatTime(times[4].time),
                        ),
                        icon: const Icon(Icons.nightlight_round, size: 16),
                        label: const Text('معاينة ليلي'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () =>
                            services.notifications.showTestNotification('الظهر'),
                        icon: const Icon(Icons.alarm_on_rounded, size: 16),
                        label: const Text('اختبار إشعار'),
                      ),
                    ],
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
                          return CheckboxListTile(
                            value: done,
                            activeColor: c.main,
                            title: Text(
                              p.name,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(PrayerService.formatTime(p.time)),
                            onChanged: (_) => settings.togglePrayerLogged(idx),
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

  Widget _pillTab(int index, String label, IconData icon) {
    final c = context.appColors;
    final active = _tab == index;
    return ChoiceChip(
      selected: active,
      showCheckmark: false,
      avatar: Icon(icon, size: 16, color: active ? Colors.white : c.main),
      selectedColor: c.main,
      backgroundColor: c.card,
      side: BorderSide(color: active ? c.main : c.line),
      shape: const StadiumBorder(),
      label: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: active ? Colors.white : c.text,
          fontSize: 12.5,
        ),
      ),
      onSelected: (_) => setState(() => _tab = index),
    );
  }

  Widget _monthlyTimetableCard(BuildContext context, AppServices services) {
    final c = context.appColors;
    final now = DateTime.now();
    final rows = services.prayer.getMonthlyTimetable(now.year, now.month);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'إمساكية الشهر (${now.month} / ${now.year}) — محفوظة دون إنترنت',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: c.text,
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 16,
                headingRowHeight: 38,
                dataRowMinHeight: 34,
                dataRowMaxHeight: 38,
                columns: const [
                  DataColumn(label: Text('اليوم')),
                  DataColumn(label: Text('الفجر')),
                  DataColumn(label: Text('الشروق')),
                  DataColumn(label: Text('الظهر')),
                  DataColumn(label: Text('العصر')),
                  DataColumn(label: Text('المغرب')),
                  DataColumn(label: Text('العشاء')),
                ],
                rows: rows.map((r) {
                  final isToday = r['day'] == now.day;
                  final tList = (r['times'] as List).cast<String>();
                  return DataRow(
                    color: isToday
                        ? WidgetStatePropertyAll(c.soft)
                        : null,
                    cells: [
                      DataCell(Text('${r['day']}',
                          style: TextStyle(
                              fontWeight: isToday
                                  ? FontWeight.w800
                                  : FontWeight.w600))),
                      ...tList.map((t) => DataCell(Text(t))),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
