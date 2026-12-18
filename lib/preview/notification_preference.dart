import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The student's choice in Settings > Notifications: whether report updates
/// pop up on this phone. Saved on the device (like Dark Mode).
///
/// Pop-up alerts exist only in the Android app; the in-app Notifications
/// page always keeps working, whatever this is set to.
abstract final class NotificationPreference {
  static const _key = 'student.phone_notifications';
  static SharedPreferences? _preferences;
  static final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);

  /// Pop-up alerts are only shown by the Android app.
  static bool get supportedOnThisDevice =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> restore() async {
    final preferences = await SharedPreferences.getInstance();
    _preferences = preferences;
    enabled.value = preferences.getBool(_key) ?? true;
  }

  static Future<void> set(bool value) async {
    enabled.value = value;
    final preferences = _preferences;
    if (preferences != null && !await preferences.setBool(_key, value)) {
      throw StateError('Could not save the Notifications preference.');
    }
  }
}
