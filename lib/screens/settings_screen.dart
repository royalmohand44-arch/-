import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app_state.dart';
import '../data/cities.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';
import '../widgets/luxury_toggles.dart';
import '../widgets/update_dialog.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _checking = false;

  Future<void> _checkUpdate() async {
    setState(() => _checking = true);
    final info = await UpdateService.checkLatest();
    if (!mounted) return;
    setState(() => _checking = false);
    if (info != null) {
      showDialog(
        context: context,
        builder: (_) => UpdateDialog(info: info),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أنت تستخدم أحدث إصدار من التطبيق')),
      );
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
              16,
              16,
              28 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: [
              // Theme & Dark Mode
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('المظهر والألوان',
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: c.text)),
                      LuxuryToggleTile(
                        title: 'الوضع الليلي',
                        subtitle: 'ألوان هادئة مريحة للعين ليلاً',
                        icon: settings.dark
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                        value: settings.dark,
                        onChanged: settings.setDark,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          _paletteChip(settings, AppPalette.emerald, 'الزمردي',
                              const Color(0xFF04735B)),
                          _paletteChip(settings, AppPalette.royal, 'الملكي',
                              const Color(0xFF1D4E89)),
                          _paletteChip(settings, AppPalette.amber, 'الكهرماني',
                              const Color(0xFF9A5B13)),
                          _paletteChip(settings, AppPalette.plum, 'الأرجواني',
                              const Color(0xFF6A3D7A)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'حجم خط المصحف: ${(settings.mushafFontScale * 100).round()}%',
                        style: TextStyle(fontSize: 13, color: c.muted),
                      ),
                      Slider(
                        value: settings.mushafFontScale,
                        min: 0.75,
                        max: 1.5,
                        divisions: 15,
                        onChanged: settings.setMushafFontScale,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Prayer & Notifications settings
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('الصلاة والتنبيهات',
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: c.text)),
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
                      const SizedBox(height: 4),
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
                        initialValue: settings.calcMethod,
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
                      DropdownButtonFormField<int>(
                        initialValue: settings.preMinutes,
                        decoration: const InputDecoration(
                            labelText: 'تذكير قبل الأذان'),
                        items: const [
                          DropdownMenuItem(value: 0, child: Text('بدون تذكير')),
                          DropdownMenuItem(
                              value: 5, child: Text('قبل 5 دقائق')),
                          DropdownMenuItem(
                              value: 10, child: Text('قبل 10 دقائق')),
                          DropdownMenuItem(
                              value: 15, child: Text('قبل 15 دقيقة')),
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
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // In-app updates
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('تحديثات التطبيق',
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: c.text)),
                      const SizedBox(height: 6),
                      Text(
                        'الإصدار الحالي: ${UpdateService.currentVersion}',
                        style: TextStyle(color: c.muted, fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ElevatedButton.icon(
                            onPressed: _checking ? null : _checkUpdate,
                            icon: const Icon(Icons.system_update_rounded,
                                size: 18),
                            label: Text(_checking
                                ? 'جارٍ التحقق…'
                                : 'التحقق من وجود تحديث'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => launchUrl(
                              Uri.parse(UpdateService.directApkUrl),
                              mode: LaunchMode.externalApplication,
                            ),
                            icon: const Icon(Icons.download_rounded, size: 18),
                            label: const Text('تحميل APK مباشر'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _paletteChip(
      dynamic settings, AppPalette palette, String label, Color dot) {
    final active = settings.palette == palette;
    return ChoiceChip(
      selected: active,
      showCheckmark: false,
      avatar: CircleAvatar(backgroundColor: dot, radius: 8),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      onSelected: (_) => settings.setPalette(palette),
    );
  }
}
