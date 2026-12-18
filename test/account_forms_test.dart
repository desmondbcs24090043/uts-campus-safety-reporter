import 'package:team_repo/features/account/account_service.dart';
import 'package:team_repo/preview/profile_account_forms.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget page) => MaterialApp(home: page);

void main() {
  testWidgets('Edit Name saves the trimmed name', (tester) async {
    String? saved;
    await tester.pumpWidget(
      _host(
        EditNameUiPage(initialName: '', onSave: (name) async => saved = name),
      ),
    );
    await tester.enterText(
      find.byKey(const Key('edit-name-input')),
      '  Ali Tan  ',
    );
    await tester.tap(find.byKey(const Key('edit-name-save')));
    await tester.pumpAndSettle();
    expect(saved, 'Ali Tan');
  });

  testWidgets('Edit Name rejects a one-letter name', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(EditNameUiPage(initialName: '', onSave: (_) async => calls++)),
    );
    await tester.enterText(find.byKey(const Key('edit-name-input')), 'A');
    await tester.tap(find.byKey(const Key('edit-name-save')));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(
      find.text('Name must contain at least 2 characters'),
      findsOneWidget,
    );
  });

  Future<void> fillPasswords(
    WidgetTester tester, {
    required String current,
    required String next,
    required String confirm,
  }) async {
    await tester.enterText(find.byKey(const Key('password-current')), current);
    await tester.enterText(find.byKey(const Key('password-new')), next);
    await tester.enterText(find.byKey(const Key('password-confirm')), confirm);
    await tester.tap(find.byKey(const Key('password-save')));
    await tester.pumpAndSettle();
  }

  testWidgets('Change Password does nothing when the passwords differ', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(ChangePasswordUiPage(onSave: (_, _) async => calls++)),
    );
    await fillPasswords(
      tester,
      current: 'old-pass',
      next: 'new-pass-1',
      confirm: 'new-pass-2',
    );
    expect(calls, 0);
    expect(find.text('Passwords do not match'), findsOneWidget);
  });

  testWidgets('Change Password shows why it failed', (tester) async {
    await tester.pumpWidget(
      _host(
        ChangePasswordUiPage(
          onSave: (_, _) async =>
              throw const AccountFormError('Current password is incorrect.'),
        ),
      ),
    );
    await fillPasswords(
      tester,
      current: 'wrong',
      next: 'new-pass-1',
      confirm: 'new-pass-1',
    );
    expect(find.text('Current password is incorrect.'), findsOneWidget);
    expect(find.byKey(const Key('change-password-page')), findsOneWidget);
  });

  testWidgets('Change Password passes both passwords on', (tester) async {
    (String, String)? got;
    await tester.pumpWidget(
      _host(ChangePasswordUiPage(onSave: (a, b) async => got = (a, b))),
    );
    await fillPasswords(
      tester,
      current: 'old-pass',
      next: 'new-pass-1',
      confirm: 'new-pass-1',
    );
    expect(got, ('old-pass', 'new-pass-1'));
  });
}
