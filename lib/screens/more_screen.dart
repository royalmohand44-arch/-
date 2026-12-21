import 'package:flutter/material.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/floating_pill_nav.dart';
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

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final audio = AppServices.of(context).audio;
    final items = [
      (
        Icons.explore_rounded,
        'القبلة',
        'بوصلة دقيقة لاتجاه الكعبة المشرفة',
        const QiblaScreen(),
        TaaaPhotos.kaabaQibla,
        const Alignment(0.0, 0.35),
      ),
      (
        Icons.headphones_rounded,
        'التلاوات والإذاعات',
        'بث مباشر وتنزيل السور للاستماع بدون إنترنت ومؤقت نوم',
        const AudioScreen(),
        TaaaPhotos.audioRecitation,
        const Alignment(0.0, -0.2),
      ),
      (
        Icons.menu_book_outlined,
        'مكتبة الحديث الشريف',
        'صحيح البخاري وصحيح مسلم (تعمل بالإنترنت)',
        const HadithScreen(),
        TaaaPhotos.hadithLibrary,
        const Alignment(0.0, 0.0),
      ),
      (
        Icons.calendar_month_rounded,
        'التقويم الهجري والأيام المباركة',
        'الأيام البيض، الاثنين والخميس، وتنبيهات الصيام',
        const HijriScreen(),
        TaaaPhotos.lanternEvents,
        const Alignment(0.0, 0.22),
      ),
      (
        Icons.fingerprint_rounded,
        'السبحة الإلكترونية',
        'عداد أذكار مع اهتزاز خفيف وأهداف يومية',
        const TasbihScreen(),
        TaaaPhotos.tasbihWooden,
        const Alignment(0.0, 0.0),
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
        Icons.insights_rounded,
        'سجل الطاعة الأسبوعي',
        'سلسلة الأيام المتصلة وإحصاءاتك اليومية محلياً',
        const StatsScreen(),
        null,
        Alignment.center,
      ),
      (
        Icons.track_changes_rounded,
        'خطة الختمة',
        'متابعة وردك اليومي حتى إتمام المصحف',
        const KhatmaScreen(),
        TaaaPhotos.khatmaSunlight,
        const Alignment(0.0, 0.1),
      ),
      (
        Icons.bookmark_rounded,
        'المحفوظات',
        'الآيات والعلامات المحفوظة للرجوع السريع',
        const SavedScreen(),
        null,
        Alignment.center,
      ),
      (
        Icons.settings_rounded,
        'الإعدادات وحول التطبيق',
        'المظهر، القراءة، الصلاة، وتفضيلاتك',
        const SettingsScreen(),
        null,
        Alignment.center,
      ),
    ];

    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        final topPad = systemTopInset(context) + 12;
        final bottomPad =
            navBottomClearance(context, hasAudio: audio.currentTitle != null);

        return ListView(
          padding: EdgeInsets.fromLTRB(16, topPad, 16, bottomPad),
          children: [
            Text(
              'المزيد',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: c.text,
              ),
            ),
            const SizedBox(height: 12),
            ...List.generate(items.length, (i) {
              final it = items[i];
              return TweenAnimationBuilder<double>(
                key: ValueKey('more_$i'),
                tween: Tween(begin: 0.0, end: 1.0),
                duration: Duration(milliseconds: 220 + i * 35),
                curve: Curves.easeOutCubic,
                builder: (context, v, child) => Opacity(
                  opacity: v,
                  child: Transform.translate(
                    offset: Offset(0, (1 - v) * 14),
                    child: child,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => it.$4),
                      ),
                      leading: it.$5 != null
                          ? TaaaPhotoThumb(
                              assetPath: it.$5!,
                              fallbackIcon: it.$1,
                              width: 44,
                              height: 44,
                              borderRadius: 13,
                              alignment: it.$6,
                            )
                          : CircleAvatar(
                              radius: 22,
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
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
