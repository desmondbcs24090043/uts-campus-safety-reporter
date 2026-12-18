import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

/// A problem the student can fix; its message is shown as is.
class AccountFormError implements Exception {
  const AccountFormError(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Account changes for the logged-in student: display name, password and
/// profile photo. Everything goes through Supabase Auth and Storage with the
/// student's own session; no secret key is used.
///
/// - The name is kept in the auth user's metadata as `full_name`.
/// - The photo is kept in the PRIVATE `avatars` bucket under `<user id>/`,
///   and its path in the metadata as `avatar_path`. Only the owner can read
///   it (see supabase/migrations/20261219000006_profile_avatars.sql).
class AccountService {
  AccountService([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const bucket = 'avatars';
  static const maxPhotoBytes = 2 * 1024 * 1024;

  GoTrueClient get _auth => _client.auth;

  User _user() {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AccountFormError('Please sign in again.');
    }
    return user;
  }

  Future<void> updateDisplayName(String name) async {
    _user();
    final clean = name.trim();
    if (clean.length < 2 || clean.length > 60) {
      throw const AccountFormError('Name must be 2 to 60 characters.');
    }
    try {
      await _auth.updateUser(UserAttributes(data: {'full_name': clean}));
    } on AuthException catch (e) {
      throw AccountFormError(_friendly(e));
    }
  }

  /// Checks the current password first by signing in again with it, then
  /// sets the new one. A wrong current password changes nothing.
  Future<void> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    final email = _user().email;
    if (email == null) {
      throw const AccountFormError('This account has no email address.');
    }
    if (newPassword.length < 6) {
      throw const AccountFormError('Password must be at least 6 characters.');
    }
    if (newPassword == currentPassword) {
      throw const AccountFormError(
        'New password must be different from the current one.',
      );
    }
    try {
      await _auth.signInWithPassword(email: email, password: currentPassword);
    } on AuthException catch (e) {
      if (_isWrongPassword(e)) {
        throw const AccountFormError('Current password is incorrect.');
      }
      throw AccountFormError(_friendly(e));
    }
    try {
      await _auth.updateUser(UserAttributes(password: newPassword));
    } on AuthException catch (e) {
      throw AccountFormError(_friendly(e));
    }
  }

  /// Uploads a new profile photo and removes the previous one.
  Future<void> uploadAvatar(
    Uint8List bytes, {
    String? fileName,
    String? mimeType,
  }) async {
    final user = _user();
    if (bytes.isEmpty) throw const AccountFormError('This photo is empty.');
    if (bytes.length > maxPhotoBytes) {
      throw const AccountFormError('Photo must be smaller than 2 MB.');
    }
    final type = _imageType(bytes, fileName, mimeType);
    if (type == null) {
      throw const AccountFormError('Use a JPG, PNG or WebP photo.');
    }
    final oldPath = avatarPathOf(user);
    // A new name each time, so no old cached copy is ever shown.
    final path =
        '${user.id}/avatar-${DateTime.now().millisecondsSinceEpoch}.${type.$1}';
    try {
      await _client.storage
          .from(bucket)
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: type.$2),
          );
      await _auth.updateUser(UserAttributes(data: {'avatar_path': path}));
    } on StorageException {
      throw const AccountFormError(
        'Unable to upload the photo. Please try again.',
      );
    } on AuthException catch (e) {
      throw AccountFormError(_friendly(e));
    }
    if (oldPath != null && oldPath != path) await _removeQuietly(oldPath);
  }

  Future<void> removeAvatar() async {
    final oldPath = avatarPathOf(_user());
    if (oldPath == null) return;
    try {
      await _auth.updateUser(UserAttributes(data: {'avatar_path': null}));
    } on AuthException catch (e) {
      throw AccountFormError(_friendly(e));
    }
    await _removeQuietly(oldPath);
  }

  /// A short-lived link to the photo, or null if there is none.
  Future<String?> avatarUrl(String path) async {
    try {
      return await _client.storage.from(bucket).createSignedUrl(path, 3600);
    } catch (_) {
      return null;
    }
  }

  static String? avatarPathOf(User? user) {
    final value = user?.userMetadata?['avatar_path'];
    return value is String && value.isNotEmpty ? value : null;
  }

  static String? displayNameOf(User? user) {
    final value = user?.userMetadata?['full_name'];
    return value is String && value.trim().isNotEmpty ? value.trim() : null;
  }

  Future<void> _removeQuietly(String path) async {
    try {
      await _client.storage.from(bucket).remove([path]);
    } catch (_) {
      // An old photo left behind is harmless; it is private to its owner.
    }
  }

  static (String, String)? _imageType(
    Uint8List bytes,
    String? fileName,
    String? mimeType,
  ) {
    // Trust the file's own first bytes before its name.
    bool starts(List<int> sig, [int at = 0]) =>
        bytes.length >= at + sig.length &&
        List.generate(
          sig.length,
          (i) => bytes[at + i] == sig[i],
        ).every((b) => b);
    if (starts([0xFF, 0xD8, 0xFF])) return ('jpg', 'image/jpeg');
    if (starts([0x89, 0x50, 0x4E, 0x47])) return ('png', 'image/png');
    if (starts([0x52, 0x49, 0x46, 0x46]) &&
        starts([0x57, 0x45, 0x42, 0x50], 8)) {
      return ('webp', 'image/webp');
    }
    final mime = (mimeType ?? '').toLowerCase();
    final name = (fileName ?? '').toLowerCase();
    if (mime == 'image/jpeg' ||
        name.endsWith('.jpg') ||
        name.endsWith('.jpeg')) {
      return ('jpg', 'image/jpeg');
    }
    if (mime == 'image/png' || name.endsWith('.png')) {
      return ('png', 'image/png');
    }
    if (mime == 'image/webp' || name.endsWith('.webp')) {
      return ('webp', 'image/webp');
    }
    return null;
  }

  static bool _isWrongPassword(AuthException e) =>
      e.code == 'invalid_credentials' ||
      e.message.toLowerCase().contains('invalid login credentials');

  static String _friendly(AuthException e) {
    final message = e.message.toLowerCase();
    if (e.code == 'same_password' ||
        message.contains('different from the old')) {
      return 'New password must be different from the current one.';
    }
    if (e.code == 'weak_password' || message.contains('weak')) {
      return 'This password is too weak. Try a longer one.';
    }
    if (e.statusCode == '429' || message.contains('rate limit')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    return 'Something went wrong. Please check your connection and try again.';
  }
}
