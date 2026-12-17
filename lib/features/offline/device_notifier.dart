import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../data/models/app_notification.dart';

/// Shows a phone notification when a new in-app notification arrives while
/// the Student App is open (Member 5: notifications). Android only: on web
/// and other platforms [start] does nothing, and the in-app list still works.
///
/// It listens to the signed-in student's own notifications stream, so it is
/// started for one session and stopped on sign-out.
class DeviceNotifier {
  DeviceNotifier({FlutterLocalNotificationsPlugin? plugin, bool? supported})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
      _supported =
          supported ??
          (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  final FlutterLocalNotificationsPlugin _plugin;
  final bool _supported;
  bool _initialised = false;
  StreamSubscription<List<AppNotification>>? _sub;
  final Set<String> _seen = <String>{};
  int _generation = 0; // only the latest start() may listen

  static const _channel = AndroidNotificationDetails(
    'campus_safety_updates',
    'Report updates',
    channelDescription: 'When your report is received or its status changes',
    importance: Importance.high,
    priority: Priority.high,
  );

  Future<void> start(Stream<List<AppNotification>> notifications) async {
    final generation = ++_generation;
    await _sub?.cancel();
    _sub = null;
    _seen.clear();
    if (!_supported) return;
    try {
      if (!_initialised) {
        await _plugin.initialize(
          const InitializationSettings(
            android: AndroidInitializationSettings('@drawable/ic_stat_campus'),
          ),
        );
        // Android 13+ asks the student once.
        await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
        _initialised = true;
      }
    } catch (e) {
      debugPrint('DeviceNotifier: setup failed: $e');
      return; // No phone alerts, but the app keeps working.
    }

    if (generation != _generation) return; // a newer start() or stop() won
    var firstBatch = true;
    _sub = notifications.listen((items) {
      if (firstBatch) {
        // Existing notifications are not shown again when the app opens.
        _seen.addAll(items.map((n) => n.id));
        firstBatch = false;
        return;
      }
      for (final n in items) {
        if (_seen.add(n.id) && !n.isRead) _show(n);
      }
    }, onError: (Object e) => debugPrint('DeviceNotifier: stream error: $e'));
  }

  Future<void> _show(AppNotification n) async {
    try {
      await _plugin.show(
        n.id.hashCode & 0x7fffffff,
        n.title,
        n.message,
        const NotificationDetails(android: _channel),
      );
    } catch (e) {
      debugPrint('DeviceNotifier: show failed: $e');
    }
  }

  Future<void> stop() async {
    _generation++;
    await _sub?.cancel();
    _sub = null;
    _seen.clear();
  }
}
