import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/prayer_models.dart';
import '../services/prayer_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';

class DueAdhkarSlot {
  final String key;
  final String label;
  final String hint;
  final IconData icon;

  const DueAdhkarSlot({
    required this.key,
    required this.label,
    required this.hint,
    required this.icon,
  });
}

/// Determines the most recent prayer whose time has already arrived today.
PrayerEntry? currentDuePrayer(List<PrayerEntry> todayTimes, DateTime now) {
  final actual = todayTimes.where((e) => e.isPrayer).toList()
    ..sort((a, b) => a.time.compareTo(b.time));
  if (actual.isEmpty) return null;
  PrayerEntry? last;
  for (final p in actual) {
    if (!p.time.isAfter(now)) {
      last = p;
    }
  }
  return last ?? actual.last;
}

/// Determines which daily adhkar set is currently due based on prayer times.
DueAdhkarSlot currentDueAdhkar(List<PrayerEntry> todayTimes, DateTime now) {
  final fajr = todayTimes.where((e) => e.index == 0).firstOrNull?.time;
  final dhuhr = todayTimes.where((e) => e.index == 2).firstOrNull?.time;
  final asr = todayTimes.where((e) => e.index == 3).firstOrNull?.time;
  final isha = todayTimes.where((e) => e.index == 5).firstOrNull?.time;

  if (fajr != null && dhuhr != null && !now.isBefore(fajr) && now.isBefore(dhuhr)) {
    return const DueAdhkarSlot(
      key: 'morning',
      label: 'أذكار الصباح',
      hint: 'نور يومك وحصنك منذ الفجر',
      icon: Icons.wb_sunny_rounded,
    );
  }
  if (dhuhr != null && asr != null && !now.isBefore(dhuhr) && now.isBefore(asr)) {
    return const DueAdhkarSlot(
      key: 'after_prayer',
      label: 'أذكار بعد الصلاة',
      hint: 'عقب السلام من صلاة الظهر',
      icon: Icons.mosque_rounded,
    );
  }
  if (asr != null && isha != null && !now.isBefore(asr) && now.isBefore(isha.add(const Duration(minutes: 45)))) {
    return const DueAdhkarSlot(
      key: 'evening',
      label: 'أذكار المساء',
      hint: 'سكينة وطمأنينة بعد العصر',
      icon: Icons.nights_stay_rounded,
    );
  }
  return const DueAdhkarSlot(
    key: 'sleep',
    label: 'أذكار قبل النوم',
    hint: 'حصّن نفسك قبل أن تنام',
    icon: Icons.bedtime_rounded,
  );
}

/// Interactive daily check-in cards for Home Screen:
/// 1) "هل صليت [الصلاة الحالية]؟"
/// 2) "هل قرأت [الأذكار التي عليها الدور]؟"
class DailyCheckInSection extends StatelessWidget {
  final DateTime now;
  final List<PrayerEntry> todayTimes;
  final SettingsService settings;
  final ValueChanged<String> onOpenAdhkar;

  const DailyCheckInSection({
    super.key,
    required this.now,
    required this.todayTimes,
    required this.settings,
    required this.onOpenAdhkar,
  });

  @override
  Widget build(BuildContext context) {
    final duePrayer = currentDuePrayer(todayTimes, now);
    final dueAdhkar = currentDueAdhkar(todayTimes, now);
    final loggedCount = settings.todayLoggedCount();

    return Column(
      children: [
        if (duePrayer != null)
          _PrayerCheckInCard(
            prayer: duePrayer,
            done: settings.isPrayerLogged(duePrayer.index),
            loggedCount: loggedCount,
            onToggle: () {
              if (settings.hapticEnabled) HapticFeedback.mediumImpact();
              settings.togglePrayerLogged(duePrayer.index);
            },
          ),
        if (duePrayer != null) const SizedBox(height: 10),
        _AdhkarCheckInCard(
          slot: dueAdhkar,
          done: settings.isAdhkarLogged(dueAdhkar.key),
          onMark: (done) {
            if (settings.hapticEnabled) HapticFeedback.mediumImpact();
            settings.setAdhkarLogged(dueAdhkar.key, done);
          },
          onReadNow: () => onOpenAdhkar(dueAdhkar.key),
        ),
      ],
    );
  }
}

class _GlassCheckCard extends StatelessWidget {
  final bool done;
  final Widget child;

  const _GlassCheckCard({required this.done, required this.child});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final borderColor = done
        ? const Color(0xFF4FB07D).withValues(alpha: c.isDark ? 0.55 : 0.45)
        : c.gold.withValues(alpha: c.isDark ? 0.40 : 0.42);
    final bgColor = c.isDark
        ? (done
            ? const Color(0xFF1F2B26).withValues(alpha: 0.72)
            : const Color(0xFF282B33).withValues(alpha: 0.76))
        : (done
            ? const Color(0xFFEEF7F2).withValues(alpha: 0.90)
            : const Color(0xFFFFFFFF).withValues(alpha: 0.88));

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: borderColor, width: 1.1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: c.isDark ? 0.24 : 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _PrayerCheckInCard extends StatelessWidget {
  final PrayerEntry prayer;
  final bool done;
  final int loggedCount;
  final VoidCallback onToggle;

  const _PrayerCheckInCard({
    required this.prayer,
    required this.done,
    required this.loggedCount,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    const green = Color(0xFF4FB07D);

    return _GlassCheckCard(
      done: done,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        child: done
            ? Row(
                key: const ValueKey('prayer_done'),
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: green.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.check_rounded, color: green, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'تقبّل الله صلاة ${prayer.name}',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: c.text,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'أتممت $loggedCount من 5 صلوات اليوم',
                          style: TextStyle(fontSize: 11.5, color: c.muted),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: onToggle,
                    child: Text(
                      'تراجع',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: c.muted,
                      ),
                    ),
                  ),
                ],
              )
            : Row(
                key: const ValueKey('prayer_ask'),
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c.gold.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.mosque_rounded, color: c.gold, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'هل صليت ${prayer.name}؟',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: c.text,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'حان وقتها ${PrayerService.formatTime(prayer.time)} • اليوم $loggedCount/5',
                          style: TextStyle(fontSize: 11.5, color: c.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: onToggle,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFD9B262),
                      foregroundColor: const Color(0xFF17181B),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.check_rounded, size: 17),
                    label: const Text(
                      'نعم',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _AdhkarCheckInCard extends StatelessWidget {
  final DueAdhkarSlot slot;
  final bool done;
  final ValueChanged<bool> onMark;
  final VoidCallback onReadNow;

  const _AdhkarCheckInCard({
    required this.slot,
    required this.done,
    required this.onMark,
    required this.onReadNow,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    const green = Color(0xFF4FB07D);

    return _GlassCheckCard(
      done: done,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        child: done
            ? Row(
                key: const ValueKey('adhkar_done'),
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: green.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.verified_rounded, color: green, size: 21),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'أتممت ${slot.label}',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: c.text,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'في ميزان حسناتك بإذن الله',
                          style: TextStyle(fontSize: 11.5, color: c.muted),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => onMark(false),
                    child: Text(
                      'تراجع',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: c.muted,
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                key: const ValueKey('adhkar_ask'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: c.gold.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(slot.icon, color: c.gold, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'هل قرأت ${slot.label}؟',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: c.text,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              slot.hint,
                              style: TextStyle(fontSize: 11.5, color: c.muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onReadNow,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: c.text,
                            side: BorderSide(
                              color: c.line.withValues(alpha: 0.9),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          icon: const Icon(Icons.menu_book_rounded, size: 16),
                          label: const Text(
                            'اقرأها الآن',
                            style: TextStyle(
                              fontSize: 12.8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => onMark(true),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFD9B262),
                            foregroundColor: const Color(0xFF17181B),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          icon: const Icon(Icons.check_rounded, size: 17),
                          label: const Text(
                            'نعم، قرأتها',
                            style: TextStyle(
                              fontSize: 12.8,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
