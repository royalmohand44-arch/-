import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../app_info.dart';
import '../app_state.dart';
import '../data/cities.dart';
import '../services/backup_service.dart';
import '../services/settings_service.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';
import '../widgets/instagram_icon.dart';
import '../widgets/luxury_toggles.dart';
import 'voice_dhikr_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmResetPrefs(
      BuildContext context, SettingsService settings) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعادة ضبط التفضيلات؟'),
        content: const Text(
          'سيتم إعادة ضبط المظهر وحجم الخط وخيارات القراءة والسبحة فقط.\nلن تُحذف الآيات المحفوظة أو سجل الصلاة أو تقدم الختمة.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('إعادة الضبط'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await settings.resetDisplayPreferences();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تمت إعادة ضبط التفضيلات بنجاح')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final settings = services.settings;
    final c = context.appColors;

    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          return ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              14,
              16,
              32 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: [
              // 1. Appearance & Experience
              _sectionCard(
                c: c,
                icon: Icons.palette_rounded,
                title: 'المظهر والتجربة',
                children: [
                  LuxuryToggleTile(
                    title: 'الوضع الليلي',
                    subtitle: 'ألوان هادئة مريحة للعين ليلاً',
                    icon: settings.dark
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                    value: settings.dark,
                    onChanged: settings.setDark,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'لون الهوية البصرية',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: c.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _paletteChip(settings, AppPalette.emerald, 'الأسود الهادئ',
                          const Color(0xFF282A30)),
                      _paletteChip(settings, AppPalette.royal, 'الملكي',
                          const Color(0xFF1D4E89)),
                      _paletteChip(settings, AppPalette.amber, 'الكهرماني',
                          const Color(0xFF9A5B13)),
                      _paletteChip(settings, AppPalette.plum, 'الأرجواني',
                          const Color(0xFF6A3D7A)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LuxuryToggleTile(
                    title: 'الاهتزاز التفاعلي',
                    subtitle: 'اهتزاز خفيف عند التسبيح والأذكار',
                    icon: Icons.vibration_rounded,
                    value: settings.hapticEnabled,
                    onChanged: (v) {
                      settings.setHapticEnabled(v);
                      if (v) HapticFeedback.lightImpact();
                    },
                  ),
                  LuxuryToggleTile(
                    title: 'بطاقة آية اليوم',
                    subtitle: 'إظهار آية ملهمة في الصفحة الرئيسية',
                    icon: Icons.auto_awesome_rounded,
                    value: settings.showDailyAyahCard,
                    onChanged: settings.setShowDailyAyahCard,
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 2. Quran & Reading Preferences
              _sectionCard(
                c: c,
                icon: Icons.menu_book_rounded,
                title: 'المصحف والقراءة',
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'حجم خط المصحف',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: c.text,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: c.soft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${(settings.mushafFontScale * 100).round()}%',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: c.main,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: settings.mushafFontScale.clamp(0.75, 1.5),
                    min: 0.75,
                    max: 1.5,
                    divisions: 15,
                    onChanged: settings.setMushafFontScale,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'لون ورق المصحف الافتراضي',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: c.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _toneChip(settings, 'auto', 'تلقائي', c),
                      _toneChip(settings, 'parchment', 'كريمي', c),
                      _toneChip(settings, 'pure', 'أبيض', c),
                      _toneChip(settings, 'night', 'ليلي', c),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LuxuryToggleTile(
                    title: 'إبقاء الشاشة مضاءة',
                    subtitle: 'منع إطفاء الشاشة أثناء قراءة القرآن',
                    icon: Icons.wb_sunny_outlined,
                    value: settings.keepScreenOn,
                    onChanged: settings.setKeepScreenOn,
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    initialValue: const [10, 15, 30, 60]
                            .contains(settings.khatmaDays)
                        ? settings.khatmaDays
                        : 30,
                    decoration:
                        const InputDecoration(labelText: 'مدة خطة الختمة'),
                    items: const [
                      DropdownMenuItem(value: 10, child: Text('10 أيام')),
                      DropdownMenuItem(value: 15, child: Text('15 يوماً')),
                      DropdownMenuItem(value: 30, child: Text('30 يوماً (شهر)')),
                      DropdownMenuItem(value: 60, child: Text('60 يوماً (شهران)')),
                    ],
                    onChanged: (v) {
                      if (v != null) settings.setKhatmaDays(v);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 3. Adhkar & Tasbih Preferences
              _sectionCard(
                c: c,
                icon: Icons.spa_rounded,
                title: 'الأذكار والسبحة',
                children: [
                  LuxuryToggleTile(
                    title: 'التمرير التلقائي للأذكار',
                    subtitle: 'الانتقال للذكر التالي فور إتمام العدد',
                    icon: Icons.swipe_vertical_rounded,
                    value: settings.autoAdvanceAdhkar,
                    onChanged: settings.setAutoAdvanceAdhkar,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'هدف الدورة الافتراضي في السبحة',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: c.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [33, 99, 100].map((target) {
                      final active = settings.tasbihTarget == target;
                      return ChoiceChip(
                        selected: active,
                        showCheckmark: false,
                        selectedColor: c.main,
                        label: Text(
                          '$target تسبيحة',
                          style: TextStyle(
                            color: active ? Colors.white : c.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onSelected: (_) => settings.setTasbihTarget(target),
                      );
                    }).toList(),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 4. Prayer, Azan & Fasting Reminders
              _sectionCard(
                c: c,
                icon: Icons.notifications_active_rounded,
                title: 'الصلاة والتنبيهات',
                children: [
                  LuxuryToggleTile(
                    title: 'تفعيل الأذان والإشعارات',
                    subtitle: 'تنبيهات دقيقة في الخلفية لكل صلاة',
                    icon: Icons.notifications_active_rounded,
                    value: settings.notifEnabled,
                    onChanged: (v) async {
                      if (v) {
                        await services.notifications.requestPermissions();
                      }
                      await settings.setNotifEnabled(v);
                      await services.notifications.scheduleDailyPrayers(
                        settings: settings,
                        prayerService: services.prayer,
                      );
                    },
                  ),
                  LuxuryToggleTile(
                    title: 'تشغيل صوت الأذان',
                    subtitle: 'إشعارات بصوت المؤذن المختار',
                    icon: Icons.volume_up_rounded,
                    value: settings.notifSound,
                    onChanged: (v) async {
                      await settings.setNotifSound(v);
                      await services.notifications.scheduleDailyPrayers(
                        settings: settings,
                        prayerService: services.prayer,
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: kCalcMethods.any((m) => m.key == settings.calcMethod)
                        ? settings.calcMethod
                        : 'egyptian',
                    decoration:
                        const InputDecoration(labelText: 'طريقة الحساب'),
                    items: kCalcMethods
                        .map((m) => DropdownMenuItem(
                              value: m.key,
                              child: Text(m.label),
                            ))
                        .toList(),
                    onChanged: (k) async {
                      if (k == null) return;
                      await settings.setCalcMethod(k);
                      await services.notifications.scheduleDailyPrayers(
                        settings: settings,
                        prayerService: services.prayer,
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: settings.madhab == 'hanafi' ? 'hanafi' : 'shafi',
                    decoration: const InputDecoration(
                        labelText: 'المذهب الفقهي (وقت العصر)'),
                    items: const [
                      DropdownMenuItem(
                        value: 'shafi',
                        child: Text('الشافعي / المالكي / الحنبلي'),
                      ),
                      DropdownMenuItem(
                        value: 'hanafi',
                        child: Text('الحنفي'),
                      ),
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
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int>(
                    initialValue: const [0, 5, 10, 15].contains(settings.preMinutes)
                        ? settings.preMinutes
                        : 0,
                    decoration:
                        const InputDecoration(labelText: 'تذكير قبل الأذان'),
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('بدون تذكير')),
                      DropdownMenuItem(value: 5, child: Text('قبل 5 دقائق')),
                      DropdownMenuItem(value: 10, child: Text('قبل 10 دقائق')),
                      DropdownMenuItem(value: 15, child: Text('قبل 15 دقيقة')),
                    ],
                    onChanged: (v) async {
                      if (v == null) return;
                      await settings.setPreMinutes(v);
                      await services.notifications.scheduleDailyPrayers(
                        settings: settings,
                        prayerService: services.prayer,
                      );
                    },
                  ),
                  const SizedBox(height: 6),
                  LuxuryToggleTile(
                    title: 'تذكير صيام الأيام البيض',
                    subtitle: 'أيام 13 و14 و15 من كل شهر هجري',
                    icon: Icons.nightlight_round,
                    value: settings.whiteDaysReminder,
                    onChanged: (v) async {
                      await settings.setWhiteDaysReminder(v);
                      await services.notifications.scheduleDailyPrayers(
                        settings: settings,
                        prayerService: services.prayer,
                      );
                    },
                  ),
                  LuxuryToggleTile(
                    title: 'تذكير صيام الاثنين والخميس',
                    subtitle: 'تذكير أسبوعي قبل يوم الصيام',
                    icon: Icons.event_repeat_rounded,
                    value: settings.monThuReminder,
                    onChanged: (v) async {
                      await settings.setMonThuReminder(v);
                      await services.notifications.scheduleDailyPrayers(
                        settings: settings,
                        prayerService: services.prayer,
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 4.5. Core Daily Adhkar Reminders (ON by default)
              _sectionCard(
                c: c,
                icon: Icons.auto_awesome_rounded,
                title: 'تذكير الأذكار الأساسية',
                children: [
                  LuxuryToggleTile(
                    title: 'أذكار الصباح',
                    subtitle: 'تذكير تلقائي بعد صلاة الفجر بـ 15 دقيقة',
                    icon: Icons.wb_twilight_rounded,
                    value: settings.morningAdhkarReminder,
                    onChanged: (v) async {
                      if (v) {
                        await services.notifications.requestPermissions();
                      }
                      await settings.setMorningAdhkarReminder(v);
                      await services.notifications.scheduleDailyPrayers(
                        settings: settings,
                        prayerService: services.prayer,
                      );
                    },
                  ),
                  LuxuryToggleTile(
                    title: 'أذكار المساء',
                    subtitle: 'تذكير تلقائي بعد صلاة العصر بـ 15 دقيقة',
                    icon: Icons.wb_sunny_outlined,
                    value: settings.eveningAdhkarReminder,
                    onChanged: (v) async {
                      if (v) {
                        await services.notifications.requestPermissions();
                      }
                      await settings.setEveningAdhkarReminder(v);
                      await services.notifications.scheduleDailyPrayers(
                        settings: settings,
                        prayerService: services.prayer,
                      );
                    },
                  ),
                  LuxuryToggleTile(
                    title: 'أذكار ما بعد الصلاة',
                    subtitle: 'تذكير تلقائي بعد كل أذان بـ 10 دقائق',
                    icon: Icons.mosque_rounded,
                    value: settings.afterPrayerAdhkarReminder,
                    onChanged: (v) async {
                      if (v) {
                        await services.notifications.requestPermissions();
                      }
                      await settings.setAfterPrayerAdhkarReminder(v);
                      await services.notifications.scheduleDailyPrayers(
                        settings: settings,
                        prayerService: services.prayer,
                      );
                    },
                  ),
                  LuxuryToggleTile(
                    title: 'أذكار قبل النوم',
                    subtitle: 'تذكير يومي الساعة 11:00 مساءً',
                    icon: Icons.bedtime_rounded,
                    value: settings.sleepAdhkarReminder,
                    onChanged: (v) async {
                      if (v) {
                        await services.notifications.requestPermissions();
                      }
                      await settings.setSleepAdhkarReminder(v);
                      await services.notifications.scheduleDailyPrayers(
                        settings: settings,
                        prayerService: services.prayer,
                      );
                    },
                  ),
                  const Divider(height: 18),
                  LuxuryToggleTile(
                    title: 'دعاء ما بعد الأذان (الشعراوي)',
                    subtitle:
                        'تشغيل «اللهم رب هذه الدعوة التامة» بصوت الشيخ محمد متولي الشعراوي عقب الأذان تلقائيًا',
                    icon: Icons.record_voice_over_rounded,
                    value: settings.postAdhanDuaaEnabled,
                    onChanged: (v) async {
                      await settings.setPostAdhanDuaaEnabled(v);
                      await services.notifications.scheduleDailyPrayers(
                        settings: settings,
                        prayerService: services.prayer,
                      );
                    },
                  ),
                  const Divider(height: 18),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: c.gold.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.graphic_eq_rounded,
                        color: c.gold,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      'منبّه الذكر الصوتي اليومي',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: c.text,
                      ),
                    ),
                    subtitle: Text(
                      'مفعّل ${settings.totalDailyVoiceDhikrCount} مرة يومياً • صوت حقيقي (حصن المسلم)',
                      style: TextStyle(fontSize: 11.5, color: c.muted),
                    ),
                    trailing: const Icon(Icons.chevron_left_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const VoiceDhikrScreen(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 5. Safe Preferences Reset
              _sectionCard(
                c: c,
                icon: Icons.tune_rounded,
                title: 'إدارة التفضيلات والنسخ الاحتياطي',
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () {
                            final json = BackupService.createBackupJson(
                              settings: settings,
                              cache: services.cache,
                            );
                            Share.share(
                              json,
                              subject: 'نسخة احتياطية — تطبيق طاعة',
                            );
                          },
                          icon: const Icon(Icons.upload_file_rounded, size: 18),
                          label: const Text('تصدير نسخة'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: c.line),
                          ),
                          onPressed: () => _showRestoreDialog(context, services),
                          icon: const Icon(Icons.download_rounded, size: 18),
                          label: const Text('استعادة نسخة'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      side: BorderSide(color: c.line),
                    ),
                    onPressed: () => _confirmResetPrefs(context, settings),
                    icon: const Icon(Icons.restore_rounded, size: 19),
                    label: const Text('إعادة ضبط المظهر وخيارات القراءة'),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 5.5. Smart OTA Updates (Shorebird Code Push)
              ListenableBuilder(
                listenable: services.updates,
                builder: (context, _) {
                  final upd = services.updates;
                  final isChecking = upd.state == AppUpdateState.checking ||
                      upd.state == AppUpdateState.downloading;
                  final isReady = upd.state == AppUpdateState.restartRequired;
                  return _sectionCard(
                    c: c,
                    icon: Icons.system_update_rounded,
                    title: 'التحديثات الذكية (OTA)',
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  upd.versionLabel,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: c.text,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  upd.statusMessage ??
                                      (upd.isShorebirdAvailable
                                          ? 'يتم تنزيل التحسينات الصغيرة تلقائياً وتطبيقها عند إعادة فتح التطبيق.'
                                          : 'هذه النسخة تعتمد حالياً على التحديث الكامل عبر APK حتى اكتمال ربط Shorebird.'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isReady ? c.gold : c.muted,
                                    fontWeight: isReady
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: isChecking ? null : upd.checkManually,
                          icon: isChecking
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.refresh_rounded, size: 18),
                          label: Text(
                            isChecking
                                ? 'جاري الفحص…'
                                : (isReady
                                    ? 'تحديث جاهز — أعد فتح التطبيق'
                                    : 'فحص التحديثات الآن'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),

              // 6. About & Developer Card (MR1 | مهند)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: c.isDark
                        ? [const Color(0xFF282A30), const Color(0xFF212328)]
                        : [const Color(0xFF282A30), const Color(0xFF212328)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: c.main.withValues(alpha: 0.18),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            'assets/images/app_icon.png',
                            width: 52,
                            height: 52,
                            errorBuilder: (_, __, ___) => Container(
                              width: 52,
                              height: 52,
                              color: Colors.white.withValues(alpha: 0.14),
                              child: const Icon(Icons.mosque_rounded,
                                  color: Color(0xFFEFC87B)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${AppInfo.appName} | ${AppInfo.appNameEn}',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                '${AppInfo.tagline} • الإصدار ${AppInfo.version}',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.code_rounded,
                              color: Color(0xFFEFC87B), size: 18),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'تطوير وتصميم',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  AppInfo.developer,
                                  style: TextStyle(
                                    color: Color(0xFFEFC87B),
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const InstagramProfileButton(onDarkSurface: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF282A30),
                            ),
                            onPressed: () => shareTaaaApp(context),
                            icon: const Icon(Icons.share_rounded, size: 18),
                            label: const Text(
                              'مشاركة التطبيق بالرابط',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          tooltip: 'نسخ رابط التحميل المباشر',
                          style: IconButton.styleFrom(
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.18),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.all(12),
                          ),
                          onPressed: () async {
                            await Clipboard.setData(
                              const ClipboardData(
                                  text: AppInfo.latestApkDownloadUrl),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('تم نسخ رابط تحميل التطبيق'),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.link_rounded, size: 20),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showRestoreDialog(
    BuildContext context,
    AppServices services,
  ) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('استعادة نسخة احتياطية'),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'الصق نص النسخة الاحتياطية (JSON) هنا…',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('استعادة'),
          ),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty && context.mounted) {
      try {
        await BackupService.restoreFromJson(
          rawJson: ctrl.text,
          settings: services.settings,
          cache: services.cache,
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تمت استعادة بياناتك بنجاح')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('تعذر الاستعادة: $e')),
          );
        }
      }
    }
    ctrl.dispose();
  }

  Widget _sectionCard({
    required AppColors c,
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: c.main, size: 19),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    color: c.text,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _paletteChip(
      SettingsService settings, AppPalette palette, String label, Color dot) {
    final active = settings.palette == palette;
    return ChoiceChip(
      selected: active,
      showCheckmark: false,
      avatar: CircleAvatar(backgroundColor: dot, radius: 8),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      onSelected: (_) => settings.setPalette(palette),
    );
  }

  Widget _toneChip(
      SettingsService settings, String value, String label, AppColors c) {
    final active = settings.readerToneDefault == value;
    return ChoiceChip(
      selected: active,
      showCheckmark: false,
      selectedColor: c.main,
      label: Text(
        label,
        style: TextStyle(
          color: active ? Colors.white : c.text,
          fontWeight: FontWeight.w700,
        ),
      ),
      onSelected: (_) => settings.setReaderToneDefault(value),
    );
  }
}
