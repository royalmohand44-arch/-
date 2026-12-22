import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../data/cities.dart';
import '../data/prayer_calligraphy.dart';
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

              // Unobstructed full-bleed Mosque hero banner (photo shines clearly!)
              // with a sleek prayer deck resting cleanly underneath.
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: const Color(0xFFEFC87B).withValues(alpha: 0.36),
                    width: 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black
                          .withValues(alpha: c.isDark ? 0.42 : 0.14),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Clean open photographic showcase — zero blocking box!
                      SizedBox(
                        height: isTablet ? 250 : 210,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              TaaaPhotos.cairoMosque,
                              fit: BoxFit.cover,
                              alignment: const Alignment(0.0, 0.25),
                              errorBuilder: (_, __, ___) =>
                                  const TaaaPhotoFallback(
                                icon: Icons.mosque_rounded,
                                iconSize: 48,
                              ),
                            ),
                            // Whisper-light top & bottom edge gradient only (keeps 80%+ photo clear)
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  stops: const [0.0, 0.28, 0.68, 1.0],
                                  colors: [
                                    Colors.black.withValues(alpha: 0.22),
                                    Colors.transparent,
                                    Colors.transparent,
                                    const Color(0xFF061121)
                                        .withValues(alpha: 0.78),
                                  ],
                                ),
                              ),
                            ),
                            IgnorePointer(
                              child: LivingHeroAtmosphere(now: _now),
                            ),
                            // Slim floating pills at the top edge
                            Positioned(
                              top: 12,
                              left: 12,
                              right: 12,
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: BackdropFilter(
                                      filter: ImageFilter.blur(
                                          sigmaX: 8, sigmaY: 8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4.5),
                                        decoration: BoxDecoration(
                                          color: Colors.black
                                              .withValues(alpha: 0.34),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.22),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                                Icons.location_on_rounded,
                                                color: Color(0xFFEFC87B),
                                                size: 13),
                                            const SizedBox(width: 4),
                                            Text(
                                              settings.cityName,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: BackdropFilter(
                                      filter: ImageFilter.blur(
                                          sigmaX: 8, sigmaY: 8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 11, vertical: 4.5),
                                        decoration: BoxDecoration(
                                          color: Colors.black
                                              .withValues(alpha: 0.38),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: const Color(0xFFEFC87B)
                                                .withValues(alpha: 0.55),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            TweenAnimationBuilder<double>(
                                              key: ValueKey(
                                                  'pulse_${_now.second % 2}'),
                                              tween: Tween(
                                                begin: _now.second % 2 == 0
                                                    ? 0.45
                                                    : 1.0,
                                                end: _now.second % 2 == 0
                                                    ? 1.0
                                                    : 0.45,
                                              ),
                                              duration: const Duration(
                                                  milliseconds: 850),
                                              builder: (_, v, __) => Opacity(
                                                opacity: v,
                                                child: Container(
                                                  width: 7,
                                                  height: 7,
                                                  decoration:
                                                      const BoxDecoration(
                                                    color: Color(0xFFEFC87B),
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              PrayerService.formatCountdown(
                                                  remaining),
                                              style: const TextStyle(
                                                color: Color(0xFFEFC87B),
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                fontFeatures: [
                                                  FontFeature.tabularFigures()
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Minimal bottom-edge next prayer readout directly over photo base
                            Positioned(
                              left: 14,
                              right: 14,
                              bottom: 10,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'الصلاة القادمة',
                                          style: TextStyle(
                                            color: const Color(0xFFEFC87B)
                                                .withValues(alpha: 0.92),
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        if (PrayerCalligraphy.glyphForIndex(
                                                next.index) !=
                                            null)
                                          Text(
                                            PrayerCalligraphy.glyphForIndex(
                                                next.index)!,
                                            style: const TextStyle(
                                              fontFamily:
                                                  PrayerCalligraphy.fontFamily,
                                              fontSize: 30,
                                              height: 1.0,
                                              color: Colors.white,
                                            ),
                                          )
                                        else
                                          Text(
                                            next.name,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 20,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    PrayerService.formatTime(next.time),
                                    style: const TextStyle(
                                      color: Color(0xFFEFC87B),
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Clean Royal Navy prayer deck anchored below the photo (never covers it!)
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                            colors: [
                              Color(0xFF0F2B50),
                              Color(0xFF081629),
                            ],
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            LivingCelestialArc(
                              now: _now,
                              fajr: todayTimes
                                  .firstWhere((e) => e.index == 0)
                                  .time,
                              maghrib: todayTimes
                                  .firstWhere((e) => e.index == 4)
                                  .time,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: kActualPrayerIndices.map((idx) {
                                final p = todayTimes
                                    .firstWhere((e) => e.index == idx);
                                final isNext = p.index == next.index;
                                return Expanded(
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 260),
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 2.5),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 6, horizontal: 2),
                                    decoration: BoxDecoration(
                                      color: isNext
                                          ? const Color(0xFFEFC87B)
                                          : Colors.white
                                              .withValues(alpha: 0.09),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          p.name,
                                          maxLines: 1,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: isNext
                                                ? const Color(0xFF091A31)
                                                : Colors.white70,
                                          ),
                                        ),
                                        const SizedBox(height: 1),
                                        Text(
                                          _shortTime(p.time),
                                          maxLines: 1,
                                          style: TextStyle(
                                            fontSize: 10.2,
                                            fontWeight: FontWeight.w800,
                                            color: isNext
                                                ? const Color(0xFF091A31)
                                                : Colors.white,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures()
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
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

              // Quick access grid — EVERY card uses its matched real photo backdrop!
              GridView.count(
                crossAxisCount: isTablet ? 3 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.72,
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
                  _quickTile(
                    context,
                    Icons.headphones_rounded,
                    'التلاوات',
                    () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AudioScreen())),
                    photoAsset: TaaaPhotos.audioRecitation,
                    photoAlignment: const Alignment(0.0, -0.2),
                  ),
                  _quickTile(
                    context,
                    Icons.fingerprint_rounded,
                    'السبحة',
                    () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const TasbihScreen())),
                    photoAsset: TaaaPhotos.tasbihWooden,
                    photoAlignment: const Alignment(0.0, 0.0),
                  ),
                  _quickTile(
                    context,
                    Icons.auto_awesome_rounded,
                    'أسماء الله',
                    () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const NamesScreen())),
                    photoAsset: TaaaPhotos.namesCalligraphy,
                    photoAlignment: const Alignment(0.0, -0.1),
                  ),
                  _quickTile(
                    context,
                    Icons.track_changes_rounded,
                    'الختمة',
                    () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const KhatmaScreen())),
                    photoAsset: TaaaPhotos.khatmaSunlight,
                    photoAlignment: const Alignment(0.0, 0.1),
                  ),
                  _quickTile(
                    context,
                    Icons.menu_book_rounded,
                    'المصحف',
                    () => widget.onSwitchTab(1),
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
                              const Color(0xFF0B1628).withValues(alpha: 0.78),
                              const Color(0xFF071120).withValues(alpha: 0.90),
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
    final radius = BorderRadius.circular(22);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ReaderScreen(initialPage: page)),
        ),
        child: TaaaPhotoBackdrop(
          assetPath: TaaaPhotos.quranCard,
          fallbackIcon: Icons.menu_book_rounded,
          alignment: Alignment.center,
          borderRadius: 22,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          border: Border.all(
            color: const Color(0xFFEFC87B).withValues(alpha: 0.30),
            width: 0.9,
          ),
          scrimColors: c.isDark
              ? [
                  const Color(0xFF08182E).withValues(alpha: 0.62),
                  const Color(0xFF061020).withValues(alpha: 0.88),
                ]
              : [
                  const Color(0xFF0D2545).withValues(alpha: 0.44),
                  const Color(0xFF032A22).withValues(alpha: 0.82),
                ],
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFEFC87B).withValues(alpha: 0.22),
                  border: Border.all(
                    color: const Color(0xFFEFC87B).withValues(alpha: 0.60),
                  ),
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  color: Color(0xFFEFC87B),
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'متابعة القراءة',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'صفحة $page من 604',
                      style: TextStyle(
                        fontSize: 12.2,
                        color: Colors.white.withValues(alpha: 0.84),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFC87B),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'اقرأ',
                  style: TextStyle(
                    color: Color(0xFF091B33),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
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

  String _shortTime(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Widget _quickTile(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap, {
    required String photoAsset,
    Alignment photoAlignment = Alignment.center,
  }) {
    final c = context.appColors;
    final radius = BorderRadius.circular(18);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: TaaaPhotoBackdrop(
          assetPath: photoAsset,
          fallbackIcon: icon,
          alignment: photoAlignment,
          borderRadius: 18,
          padding: const EdgeInsets.all(12),
          border: Border.all(
            color: c.isDark
                ? Colors.white.withValues(alpha: 0.14)
                : c.main.withValues(alpha: 0.14),
            width: 0.9,
          ),
          scrimColors: [
            const Color(0xFF08162A).withValues(alpha: 0.24),
            const Color(0xFF060F1F).withValues(alpha: 0.86),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, size: 19, color: const Color(0xFFEFC87B)),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        shadows: [
                          Shadow(
                            color: Colors.black54,
                            blurRadius: 6,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 12,
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
