import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Small on-device cache for the Student App (Member 5: offline caching).
///
/// Everything is stored per signed-in user, so on a shared phone one student
/// never sees another student's cached reports, notifications or drafts.
/// [clearUser] runs on sign-out and removes that user's cached reports and
/// notifications (pending drafts stay until the same user signs in again).
class OfflineCache {
  OfflineCache._();

  static const String _prefix = 'offline.v1';
  static const String _lastStudentKey = '$_prefix.lastStudent';

  static String _key(String userId, String name) => '$_prefix.$userId.$name';

  static const String reports = 'reports';
  static const String notifications = 'notifications';
  static const String drafts = 'drafts';

  static Future<List<Map<String, dynamic>>> readList(
    String userId,
    String name,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(userId, name));
    if (raw == null || raw.isEmpty) return const [];
    try {
      return (jsonDecode(raw) as List<dynamic>)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      // Corrupt or old-format cache: drop it instead of crashing the app.
      await prefs.remove(_key(userId, name));
      return const [];
    }
  }

  static Future<void> writeList(
    String userId,
    String name,
    List<Map<String, dynamic>> items,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    if (items.isEmpty) {
      await prefs.remove(_key(userId, name));
    } else {
      await prefs.setString(_key(userId, name), jsonEncode(items));
    }
  }

  /// The last student whose role was confirmed online. Lets the same student
  /// open the app (with cached data) when the role check cannot run offline.
  static Future<void> rememberStudent(String userId) async =>
      (await SharedPreferences.getInstance()).setString(
        _lastStudentKey,
        userId,
      );

  static Future<bool> isRememberedStudent(String userId) async =>
      (await SharedPreferences.getInstance()).getString(_lastStudentKey) ==
      userId;

  /// Sign-out: forget the cached reports/notifications of this user.
  static Future<void> clearUser(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(userId, reports));
    await prefs.remove(_key(userId, notifications));
    if (prefs.getString(_lastStudentKey) == userId) {
      await prefs.remove(_lastStudentKey);
    }
  }
}
