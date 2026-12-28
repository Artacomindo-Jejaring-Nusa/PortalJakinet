import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pub_semver/pub_semver.dart';
import '../config/constants.dart';

class AppUpdate {
  final String installed;
  final String latest;
  final String title;
  final String message;
  final bool requiredUpdate;
  final bool ios;
  final Uri? store;
  const AppUpdate._({
    required this.installed,
    required this.latest,
    required this.title,
    required this.message,
    required this.requiredUpdate,
    required this.ios,
    required this.store,
  });

  String get storeName => ios ? 'App Store' : 'Google Play';
  bool get blocking => requiredUpdate && store != null;

  static AppUpdate? fromSettings(
    Map<String, dynamic> data, {
    required String version,
    required String build,
    required bool ios,
  }) {
    String field(String key) => data[key]?.toString().trim() ?? '';
    final latest = field('latest_version').replaceFirst(RegExp(r'^[vV]'), '');
    final parts = latest.split('+');
    if (parts.length > 2 || latest.isEmpty) return null;
    if (!RegExp(r'^\d+\.\d+\.\d+(?:-[a-zA-Z0-9.-]+)?$').hasMatch(parts.first)) {
      return null;
    }
    final current = Version.parse(version.split('+').first);
    final remote = Version.parse(parts.first);
    final remoteBuild = parts.length == 2 ? int.tryParse(parts.last) : null;
    final currentBuild = int.tryParse(build);
    if (parts.length == 2 && remoteBuild == null) return null;
    if (remote < current) return null;
    if (remote == current &&
        (remoteBuild == null ||
            currentBuild == null ||
            remoteBuild <= currentBuild)) {
      return null;
    }
    final url = Uri.tryParse(field(ios ? 'ios_url' : 'android_url'));
    final valid =
        url != null &&
        url.scheme == 'https' &&
        url.userInfo.isEmpty &&
        !url.hasPort &&
        (ios
            ? (url.host == 'apps.apple.com' ||
                      url.host == 'itunes.apple.com') &&
                  RegExp(r'/id[0-9]+/?$').hasMatch(url.path)
            : url.host == 'play.google.com' &&
                  url.path == '/store/apps/details' &&
                  (url.queryParameters['id'] ?? '').isNotEmpty);
    return AppUpdate._(
      installed: parts.length == 2 ? '$version+$build' : version,
      latest: latest,
      title: field('title').isEmpty ? 'Pembaruan tersedia' : field('title'),
      message: field('message').isEmpty
          ? 'Perbarui Portal Ajnusa untuk menggunakan versi terbaru.'
          : field('message'),
      requiredUpdate: data['force_update'] == true,
      ios: ios,
      store: valid ? url : null,
    );
  }
}

class AppUpdateService {
  static Future<AppUpdate?> load() async {
    if (!Platform.isAndroid && !Platform.isIOS) return null;
    final package = await PackageInfo.fromPlatform();
    final response = await http
        .get(
          Uri.parse('${AppConstants.apiBaseUrl}/system/mobile-update-info'),
          headers: {'Cache-Control': 'no-cache'},
        )
        .timeout(const Duration(seconds: 6));
    if (response.statusCode != 200) {
      throw HttpException('Pengaturan pembaruan tidak tersedia');
    }
    final body = jsonDecode(response.body);
    final data = body is Map ? body['data'] : null;
    if (data is! Map<String, dynamic> || data['latest_version'] is! String) {
      throw const FormatException('Pengaturan versi tidak lengkap');
    }
    return AppUpdate.fromSettings(
      data,
      version: package.version,
      build: package.buildNumber,
      ios: Platform.isIOS,
    );
  }
}
