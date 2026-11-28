import 'package:package_info_plus/package_info_plus.dart';

/// Pembaca informasi versi aplikasi dari paket `package_info_plus`.
abstract class AppVersionReader {
  Future<String> getVersionLabel();
}

class PackageInfoVersionReader implements AppVersionReader {
  const PackageInfoVersionReader();

  @override
  Future<String> getVersionLabel() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final version = info.version.trim();
      final build = info.buildNumber.trim();
      if (version.isEmpty) return '1.0.0';
      return build.isEmpty ? 'v$version' : 'v$version ($build)';
    } catch (_) {
      return 'v1.0.0 (1)';
    }
  }
}
