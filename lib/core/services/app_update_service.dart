import 'package:dio/dio.dart';

class AppUpdateInfo {
  final String currentVersion;
  final String latestVersion;
  final String? downloadUrl;
  final String? releaseNotes;

  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    this.downloadUrl,
    this.releaseNotes,
  });

  bool get hasUpdate => _compareVersions(latestVersion, currentVersion) > 0;

  static int _compareVersions(String a, String b) {
    final pa = a.replaceFirst('v', '').split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final pb = b.replaceFirst('v', '').split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final len = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < len; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }
}

/// خدمة فحص تحديثات التطبيق من GitHub Releases (أو أي رابط JSON).
class AppUpdateService {
  static const String currentVersion = '1.0.0';
  final Dio _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 6)));

  /// يمرّر رابط GitHub Releases API مثل:
  /// `https://api.github.com/repos/USERNAME/wasla/releases/latest`
  Future<AppUpdateInfo?> checkForUpdate({required String releaseApiUrl}) async {
    if (releaseApiUrl.isEmpty) return null;
    try {
      final res = await _dio.get(releaseApiUrl);
      if (res.statusCode == 200 && res.data is Map) {
        final data = res.data as Map;
        final tag = (data['tag_name'] ?? '').toString().trim();
        if (tag.isEmpty) return null;

        String? apkUrl;
        final assets = data['assets'];
        if (assets is List) {
          for (final a in assets) {
            if (a is Map && (a['name']?.toString().endsWith('.apk') ?? false)) {
              apkUrl = a['browser_download_url']?.toString();
              break;
            }
          }
        }

        return AppUpdateInfo(
          currentVersion: currentVersion,
          latestVersion: tag,
          downloadUrl: apkUrl ?? data['html_url']?.toString(),
          releaseNotes: data['body']?.toString(),
        );
      }
    } catch (_) {}
    return null;
  }
}
