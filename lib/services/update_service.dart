import 'dart:convert';
import 'package:http/http.dart' as http;

class AppUpdateInfo {
  final String version;
  final String downloadUrl;
  final String releaseUrl;
  final String notes;

  const AppUpdateInfo({
    required this.version,
    required this.downloadUrl,
    required this.releaseUrl,
    required this.notes,
  });
}

class UpdateService {
  static const String currentVersion = '2.3.0';
  static const String latestReleaseApi =
      'https://api.github.com/repos/royalmohand44-arch/-/releases/latest';
  static const String directApkUrl =
      'https://github.com/royalmohand44-arch/-/releases/latest/download/app-release.apk';

  static Future<AppUpdateInfo?> checkLatest() async {
    try {
      final res = await http
          .get(
            Uri.parse(latestReleaseApi),
            headers: {'Accept': 'application/vnd.github+json'},
          )
          .timeout(const Duration(seconds: 7));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final rawTag = (data['tag_name'] ?? '').toString().replaceFirst('v', '').trim();
      if (rawTag.isEmpty) return null;

      if (_compareVersions(rawTag, currentVersion) > 0) {
        final assets = (data['assets'] as List<dynamic>? ?? []);
        String dl = directApkUrl;
        for (final a in assets) {
          final m = a as Map<String, dynamic>;
          final name = (m['name'] ?? '').toString();
          if (name.endsWith('.apk')) {
            dl = (m['browser_download_url'] ?? directApkUrl).toString();
            if (name == 'app-release.apk') break;
          }
        }
        return AppUpdateInfo(
          version: rawTag,
          downloadUrl: dl,
          releaseUrl: (data['html_url'] ??
                  'https://github.com/royalmohand44-arch/-/releases/latest')
              .toString(),
          notes: (data['body'] ?? '').toString(),
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static int _compareVersions(String a, String b) {
    final pa = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final pb = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    for (var i = 0; i < 3; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }
}
