import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:team_repo/preview/notification_preference.dart';
import 'package:team_repo/preview/profile_settings_ui.dart';

void main() {
  tearDown(() => NotificationPreference.enabled.value = true);

  testWidgets('Android: the switch turns phone alerts off and on', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsV2Page()));
    final toggle = find.byKey(const Key('settings-notifications-switch'));
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(NotificationPreference.enabled.value, isFalse);
    expect(find.text('Notification preference off'), findsOneWidget);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(NotificationPreference.enabled.value, isTrue);
  });

  testWidgets('iPhone: the switch is off and explains why', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await tester.pumpWidget(const MaterialApp(home: SettingsV2Page()));
      expect(
        find.text('Phone alerts are available in the Android app'),
        findsOneWidget,
      );
      final toggle = tester.widget<Switch>(
        find.byKey(const Key('settings-notifications-switch')),
      );
      expect(toggle.onChanged, isNull);
      expect(toggle.value, isFalse);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
