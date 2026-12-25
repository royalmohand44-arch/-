import 'package:flutter/material.dart';
import '../app_state.dart';
import '../services/hijri_service.dart';
import '../theme/app_theme.dart';
import '../widgets/luxury_toggles.dart';
import '../widgets/photo_card.dart';
import '../widgets/ambient_soft_backdrop.dart';

class HijriScreen extends StatelessWidget {
  const HijriScreen({super.key});

  String _gregShort(DateTime d) {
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
    return '${d.day} ${months[d.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final settings = services.settings;
    final c = context.appColors;
    final now = DateTime.now();
    final todayHijri = HijriService.fromGregorian(now);
    final blessed = HijriService.upcomingBlessedDays();
    final days = HijriService.monthDays(now.year, now.month);

    return AmbientSoftBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('التقويم الهجري والأيام المباركة')),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          return ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              28 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: [
              // Today hero card (traditional lantern & minaret)
              TaaaPhotoBackdrop(
                assetPath: TaaaPhotos.lanternEvents,
                fallbackIcon: Icons.calendar_month_rounded,
                alignment: const Alignment(0.0, 0.22),
                borderRadius: 24,
                padding: const EdgeInsets.all(20),
                scrimColors: c.isDark
                    ? [
                        const Color(0xFF00416A).withValues(alpha: 0.74),
                        const Color(0xFF0F2027).withValues(alpha: 0.90),
                      ]
                    : [
                        const Color(0xFF00416A).withValues(alpha: 0.64),
                        const Color(0xFF00416A).withValues(alpha: 0.86),
                      ],
                boxShadow: [
                  BoxShadow(
                    color: c.main.withValues(alpha: 0.22),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'التاريخ الهجري اليوم',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      todayHijri.format(),
                      style: const TextStyle(
                        color: Color(0xFF6DD5ED),
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'الموافق ${_gregShort(now)} ${now.year} م',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 13.5,
                      ),
                    ),
                    if (todayHijri.occasion != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6DD5ED).withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          todayHijri.occasion!,
                          style: const TextStyle(
                            color: Color(0xFF6DD5ED),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Fasting reminders
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تنبيهات الصيام المبارك',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: c.text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      LuxuryToggleTile(
                        title: 'تذكير الأيام البيض',
                        subtitle: 'تنبيه مساء يوم 12 و13 و14 من الشهر الهجري',
                        icon: Icons.brightness_3_rounded,
                        value: settings.whiteDaysReminder,
                        onChanged: (v) async {
                          if (v) {
                            await services.notifications.requestPermissions();
                          }
                          await settings.setWhiteDaysReminder(v);
                          await services.notifications.scheduleDailyPrayers(
                            settings: settings,
                            prayerService: services.prayer,
                          );
                        },
                      ),
                      const SizedBox(height: 4),
                      LuxuryToggleTile(
                        title: 'تذكير الاثنين والخميس',
                        subtitle: 'تنبيه مساء الأحد والأربعاء (الساعة 8:30 م)',
                        icon: Icons.wb_twilight_rounded,
                        value: settings.monThuReminder,
                        onChanged: (v) async {
                          if (v) {
                            await services.notifications.requestPermissions();
                          }
                          await settings.setMonThuReminder(v);
                          await services.notifications.scheduleDailyPrayers(
                            settings: settings,
                            prayerService: services.prayer,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Current month calendar grid
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.calendar_view_month_rounded,
                              size: 19, color: c.main),
                          const SizedBox(width: 8),
                          Text(
                            'تقويم الشهر الحالي (${now.month} / ${now.year})',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                              color: c.text,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Color legend
                      Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        children: [
                          _legendDot(c.main, 'اليوم', c),
                          _legendDot(c.gold, 'الأيام البيض', c),
                          _legendDot(c.main.withValues(alpha: 0.35),
                              'الاثنين والخميس', c),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Weekday headers (Saturday-first Arabic calendar)
                      Row(
                        children: [
                          'سبت',
                          'أحد',
                          'اثن',
                          'ثلا',
                          'أرب',
                          'خمي',
                          'جمع',
                        ]
                            .map((d) => Expanded(
                                  child: Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 4),
                                    child: Text(
                                      d,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: c.muted,
                                      ),
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                      const SizedBox(height: 4),
                      Builder(builder: (_) {
                        // Align day 1 to Saturday=0 .. Friday=6
                        final firstWd = days.isEmpty
                            ? 0
                            : (days.first.date.weekday == DateTime.saturday
                                ? 0
                                : days.first.date.weekday == DateTime.sunday
                                    ? 1
                                    : days.first.date.weekday + 1);
                        final totalCells = firstWd + days.length;
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            mainAxisSpacing: 6,
                            crossAxisSpacing: 6,
                            childAspectRatio: 0.88,
                          ),
                          itemCount: totalCells,
                          itemBuilder: (_, cellIdx) {
                            if (cellIdx < firstWd) {
                              return const SizedBox.shrink();
                            }
                            final item = days[cellIdx - firstWd];
                            final isToday = item.date.day == now.day;
                            final isWhite = item.hijri.isWhiteDay;
                            final isMonThu =
                                item.date.weekday == DateTime.monday ||
                                    item.date.weekday == DateTime.thursday;
                            return Container(
                              decoration: BoxDecoration(
                                color: isToday
                                    ? c.main
                                    : isWhite
                                        ? c.gold.withValues(alpha: 0.18)
                                        : isMonThu
                                            ? c.soft
                                            : c.bg.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isToday
                                      ? c.gold
                                      : isWhite
                                          ? c.gold.withValues(alpha: 0.65)
                                          : isMonThu
                                              ? c.main.withValues(alpha: 0.25)
                                              : c.line,
                                  width: isToday ? 1.5 : 0.8,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '${item.date.day}',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures()
                                      ],
                                      color: isToday
                                          ? (c.isDark ? c.bg : Colors.white)
                                          : c.text,
                                    ),
                                  ),
                                  Text(
                                    '${item.hijri.day}هـ',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: isToday
                                          ? const Color(0xFF6DD5ED)
                                          : isWhite
                                              ? c.gold
                                              : c.muted,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      }),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Upcoming blessed days list
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الأيام والمناسبات القادمة',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                          color: c.text,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...blessed.take(12).map(
                            (b) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: c.soft.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: c.line),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      b.hijri.isWhiteDay
                                          ? Icons.brightness_3_rounded
                                          : Icons.event_available_rounded,
                                      size: 18,
                                      color: b.hijri.isWhiteDay ? c.gold : c.main,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            b.label,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13.5,
                                              color: c.text,
                                            ),
                                          ),
                                          Text(
                                            '${b.hijri.format()} • ${_gregShort(b.date)}',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: c.muted,
                                            ),
                                          ),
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
              ),
            ],
          );
        },
      ),
    ),
    );
  }

  Widget _legendDot(Color color, String label, AppColors c) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: c.muted,
          ),
        ),
      ],
    );
  }
}
