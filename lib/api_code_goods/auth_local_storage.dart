import 'dart:io' show Platform;
import 'dart:math';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String fcmTokenKey = 'fcmToken';
const String _deviceIdKey = 'device_id';

class AuthLocalStorage {
  /// Get or generate a persistent device ID
  static Future<String> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    var deviceId = prefs.getString(_deviceIdKey);
    if (deviceId == null || deviceId.isEmpty) {
      // Generate a unique device ID
      final platform = Platform.isIOS ? 'ios' : 'android';
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final random = Random().nextInt(999999).toString().padLeft(6, '0');
      deviceId = '${platform}_${timestamp}_$random';
      await prefs.setString(_deviceIdKey, deviceId);
    }
    return deviceId;
  }

  /// Get current FCM token from Firebase (fresh, not cached)
  static Future<String> getFirebaseFcmToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await saveFCMToken(token);
        return token;
      }
    } catch (_) {}
    // Fallback to cached token
    return (await getFCMToken()) ?? '';
  }

  static Future<void> saveFCMToken(String fcmToken) async {
    SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.setString(fcmTokenKey, fcmToken);
  }

  static Future<String?> getFCMToken() async {
    SharedPreferences preferences = await SharedPreferences.getInstance();
    return preferences.getString(fcmTokenKey);
  }

  static Future<void> removeFCMToken() async {
    SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.remove(fcmTokenKey);
  }
}
