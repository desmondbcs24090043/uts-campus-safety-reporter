import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'package:team_repo/data/repositories/repository_exception.dart';
import 'package:team_repo/features/auth/data/auth_repository.dart';
import 'package:team_repo/features/auth/presentation/auth_cubit.dart';
import 'package:team_repo/features/auth/presentation/auth_error_text.dart';
import 'package:team_repo/features/auth/presentation/login_page.dart';
import 'package:team_repo/features/auth/presentation/register_page.dart';

class _FailingAuth implements AuthRepository {
  _FailingAuth(this.error);
  final Object error;
  @override
  Future<void> signUp({required String email, required String password}) async =>
      throw error;
  @override
  Future<String> signIn({required String email, required String password}) async =>
      throw error;
  @override
  Future<void> signOut() async {}
  @override
  Future<String?> getCurrentRole() async => null;
}

const _wrongPassword = AuthApiException(
  'Invalid login credentials',
  statusCode: '400',
  code: 'invalid_credentials',
);
const _emailTaken = AuthApiException(
  'User already registered',
  statusCode: '422',
  code: 'user_already_exists',
);

void main() {
  test('every sign-in and sign-up error becomes a plain sentence', () {
    final cases = <Object, String>{
      _wrongPassword: 'Wrong email or password.',
      Exception('Invalid login credentials'): 'Wrong email or password.',
      _emailTaken: 'This email already has an account. Please sign in.',
      const AuthApiException('Email not confirmed', code: 'email_not_confirmed'):
          'Please confirm your email first, then sign in.',
      const AuthApiException('Email address "a@b" is invalid',
              code: 'email_address_invalid'):
          'Please enter a valid email address.',
      const AuthApiException('Weak', code: 'weak_password'):
          'This password is too weak. Try a longer one.',
      const AuthApiException('Request rate limit reached', statusCode: '429'):
          'Too many attempts. Please wait a moment and try again.',
      AuthRetryableFetchException(
        message: 'ClientException with SocketException: Failed host lookup',
      ): 'Could not connect. Check your internet and try again.',
      StateError('Staff accounts must use the Web Admin portal.'):
          'Staff accounts must use the Web Admin portal.',
      const RepositoryException('Network problem.'): 'Network problem.',
      const FormatException('secret detail'):
          'Something went wrong. Please try again.',
    };
    cases.forEach((error, text) => expect(authErrorText(error), text));
  });

  testWidgets('a wrong password shows a plain message', (tester) async {
    await tester.pumpWidget(BlocProvider(
      create: (_) => AuthCubit(_FailingAuth(_wrongPassword)),
      child: const MaterialApp(home: LoginPage(demoMode: false)),
    ));
    await tester.enterText(find.byKey(const Key('auth-email')), 'a@b.c');
    await tester.enterText(find.byKey(const Key('auth-password')), 'wrong1');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Wrong email or password.'), findsOneWidget);
    expect(find.textContaining('AuthApiException'), findsNothing);
  });

  testWidgets('a register error is shown once, not again by the sign-in page',
      (tester) async {
    await tester.pumpWidget(BlocProvider(
      create: (_) => AuthCubit(_FailingAuth(_emailTaken)),
      child: const MaterialApp(home: LoginPage(demoMode: false)),
    ));
    tester.state<NavigatorState>(find.byType(Navigator)).push(
          MaterialPageRoute<void>(
              builder: (_) => const RegisterPage(demoMode: false)),
        );
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('auth-register-email')), 'a@b.c');
    await tester.enterText(
        find.byKey(const Key('auth-register-password')), 'secret1');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    const text = 'This email already has an account. Please sign in.';
    expect(find.text(text), findsOneWidget);
    // After the first message has gone, no second copy may follow.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(text), findsNothing);
  });
}
