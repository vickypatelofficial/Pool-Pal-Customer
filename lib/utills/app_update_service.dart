import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Checks the Play Store (Android) or App Store (iOS) for a newer app version
/// and shows an update dialog if one is available.
class AppUpdateService {
  static const _playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.poolpal.userapp';

  /// Call once at app startup (e.g. from splash screen).
  /// Shows a dialog if a newer version is available on the store.
  static Future<void> checkForUpdate(BuildContext context) async {
    try {
      final info = await PackageInfo.fromPlatform();
      final currentVersion = info.version; // e.g. "1.0.4"

      String? storeVersion;
      if (Platform.isAndroid) {
        storeVersion = await _getPlayStoreVersion(info.packageName);
      } else if (Platform.isIOS) {
        storeVersion = await _getAppStoreVersion(info.packageName);
      }

      if (storeVersion == null) return;
      if (!_isNewerVersion(currentVersion, storeVersion)) return;

      if (!context.mounted) return;
      _showUpdateDialog(context, storeVersion);
    } catch (e) {
      debugPrint('AppUpdateService: $e');
    }
  }

  /// Fetch latest version from Google Play Store page.
  static Future<String?> _getPlayStoreVersion(String packageName) async {
    try {
      final url = Uri.parse(
          'https://play.google.com/store/apps/details?id=$packageName&hl=en');
      final response = await http.get(url).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;

      // The Play Store page embeds the version in a specific pattern
      final match = RegExp(r'\[\[\["(\d+\.\d+\.\d+)"\]\]').firstMatch(response.body);
      return match?.group(1);
    } catch (_) {
      return null;
    }
  }

  /// Fetch latest version from Apple App Store lookup API.
  static Future<String?> _getAppStoreVersion(String bundleId) async {
    try {
      final url =
          Uri.parse('https://itunes.apple.com/lookup?bundleId=$bundleId');
      final response = await http.get(url).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;

      final data = jsonDecode(response.body);
      final results = data['results'] as List?;
      if (results == null || results.isEmpty) return null;
      return results[0]['version'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// Compare semantic versions. Returns true if [storeVersion] > [currentVersion].
  static bool _isNewerVersion(String currentVersion, String storeVersion) {
    final current = currentVersion.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final store = storeVersion.split('.').map((e) => int.tryParse(e) ?? 0).toList();

    // Pad to same length
    while (current.length < 3) current.add(0);
    while (store.length < 3) store.add(0);

    for (int i = 0; i < 3; i++) {
      if (store[i] > current[i]) return true;
      if (store[i] < current[i]) return false;
    }
    return false;
  }

  /// Show a non-dismissible update dialog.
  static void _showUpdateDialog(BuildContext context, String newVersion) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Available'),
        content: Text(
          'A new version ($newVersion) is available. Please update the app for the best experience.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Later'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _openStore();
            },
            child: const Text('Update Now'),
          ),
        ],
      ),
    );
  }

  /// Open the appropriate store listing.
  static Future<void> _openStore() async {
    final Uri url;
    if (Platform.isAndroid) {
      url = Uri.parse(_playStoreUrl);
    } else {
      // Replace with your actual App Store URL when available
      url = Uri.parse(_playStoreUrl);
    }
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }
}
