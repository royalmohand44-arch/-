import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';

class UpdateDialog extends StatefulWidget {
  final AppUpdateInfo info;

  const UpdateDialog({super.key, required this.info});

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  static const MethodChannel _updaterChannel =
      MethodChannel('app.mr1.taaa/updater');

  bool _downloading = false;
  double _progress = 0;
  String _status = '';
  String? _savedPath;
  bool _failed = false;

  Future<void> _openBrowser(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Future<void> _downloadInsideApp() async {
    if (!Platform.isAndroid) {
      await _openBrowser(widget.info.releaseUrl);
      return;
    }

    setState(() {
      _downloading = true;
      _failed = false;
      _progress = 0;
      _status = 'جارٍ بدء التنزيل…';
    });

    try {
      final client = http.Client();
      final req = http.Request('GET', Uri.parse(widget.info.downloadUrl));
      final res = await client.send(req).timeout(const Duration(seconds: 60));
      if (res.statusCode != 200) {
        client.close();
        throw Exception('HTTP ${res.statusCode}');
      }

      final total = res.contentLength ?? 0;
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/taaa-${widget.info.version}.apk');
      if (await file.exists()) await file.delete();
      final sink = file.openWrite();

      var received = 0;
      await for (final chunk in res.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (mounted) {
          final mbDone = (received / (1024 * 1024)).toStringAsFixed(1);
          final mbTotal =
              total > 0 ? (total / (1024 * 1024)).toStringAsFixed(1) : '?';
          setState(() {
            _progress = total > 0 ? (received / total).clamp(0.0, 1.0) : 0.0;
            _status = 'تم تنزيل $mbDone MB من $mbTotal MB';
          });
        }
      }
      await sink.flush();
      await sink.close();
      client.close();

      if (!mounted) return;
      setState(() {
        _downloading = false;
        _progress = 1.0;
        _savedPath = file.path;
        _status = 'اكتمل التحميل — جارٍ فتح التثبيت…';
      });

      await _openApkFile(file.path);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _failed = true;
        _status = 'تعذر التحميل داخل التطبيق — يمكنك التحميل عبر المتصفح.';
      });
    }
  }

  Future<void> _openApkFile(String path) async {
    try {
      final ok = await _updaterChannel.invokeMethod<bool>('openApk', {'path': path});
      if (ok != true && mounted) {
        setState(() {
          _status = 'اضغط «فتح بالمتصفح» لإكمال التثبيت.';
          _failed = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _status = 'اضغط «فتح بالمتصفح» لإكمال التثبيت.';
          _failed = true;
        });
      }
    }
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
            'الإصدار ${widget.info.version} جاهز للتحميل (الحالي: ${UpdateService.currentVersion}).',
            style: TextStyle(color: c.muted, fontSize: 13),
          ),
          if (widget.info.notes.isNotEmpty) ...[
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 150),
              child: SingleChildScrollView(
                child: Text(
                  widget.info.notes,
                  style: TextStyle(color: c.text, fontSize: 13, height: 1.6),
                ),
              ),
            ),
          ],
          if (_downloading || _savedPath != null || _status.isNotEmpty) ...[
            const SizedBox(height: 14),
            if (_downloading || _progress > 0)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: _progress > 0 ? _progress : null,
                  minHeight: 8,
                  backgroundColor: c.soft,
                  valueColor: AlwaysStoppedAnimation(c.main),
                ),
              ),
            const SizedBox(height: 6),
            Text(
              _status,
              style: TextStyle(
                color: _failed ? const Color(0xFFC0392B) : c.main,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'يتم التنزيل مباشرة داخل التطبيق — بعد اكتماله اضغط تثبيت وتبقى بياناتك محفوظة.',
            style: TextStyle(color: c.muted, fontSize: 11.5),
          ),
        ],
      ),
      actions: [
        if (!_downloading)
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('لاحقاً'),
          ),
        if (_failed)
          OutlinedButton.icon(
            onPressed: () => _openBrowser(widget.info.downloadUrl),
            icon: const Icon(Icons.open_in_browser_rounded, size: 17),
            label: const Text('المتصفح'),
          ),
        if (_savedPath != null && !_downloading)
          ElevatedButton.icon(
            onPressed: () => _openApkFile(_savedPath!),
            icon: const Icon(Icons.install_mobile_rounded, size: 18),
            label: const Text('تثبيت الآن'),
          )
        else
          ElevatedButton.icon(
            onPressed: _downloading ? null : _downloadInsideApp,
            icon: const Icon(Icons.download_rounded, size: 18),
            label: Text(_downloading
                ? '${(_progress * 100).round()}%'
                : 'تنزيل من التطبيق'),
          ),
      ],
    );
  }
}
