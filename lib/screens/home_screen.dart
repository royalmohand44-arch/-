import 'dart:async';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../data/cities.dart';
import '../services/hijri_service.dart';
import '../services/prayer_service.dart';
import '../theme/app_theme.dart';
import '../widgets/floating_pill_nav.dart';
import '../widgets/living_home_widgets.dart';
import '../widgets/photo_card.dart';
import 'audio_screen.dart';
import 'hijri_screen.dart';
import 'khatma_screen.dart';
import 'names_screen.dart';
import 'qibla_screen.dart';
import 'reader_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';
import 'tasbih_screen.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<int> onSwitchTab;

  const HomeScreen({super.key, required this.onSwitchTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _arabicDate(DateTime d) {
    const weekdays = [
      'الاثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد',
    ];
    const months = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    return '${weekdays[d.weekday - 1]} ${d.day} ${months[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final c = context.appColors;
    final settings = services.settings;

    return ListenableBuilder(
      listenable: Listenable.merge([settings, services.audio]),
      builder: (context, _) {
        final next = services.prayer.nextPrayer(_now);
        final remaining = next.time.difference(_now);
        final todayTimes = services.prayer.calculateForDate(_now);
        final dailyVerse = services.repo.dailyVerse();
        final logged = settings.todayLoggedCount();
        final width = MediaQuery.sizeOf(context).width;
        final isTablet = width >= 720;
        final hasAudio = services.audio.currentTitle != null;
        final topPad = systemTopInset(context) + 12;
        final bottomPad = navBottomClearance(context, hasAudio: hasAudio);

        return ListView(
          padding: EdgeInsets.fromLTRB(16, topPad, 16, bottomPad),
          children: [
              // Clean circular header (no hamburger menu)
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/images/app_icon.png',
                      width: 38,
                      height: 38,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'طاعة',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: c.text,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const HijriScreen(),
                            ),
                          ),
                          child: Text(
                            '${HijriService.fromGregorian(_now).format()} • ${_arabicDate(_now)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11.5, color: c.muted),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.outlined(
                    style: IconButton.styleFrom(
                      side: BorderSide(color: c.line),
                      backgroundColor: c.card,
                    ),
                    onPressed: () => settings.setDark(!settings.dark),
                    icon: Icon(
                      settings.dark
                          ? Icons.light_mode_rounded
                          : Icons.dark_mode_rounded,
                      color: c.main,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.outlined(
                    style: IconButton.styleFrom(
                      side: BorderSide(color: c.line),
                      backgroundColor: c.card,
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                    ),
                    icon: Icon(Icons.settings_rounded, color: c.text, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Next prayer hero card (Cairo mosque courtyard at sunset) with living sky atmosphere
              Stack(
                children: [
                  TaaaPhotoBackdrop(
                    assetPath: TaaaPhotos.cairoMosque,
                    fallbackIcon: Icons.mosque_rounded,
                    alignment: const Alignment(0.0, 0.18),
                    borderRadius: 26,
                    padding: const EdgeInsets.all(20),
                    scrimColors: c.isDark
                        ? [
                            const Color(0xFF0A392E).withValues(alpha: 0.78),
                            const Color(0xFF071B16).withValues(alpha: 0.90),
                          ]
                        : [
                            const Color(0xFF04735B).withValues(alpha: 0.68),
                            const Color(0xFF053D34).withValues(alpha: 0.86),
                          ],
                    boxShadow: [
                      BoxShadow(
                        color: c.main.withValues(alpha: 0.22),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.location_on_rounded,
                                    color: Colors.white, size: 14),
                                const SizedBox(width: 4),
                                Text(
                                  settings.cityName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Text(
                            PrayerService.formatTime(next.time),
                            style: const TextStyle(
                              color: Color(0xFFEFC87B),
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          TweenAnimationBuilder<double>(
                            key: ValueKey('pulse_${_now.second % 2}'),
                            tween: Tween(
                              begin: _now.second % 2 == 0 ? 0.55 : 1.0,
                              end: _now.second % 2 == 0 ? 1.0 : 0.55,
                            ),
                            duration: const Duration(milliseconds: 900),
                            builder: (context, v, _) => Opacity(
                              opacity: v,
                              child: Container(
                                width: 9,
                                height: 9,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFEFC87B),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'الصلاة القادمة: ${next.name}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          'متبقٍ ${PrayerService.formatCountdown(remaining)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      LivingCelestialArc(
                        now: _now,
                        fajr: todayTimes.firstWhere((e) => e.index == 0).time,
                        maghrib: todayTimes.firstWhere((e) => e.index == 4).time,
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: kActualPrayerIndices.map((idx) {
                            final p = todayTimes.firstWhere((e) => e.index == idx);
                            final isNext = p.index == next.index;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeOutCubic,
                              margin: const EdgeInsetsDirectional.only(end: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: isNext
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: isNext
                                    ? [
                                        BoxShadow(
                                          color: Colors.black
                                              .withValues(alpha: 0.16),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    p.name,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: isNext
                                          ? const Color(0xFF04735B)
                                          : Colors.white70,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    PrayerService.formatTime(p.time),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: isNext
                                          ? const Color(0xFF04735B)
                                          : Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                    ),
                  ),
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: LivingHeroAtmosphere(now: _now),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Living breathing Dhikr ticker
              LivingDhikrTicker(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TasbihScreen()),
                ),
              ),
              const SizedBox(height: 12),

              // Continue Reading + Daily Progress (responsive row on tablet)
              if (isTablet)
                Row(
                  children: [
                    Expanded(child: _continueCard(context, settings.lastPage)),
                    const SizedBox(width: 12),
                    Expanded(child: _progressCard(context, logged)),
                  ],
                )
              else ...[
                _continueCard(context, settings.lastPage),
                const SizedBox(height: 12),
                _progressCard(context, logged),
              ],
              const SizedBox(height: 12),
              _streakBanner(context, settings, logged),
              const SizedBox(height: 14),

              // Quick access grid
              GridView.count(
                crossAxisCount: isTablet ? 4 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 2.35,
                children: [
                  _quickTile(
                    context,
                    Icons.explore_rounded,
                    'القبلة',
                    () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const QiblaScreen())),
                    photoAsset: TaaaPhotos.kaabaQibla,
                    photoAlignment: const Alignment(0.0, 0.35),
                  ),
                  _quickTile(context, Icons.headphones_rounded, 'التلاوات',
                      () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AudioScreen()))),
                  _quickTile(
                    context,
                    Icons.fingerprint_rounded,
                    'السبحة',
                    () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const TasbihScreen())),
                    photoAsset: TaaaPhotos.adhkarTasbih,
                    photoAlignment: const Alignment(0.0, 0.12),
                  ),
                  _quickTile(context, Icons.auto_awesome_rounded, 'أسماء الله',
                      () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NamesScreen()))),
                  _quickTile(context, Icons.track_changes_rounded, 'الختمة',
                      () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const KhatmaScreen()))),
                  _quickTile(
                    context,
                    Icons.menu_book_rounded,
                    'المصحف',
                    () => widget.onSwitchTab(2),
                    photoAsset: TaaaPhotos.quranCard,
                    photoAlignment: Alignment.center,
                  ),
                ],
              ),
              if (settings.showDailyAyahCard) ...[
                const SizedBox(height: 14),

                // Daily ayah card with gentle living golden sheen sweep (tap to open in Mushaf!)
                LivingSheenCard(
                  borderRadius: 22,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ReaderScreen(
                          initialPage: dailyVerse.page,
                          initialHighlightKey:
                              '${dailyVerse.surahId}:${dailyVerse.num}',
                        ),
                      ),
                    ),
                    child: TaaaPhotoBackdrop(
                      assetPath: TaaaPhotos.dailyReminder,
                      fallbackIcon: Icons.auto_awesome_rounded,
                      alignment: Alignment.center,
                      borderRadius: 22,
                      padding: const EdgeInsets.all(18),
                      border: Border.all(color: c.line),
                      scrimColors: c.isDark
                          ? [
                              const Color(0xFF0E1B18).withValues(alpha: 0.78),
                              const Color(0xFF0B1412).withValues(alpha: 0.90),
                            ]
                          : [
                              Colors.white.withValues(alpha: 0.80),
                              const Color(0xFFF6F2E9).withValues(alpha: 0.90),
                            ],
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.auto_awesome_rounded,
                                  color: c.gold, size: 18),
                              const SizedBox(width: 6),
                              Text(
                                'آية اليوم',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: c.main,
                                  fontSize: 14,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                'سورة ${dailyVerse.surahName} • آية ${dailyVerse.num}',
                                style: TextStyle(fontSize: 12, color: c.muted),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            dailyVerse.text,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'UthmanicHafs',
                              fontSize: 22,
                              height: 1.9,
                              color: c.text,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Center(
                            child: Text(
                              'اضغط لفتح الآية في المصحف',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: c.main.withValues(alpha: 0.85),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
      },
    );
  }

  Widget _streakBanner(
    BuildContext context,
    dynamic settings,
    int logged,
  ) {
    final c = context.appColors;
    final streak = settings.currentStreakDays() as int;
    final pagesToday = settings.todayActivity('p') as int;
    final tasbihToday = settings.todayActivity('t') as int;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const StatsScreen()),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.gold.withValues(alpha: 0.16),
                ),
                child: Icon(
                  Icons.local_fire_department_rounded,
                  color: c.gold,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      streak > 0
                          ? 'سلسلتك المستمرة: $streak ${streak == 1 ? 'يوم' : 'أيام'}'
                          : 'سجل الطاعة الأسبوعي',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: c.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'اليوم: $logged/5 صلوات • $pagesToday ص • $tasbihToday تسبيحة',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: c.muted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_back_ios_new_rounded, size: 14, color: c.muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _continueCard(BuildContext context, int page) {
    final c = context.appColors;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ReaderScreen(initialPage: page)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const TaaaPhotoThumb(
                assetPath: TaaaPhotos.quranCard,
                fallbackIcon: Icons.menu_book_rounded,
                width: 60,
                height: 52,
                borderRadius: 14,
                alignment: Alignment.center,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'متابعة القراءة',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, color: c.text),
                    ),
                    Text(
                      'صفحة $page من 604',
                      style: TextStyle(fontSize: 12, color: c.muted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: c.muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _progressCard(BuildContext context, int logged) {
    final c = context.appColors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            LivingPrayerRing(logged: logged),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'صلوات اليوم',
                    style: TextStyle(fontWeight: FontWeight.w800, color: c.text),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    logged >= 5
                        ? 'ما شاء الله! أتممت صلوات اليوم'
                        : 'متبقٍ ${5 - logged} صلوات مسجلة',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: logged >= 5 ? c.gold : c.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickTile(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap, {
    String? photoAsset,
    Alignment photoAlignment = Alignment.center,
  }) {
    final c = context.appColors;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              if (photoAsset != null)
                TaaaPhotoThumb(
                  assetPath: photoAsset,
                  fallbackIcon: icon,
                  width: 38,
                  height: 38,
                  borderRadius: 12,
                  alignment: photoAlignment,
                )
              else
                CircleAvatar(
                  radius: 19,
                  backgroundColor: c.soft,
                  foregroundColor: c.main,
                  child: Icon(icon, size: 18),
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: c.text,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
