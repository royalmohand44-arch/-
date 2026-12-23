import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../data/cities.dart';
import '../data/prayer_calligraphy.dart';
import '../services/hijri_service.dart';
import '../services/prayer_service.dart';
import '../theme/app_theme.dart';
import '../widgets/daily_checkin_cards.dart';
import '../widgets/floating_pill_nav.dart';
import '../widgets/living_home_widgets.dart';
import '../widgets/photo_card.dart';
import 'adhkar_screen.dart';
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

              // Brand-new Editorial Panoramic Mosque Hero + Detached Soft-Black Prayer Strip
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Sculpted rounded panoramic photo portal (completely unobstructed!)
                  Container(
                    height: isTablet ? 290 : 250,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: Colors.white
                            .withValues(alpha: c.isDark ? 0.14 : 0.65),
                        width: 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: c.isDark ? 0.44 : 0.16),
                          blurRadius: 26,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(32),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            TaaaPhotos.cairoMosque,
                            fit: BoxFit.cover,
                            alignment: const Alignment(0.0, 0.22),
                            errorBuilder: (_, __, ___) =>
                                const TaaaPhotoFallback(
                              icon: Icons.mosque_rounded,
                              iconSize: 48,
                            ),
                          ),
                          // Whisper-light edge shading only at bottom corner for legibility
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                stops: const [0.0, 0.34, 0.62, 1.0],
                                colors: [
                                  Colors.black.withValues(alpha: 0.24),
                                  Colors.transparent,
                                  Colors.transparent,
                                  const Color(0xFF151619)
                                      .withValues(alpha: 0.88),
                                ],
                              ),
                            ),
                          ),
                          IgnorePointer(
                            child: LivingHeroAtmosphere(now: _now),
                          ),
                          // Top row: translucent liquid-glass location chip + live countdown droplet
                          Positioned(
                            top: 14,
                            left: 14,
                            right: 14,
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                        sigmaX: 14, sigmaY: 14),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 11, vertical: 5.5),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.14),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.28),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.location_on_rounded,
                                            color: Color(0xFFE8C57A),
                                            size: 13.5,
                                          ),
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
                                        sigmaX: 14, sigmaY: 14),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 5.5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF1A1B1E)
                                            .withValues(alpha: 0.56),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        border: Border.all(
                                          color: const Color(0xFFE8C57A)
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
                                                width: 6.5,
                                                height: 6.5,
                                                decoration: const BoxDecoration(
                                                  color: Color(0xFFE8C57A),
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
                                              color: Color(0xFFE8C57A),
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
                          // Floating editorial bottom-edge focal strip directly over base curve
                          Positioned(
                            left: 16,
                            right: 16,
                            bottom: 14,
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
                                          color: const Color(0xFFE8C57A)
                                              .withValues(alpha: 0.94),
                                          fontSize: 11,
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
                                            fontSize: 34,
                                            height: 0.98,
                                            color: Colors.white,
                                          ),
                                        )
                                      else
                                        Text(
                                          next.name,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      PrayerService.formatTime(next.time),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.3,
                                        fontFeatures: [
                                          FontFeature.tabularFigures()
                                        ],
                                      ),
                                    ),
                                    Container(
                                      margin: const EdgeInsets.only(top: 2),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE8C57A)
                                            .withValues(alpha: 0.22),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        'متبقي ${PrayerService.formatCountdown(remaining)}',
                                        style: const TextStyle(
                                          color: Color(0xFFE8C57A),
                                          fontSize: 9.8,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: [
                                            FontFeature.tabularFigures()
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // 2. Detached sculpted Soft-Black Celestial & 5-Prayer Capsule Ribbon
                  Container(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                    decoration: BoxDecoration(
                      color: c.isDark
                          ? const Color(0xFF23252A)
                          : const Color(0xFF24262B),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: c.isDark ? 0.34 : 0.10),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: LivingCelestialArc(
                            now: _now,
                            fajr: todayTimes
                                .firstWhere((e) => e.index == 0)
                                .time,
                            maghrib: todayTimes
                                .firstWhere((e) => e.index == 4)
                                .time,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: kActualPrayerIndices.map((idx) {
                            final p =
                                todayTimes.firstWhere((e) => e.index == idx);
                            final isNext = p.index == next.index;
                            return Expanded(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 280),
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 2.5),
                                padding: const EdgeInsets.symmetric(
                                    vertical: 8, horizontal: 2),
                                decoration: BoxDecoration(
                                  gradient: isNext
                                      ? const LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Color(0xFFF2D492),
                                            Color(0xFFD6AE5B),
                                          ],
                                        )
                                      : null,
                                  color: isNext
                                      ? null
                                      : Colors.white.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isNext
                                        ? Colors.white.withValues(alpha: 0.45)
                                        : Colors.white.withValues(alpha: 0.08),
                                    width: 0.8,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    if (isNext)
                                      Container(
                                        width: 5,
                                        height: 5,
                                        margin:
                                            const EdgeInsets.only(bottom: 3),
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF1A1B1E),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    Text(
                                      p.name,
                                      maxLines: 1,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: isNext
                                            ? const Color(0xFF1A1B1E)
                                            : Colors.white70,
                                      ),
                                    ),
                                    const SizedBox(height: 1.5),
                                    Text(
                                      _shortTime(p.time),
                                      maxLines: 1,
                                      style: TextStyle(
                                        fontSize: 10.3,
                                        fontWeight: FontWeight.w800,
                                        color: isNext
                                            ? const Color(0xFF1A1B1E)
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
              const SizedBox(height: 12),

              // Smart daily check-in cards: "هل صليت...؟" & "هل قرأت أذكار...؟"
              DailyCheckInSection(
                now: _now,
                todayTimes: todayTimes,
                settings: settings,
                onOpenAdhkar: (key) => openPrimaryAdhkarByKey(context, key),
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
                              const Color(0xFF1A1B1E).withValues(alpha: 0.78),
                              const Color(0xFF1A1B1E).withValues(alpha: 0.90),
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
                  const Color(0xFF1A1B1E).withValues(alpha: 0.62),
                  const Color(0xFF1A1B1E).withValues(alpha: 0.88),
                ]
              : [
                  const Color(0xFF212328).withValues(alpha: 0.44),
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
                    color: Color(0xFF212328),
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
            const Color(0xFF1A1B1E).withValues(alpha: 0.24),
            const Color(0xFF1A1B1E).withValues(alpha: 0.86),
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
