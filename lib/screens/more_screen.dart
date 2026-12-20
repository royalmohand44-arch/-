import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'audio_screen.dart';
import 'khatma_screen.dart';
import 'names_screen.dart';
import 'qibla_screen.dart';
import 'saved_screen.dart';
import 'settings_screen.dart';
import 'tasbih_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final items = [
      (Icons.explore_rounded, 'القبلة', 'بوصلة دقيقة لاتجاه الكعبة المشرفة', const QiblaScreen()),
      (Icons.headphones_rounded, 'التلاوات والإذاعات', 'الاستماع للسور وإذاعات القرآن المباشرة', const AudioScreen()),
      (Icons.fingerprint_rounded, 'السبحة الإلكترونية', 'عداد أذكار مع اهتزاز خفيف وأهداف يومية', const TasbihScreen()),
      (Icons.auto_awesome_rounded, 'أسماء الله الحسنى', 'الأسماء التسعة والتسعون مع معانيها', const NamesScreen()),
      (Icons.track_changes_rounded, 'خطة الختمة', 'متابعة وردك اليومي حتى إتمام المصحف', const KhatmaScreen()),
      (Icons.bookmark_rounded, 'المحفوظات', 'الآيات والعلامات المحفوظة للرجوع السريع', const SavedScreen()),
      (Icons.settings_rounded, 'الإعدادات والتحديثات', 'المظهر، الحساب، المدينة، والإشعارات', const SettingsScreen()),
    ];

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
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
          ...items.map(
            (it) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => it.$4),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: c.soft,
                    foregroundColor: c.main,
                    child: Icon(it.$1, size: 20),
                  ),
                  title: Text(
                    it.$2,
                    style: TextStyle(fontWeight: FontWeight.w800, color: c.text),
                  ),
                  subtitle: Text(
                    it.$3,
                    style: TextStyle(fontSize: 12, color: c.muted),
                  ),
                  trailing: Icon(Icons.arrow_back_ios_new_rounded,
                      size: 16, color: c.muted),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
