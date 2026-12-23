import 'package:flutter/material.dart';
import '../app_info.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/floating_pill_nav.dart';
import '../widgets/instagram_icon.dart';
import '../widgets/photo_card.dart';
import 'audio_screen.dart';
import 'hadith_screen.dart';
import 'hijri_screen.dart';
import 'khatma_screen.dart';
import 'names_screen.dart';
import 'qibla_screen.dart';
import 'saved_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';
import 'tasbih_screen.dart';
import 'voice_dhikr_screen.dart';

class _FeaturedMoreCard {
  final IconData icon;
  final String title;
  final String subtitle;
  final String assetPath;
  final Alignment alignment;
  final Widget destination;

  const _FeaturedMoreCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.assetPath,
    required this.alignment,
    required this.destination,
  });
}

const List<_FeaturedMoreCard> _kTopFour = [
  _FeaturedMoreCard(
    icon: Icons.headphones_rounded,
    title: 'التلاوات والإذاعات',
    subtitle: 'بث مباشر وتنزيل أوفلاين',
    assetPath: TaaaPhotos.audioRecitation,
    alignment: Alignment(0.0, -0.2),
    destination: AudioScreen(),
  ),
  _FeaturedMoreCard(
    icon: Icons.menu_book_outlined,
    title: 'مكتبة الحديث',
    subtitle: 'البخاري ومسلم',
    assetPath: TaaaPhotos.hadithLibrary,
    alignment: Alignment(0.0, 0.0),
    destination: HadithScreen(),
  ),
  _FeaturedMoreCard(
    icon: Icons.fingerprint_rounded,
    title: 'السبحة الإلكترونية',
    subtitle: 'خرز حي وعداد لكل ذكر',
    assetPath: TaaaPhotos.tasbihWooden,
    alignment: Alignment(0.0, 0.0),
    destination: TasbihScreen(),
  ),
  _FeaturedMoreCard(
    icon: Icons.track_changes_rounded,
    title: 'خطة الختمة',
    subtitle: 'تابع وردك اليومي',
    assetPath: TaaaPhotos.khatmaSunlight,
    alignment: Alignment(0.0, 0.1),
    destination: KhatmaScreen(),
  ),
];

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final audio = AppServices.of(context).audio;

    final photoRows = [
      (
        Icons.explore_rounded,
        'القبلة',
        'بوصلة دقيقة لاتجاه الكعبة المشرفة',
        const QiblaScreen(),
        TaaaPhotos.kaabaQibla,
        const Alignment(0.0, 0.35),
      ),
      (
        Icons.auto_awesome_rounded,
        'أسماء الله الحسنى',
        'الأسماء التسعة والتسعون مع معانيها',
        const NamesScreen(),
        TaaaPhotos.namesCalligraphy,
        const Alignment(0.0, -0.1),
      ),
      (
        Icons.calendar_month_rounded,
        'التقويم الهجري والأيام المباركة',
        'الأيام البيض، الاثنين والخميس، وتنبيهات الصيام',
        const HijriScreen(),
        TaaaPhotos.lanternEvents,
        const Alignment(0.0, 0.22),
      ),
    ];

    final utilityRows = [
      (
        Icons.graphic_eq_rounded,
        'منبّه الذكر الصوتي (بصوت حقيقي)',
        'تخصيص عدد مرات الصلاة على النبي والاستغفار والتهليل يومياً',
        const VoiceDhikrScreen(),
      ),
      (
        Icons.insights_rounded,
        'سجل الطاعة الأسبوعي',
        'سلسلة الأيام المتصلة وإحصاءاتك اليومية محلياً',
        const StatsScreen(),
      ),
      (
        Icons.bookmark_rounded,
        'المحفوظات',
        'الآيات والملاحظات المحفوظة للرجوع السريع',
        const SavedScreen(),
      ),
      (
        Icons.settings_rounded,
        'الإعدادات وحول التطبيق',
        'المظهر، القراءة، الصلاة، النسخ الاحتياطي وتفضيلاتك',
        const SettingsScreen(),
      ),
    ];

    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        final topPad = systemTopInset(context) + 12;
        final bottomPad =
            navBottomClearance(context, hasAudio: audio.currentTitle != null);

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, topPad, 16, 12),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'المزيد',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: c.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'أهم الأدوات والخدمات الإيمانية',
                      style: TextStyle(fontSize: 12.5, color: c.muted),
                    ),
                  ],
                ),
              ),
            ),

            // Top 4 most important features as prominent 2×2 Photo Cards
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 11,
                  crossAxisSpacing: 11,
                  childAspectRatio: 1.24,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, i) {
                    final item = _kTopFour[i];
                    return _MorePhotoGridCard(item: item);
                  },
                  childCount: _kTopFour.length,
                ),
              ),
            ),

            // Photo-backed wide cards for remaining visual sections
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              sliver: SliverList.separated(
                itemCount: photoRows.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final it = photoRows[i];
                  return _MoreWidePhotoCard(
                    icon: it.$1,
                    title: it.$2,
                    subtitle: it.$3,
                    assetPath: it.$5,
                    alignment: it.$6,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => it.$4),
                    ),
                  );
                },
              ),
            ),

            // Utility rows
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              sliver: SliverList.separated(
                itemCount: utilityRows.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final it = utilityRows[i];
                  return Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => it.$4),
                      ),
                      leading: CircleAvatar(
                        radius: 21,
                        backgroundColor: c.soft,
                        foregroundColor: c.main,
                        child: Icon(it.$1, size: 20),
                      ),
                      title: Text(
                        it.$2,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: c.text,
                        ),
                      ),
                      subtitle: Text(
                        it.$3,
                        style: TextStyle(fontSize: 12, color: c.muted),
                      ),
                      trailing: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 15,
                        color: c.muted,
                      ),
                    ),
                  );
                },
              ),
            ),

            // Developer credit card + Instagram icon + ready Share button
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPad),
              sliver: SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: c.isDark
                          ? const [Color(0xFF282A30), Color(0xFF1A1B1E)]
                          : const [Color(0xFF282A30), Color(0xFF212328)],
                    ),
                    border: Border.all(
                      color: const Color(0xFFEFC87B).withValues(alpha: 0.28),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: c.main.withValues(alpha: 0.16),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFEFC87B)
                                  .withValues(alpha: 0.18),
                              border: Border.all(
                                color: const Color(0xFFEFC87B)
                                    .withValues(alpha: 0.50),
                              ),
                            ),
                            child: const Icon(
                              Icons.code_rounded,
                              color: Color(0xFFEFC87B),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'تطوير ${AppInfo.developer}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '${AppInfo.appName} • الإصدار ${AppInfo.version}',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.78),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const InstagramProfileButton(
                            onDarkSurface: true,
                            compact: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF282A30),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                              ),
                              onPressed: () => shareTaaaApp(context),
                              icon: const Icon(Icons.share_rounded, size: 17),
                              label: const Text(
                                'مشاركة التطبيق',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.34),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                              ),
                              onPressed: () => openDeveloperInstagram(context),
                              icon: const InstagramGlyph(size: 17),
                              label: const Text(
                                'حساب المطور',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MorePhotoGridCard extends StatelessWidget {
  final _FeaturedMoreCard item;
  const _MorePhotoGridCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final radius = BorderRadius.circular(20);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => item.destination),
        ),
        child: TaaaPhotoBackdrop(
          assetPath: item.assetPath,
          fallbackIcon: item.icon,
          alignment: item.alignment,
          borderRadius: 20,
          padding: const EdgeInsets.all(13),
          border: Border.all(
            color: c.isDark
                ? Colors.white.withValues(alpha: 0.14)
                : c.main.withValues(alpha: 0.14),
            width: 0.9,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: c.isDark ? 0.30 : 0.12),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
          scrimColors: [
            const Color(0xFF1A1B1E).withValues(alpha: 0.24),
            const Color(0xFF1A1B1E).withValues(alpha: 0.88),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.38),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: const Color(0xFFEFC87B).withValues(alpha: 0.50),
                    width: 0.8,
                  ),
                ),
                child: Icon(
                  item.icon,
                  size: 18,
                  color: const Color(0xFFEFC87B),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      shadows: [
                        Shadow(
                          color: Colors.black54,
                          blurRadius: 6,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    item.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.84),
                      fontSize: 10.8,
                    ),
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

class _MoreWidePhotoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String assetPath;
  final Alignment alignment;
  final VoidCallback onTap;

  const _MoreWidePhotoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.assetPath,
    required this.alignment,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final radius = BorderRadius.circular(20);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: TaaaPhotoBackdrop(
          assetPath: assetPath,
          fallbackIcon: icon,
          alignment: alignment,
          borderRadius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
          border: Border.all(
            color: c.isDark
                ? Colors.white.withValues(alpha: 0.14)
                : c.main.withValues(alpha: 0.12),
            width: 0.9,
          ),
          scrimColors: [
            const Color(0xFF212328).withValues(alpha: 0.42),
            const Color(0xFF1A1B1E).withValues(alpha: 0.88),
          ],
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.36),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFEFC87B).withValues(alpha: 0.45),
                  ),
                ),
                child: Icon(icon, size: 20, color: const Color(0xFFEFC87B)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.80),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 14,
                color: Colors.white.withValues(alpha: 0.82),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
