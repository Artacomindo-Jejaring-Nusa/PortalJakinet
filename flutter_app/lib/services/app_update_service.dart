import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../config/constants.dart';

class AppUpdateService {
  static const String currentVersion = '2.1.8';
  static bool _checkedThisSession = false;

  static bool _isNewerVersion(String remote, String current) {
    final rParts = remote
        .split('+')
        .first
        .split('.')
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
    final cParts = current
        .split('+')
        .first
        .split('.')
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
    for (int i = 0; i < 3; i++) {
      final r = i < rParts.length ? rParts[i] : 0;
      final c = i < cParts.length ? cParts[i] : 0;
      if (r > c) return true;
      if (r < c) return false;
    }
    return false;
  }

  static Future<void> checkForUpdate(BuildContext context) async {
    if (_checkedThisSession) return;
    _checkedThisSession = true;

    try {
      final uri = Uri.parse(
        '${AppConstants.apiBaseUrl}/system/mobile-update-info',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return;

      final decoded = jsonDecode(res.body);
      final data = decoded is Map<String, dynamic> ? decoded['data'] : null;
      if (data is! Map<String, dynamic>) return;

      final latestVersion = (data['latest_version'] ?? '').toString().trim();
      if (latestVersion.isEmpty ||
          !_isNewerVersion(latestVersion, currentVersion)) {
        return;
      }

      final forceUpdate = data['force_update'] == true;
      final title = (data['title'] ?? 'Update Aplikasi Tersedia').toString();
      final message =
          (data['message'] ??
                  'Versi terbaru aplikasi Portal Ajnusa ($latestVersion) sudah tersedia. Segera perbarui aplikasi Anda.')
              .toString();
      final androidUrl = (data['android_url'] ?? '').toString().trim();
      final iosUrl = (data['ios_url'] ?? '').toString().trim();
      final targetUrl = Platform.isIOS ? iosUrl : androidUrl;

      if (!context.mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: !forceUpdate,
        builder: (ctx) => PopScope(
          canPop: !forceUpdate,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.system_update_rounded,
                  color: Color(0xFF0F2A8F),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F2A8F).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Versi Baru: v$latestVersion (Saat ini: v$currentVersion)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F2A8F),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  style: const TextStyle(fontSize: 14, height: 1.4),
                ),
              ],
            ),
            actions: [
              if (!forceUpdate)
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Nanti'),
                ),
              if (targetUrl.isNotEmpty)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F2A8F),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final storeUri = Uri.tryParse(targetUrl);
                    if (storeUri != null) {
                      await launchUrl(
                        storeUri,
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                  child: const Text('Update Sekarang'),
                ),
            ],
          ),
        ),
      );
    } catch (_) {
      // Abaikan jika gagal mengecek versi saat offline
    }
  }
}
