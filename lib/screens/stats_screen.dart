import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/ambient_soft_backdrop.dart';

/// 100% local, privacy-preserving spiritual streak & weekly analytics screen.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  static const _arabicWeekdays = [
    'إث',
    'ثل',
    'أر',
    'خم',
    'جم',
    'سب',
    'أح',
  ];

  @override
  Widget build(BuildContext context) {
    final settings = AppServices.of(context).settings;
    final c = context.appColors;

    return AmbientSoftBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('سجل الطاعة الأسبوعي')),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) {
            final streak = settings.currentStreakDays();
            final days = settings.last7DaysStats();
            final todayPrayers = settings.todayLoggedCount();
            final todayPages = settings.todayActivity('p');
            final todayTasbih = settings.todayActivity('t');
            final todayAdhkar = settings.todayActivity('a');

            final weekPrayers =
                days.fold<int>(0, (s, d) => s + (d['prayers'] as int));
            final weekPages =
                days.fold<int>(0, (s, d) => s + (d['pages'] as int));
            final weekTasbih =
                days.fold<int>(0, (s, d) => s + (d['tasbih'] as int));
            final weekAdhkar =
                days.fold<int>(0, (s, d) => s + (d['adhkar'] as int));

            return ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
              children: [
                // Hero Streak Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        c.main,
                        c.isDark
                            ? const Color(0xFF1B3A73)
                            : const Color(0xFF1B3A73),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: c.main.withValues(alpha: 0.25),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.14),
                          border: Border.all(
                            color: c.gold.withValues(alpha: 0.8),
                            width: 1.8,
                          ),
                        ),
                        child: Icon(
                          Icons.local_fire_department_rounded,
                          size: 34,
                          color: c.gold,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              streak > 0
                                  ? 'سلسلة مستمرة: $streak ${streak == 1 ? 'يوم' : 'أيام'}'
                                  : 'ابدأ سلسلتك اليوم',
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              streak > 0
                                  ? 'ثبتك الله وأدام عليك الطاعة. أحب الأعمال أدومها وإن قل.'
                                  : 'سجّل صلاة أو صفحة من المصحف أو تسبيحاً لتبدأ سلسلتك المباركة.',
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.5,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),
                Text(
                  'إنجاز اليوم',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: c.text,
                  ),
                ),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.55,
                  children: [
                    _statTile(
                      c,
                      icon: Icons.mosque_rounded,
                      label: 'الصلوات المسجلة',
                      value: '$todayPrayers / 5',
                      color: c.main,
                    ),
                    _statTile(
                      c,
                      icon: Icons.menu_book_rounded,
                      label: 'صفحات المصحف',
                      value: '$todayPages',
                      color: c.gold,
                    ),
                    _statTile(
                      c,
                      icon: Icons.blur_circular_rounded,
                      label: 'التسبيحات',
                      value: '$todayTasbih',
                      color: const Color(0xFF1B3A73),
                    ),
                    _statTile(
                      c,
                      icon: Icons.favorite_rounded,
                      label: 'الأذكار المقروءة',
                      value: '$todayAdhkar',
                      color: c.main,
                    ),
                  ],
                ),

                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'نشاط الصلوات آخر 7 أيام',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: c.text,
                              ),
                            ),
                            Text(
                              '$weekPrayers / 35',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: c.main,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 118,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: days.map((entry) {
                              final date = entry['date'] as DateTime;
                              final prayers = entry['prayers'] as int;
                              final ratio = (prayers / 5.0).clamp(0.0, 1.0);
                              final dayLabel =
                                  _arabicWeekdays[(date.weekday - 1) % 7];
                              final isToday = date.day == DateTime.now().day &&
                                  date.month == DateTime.now().month;

                              return Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Text(
                                      '$prayers',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: isToday ? c.gold : c.muted,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures()
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 350),
                                      curve: Curves.easeOutCubic,
                                      width: 24,
                                      height: math.max(8, 68 * ratio),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(8),
                                        color: prayers == 5
                                            ? c.gold
                                            : (prayers > 0 ? c.main : c.soft),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      dayLabel,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: isToday
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: isToday ? c.main : c.muted,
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
                ),

                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'إجمالي الأسبوع',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: c.text,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _row(c, 'الصلوات', '$weekPrayers صلاة'),
                        const Divider(height: 18),
                        _row(c, 'القرآن الكريم', '$weekPages صفحة'),
                        const Divider(height: 18),
                        _row(c, 'التسبيح والذكر', '$weekTasbih تسبيحة'),
                        const Divider(height: 18),
                        _row(c, 'الأذكار اليومية', '$weekAdhkar ذكر'),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.shield_outlined, size: 15, color: c.muted),
                    const SizedBox(width: 6),
                    Text(
                      'جميع إحصاءاتك محفوظة محلياً على جهازك فقط بخصوصية كاملة.',
                      style: TextStyle(fontSize: 11.5, color: c.muted),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    ),
    );
  }

  Widget _statTile(
    AppColors c, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: c.muted,
                  ),
                ),
              ),
            ],
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: c.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(AppColors c, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: c.muted,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: c.text,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
