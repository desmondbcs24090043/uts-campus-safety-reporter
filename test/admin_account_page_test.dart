// Member 4: Web Admin "My account" and "Settings" are separate pages.
// My account = who is signed in (+ Sign out); Settings = theme and About.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:team_repo/admin/pages/admin_account_page.dart';
import 'package:team_repo/admin/pages/admin_settings_page.dart';
import 'package:team_repo/admin/widgets/status_chip.dart';

final _staff = User(
  id: 'staff-1',
  appMetadata: const {},
  userMetadata: const {},
  aud: 'authenticated',
  email: 'admin.test@uts.local',
  createdAt: '2026-11-13T00:00:00Z',
  lastSignInAt: '2026-12-19T14:05:00Z',
);

void main() {
  testWidgets('My account shows the staff email, access and last sign-in', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AdminAccountPage(user: _staff, onSignOut: () async {}),
      ),
    );
    expect(find.text('admin.test@uts.local'), findsOneWidget);
    expect(find.text('Campus safety staff'), findsOneWidget);
    expect(
      find.text(formatDateTime(DateTime.parse('2026-12-19T14:05:00Z'))),
      findsOneWidget,
    );
    // Workspace options are not here.
    expect(find.text('Appearance'), findsNothing);
  });

  testWidgets('Sign out asks first and only signs out after confirming', (
    tester,
  ) async {
    var signedOut = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AdminAccountPage(
                    user: _staff,
                    onSignOut: () async => signedOut++,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('admin-account-sign-out')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(signedOut, 0);
    expect(find.byType(AdminAccountPage), findsOneWidget);

    await tester.tap(find.byKey(const Key('admin-account-sign-out')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await tester.pumpAndSettle();
    expect(signedOut, 1);
    // Back on the workspace page, not left on My account.
    expect(find.byType(AdminAccountPage), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('Settings has the theme and About, not the account', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AdminSettingsPage()));
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('About'), findsOneWidget);
    expect(find.text('Signed-in email'), findsNothing);
    expect(find.text('My account'), findsNothing);
  });
}
