import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';

class UpdateDialog extends StatelessWidget {
  final AppUpdateInfo info;

  const UpdateDialog({super.key, required this.info});

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return AlertDialog(
      backgroundColor: c.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          Icon(Icons.auto_awesome_rounded, color: c.main),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'تحديث جديد متوفر',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'الإصدار ${info.version} جاهز للتحميل (الإصدار الحالي: ${UpdateService.currentVersion}).',
            style: TextStyle(color: c.muted, fontSize: 13),
          ),
          if (info.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 160),
              child: SingleChildScrollView(
                child: Text(
                  info.notes,
                  style: TextStyle(color: c.text, fontSize: 13, height: 1.6),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'بعد تنزيل الملف ثبّته ثم عد إلى التطبيق — ستبقى جميع بياناتك محفوظة.',
            style: TextStyle(color: c.muted, fontSize: 12),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('لاحقاً'),
        ),
        ElevatedButton.icon(
          onPressed: () => _open(info.downloadUrl),
          icon: const Icon(Icons.download_rounded, size: 18),
          label: const Text('تحميل التحديث'),
        ),
      ],
    );
  }
}
