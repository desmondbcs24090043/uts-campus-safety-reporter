import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import '../../../data/repositories/repository_exception.dart';

/// Turns a sign-in or sign-up error into a sentence the user can act on.
/// Raw Supabase errors (codes, server address) are never shown.
String authErrorText(Object error) {
  if (error is RepositoryException) return error.message;
  if (error is StateError) return error.message;

  final text = error is AuthException ? error.message : error.toString();
  final lower = text.toLowerCase();
  final code = error is AuthException ? error.code : null;
  final status = error is AuthException ? error.statusCode : null;

  if (code == 'invalid_credentials' ||
      lower.contains('invalid login credentials')) {
    return 'Wrong email or password.';
  }
  if (code == 'user_already_exists' ||
      code == 'email_exists' ||
      lower.contains('already registered')) {
    return 'This email already has an account. Please sign in.';
  }
  if (code == 'email_not_confirmed' || lower.contains('email not confirmed')) {
    return 'Please confirm your email first, then sign in.';
  }
  if (code == 'email_address_invalid' || code == 'validation_failed') {
    return 'Please enter a valid email address.';
  }
  if (code == 'weak_password') {
    return 'This password is too weak. Try a longer one.';
  }
  if (status == '429' || lower.contains('rate limit')) {
    return 'Too many attempts. Please wait a moment and try again.';
  }
  if (error is AuthRetryableFetchException ||
      lower.contains('socketexception') ||
      lower.contains('clientexception') ||
      lower.contains('failed host lookup') ||
      lower.contains('failed to fetch')) {
    return 'Could not connect. Check your internet and try again.';
  }
  return 'Something went wrong. Please try again.';
}
