import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // 引入 Supabase

import 'live_mode.dart';
import 'preview_theme.dart';
import 'app_appearance.dart';
import 'notification_preference.dart';
import '../features/account/account_service.dart';
import 'profile_account_forms.dart';

/// Presentation-only Profile. User details arrive via the real auth integration.
/// Does not create, edit, or authenticate an account.
class ProfileV2Page extends StatelessWidget {
  const ProfileV2Page({super.key, this.onSignOut});

  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        key: const Key('profile-v2-list'),
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 32),
        children: [
          if (!LiveMode.of(context)) ...[
            const _PreviewLabel(),
            const SizedBox(height: 16),
          ],
          Text('Profile', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(
            'Manage your account and app preferences.',
            style: TextStyle(fontSize: 13.5, color: AdaptivePalette.muted),
          ),
          const SizedBox(height: 25),
          const _AccountCard(),
          const SizedBox(height: 24),
          Text('GENERAL', style: _sectionLabel()),
          const SizedBox(height: 11),
          Container(
            decoration: _cardDecoration(),
            child: Column(
              children: [
                _MenuRow(
                  itemKey: 'profile-open-settings',
                  icon: Icons.settings_outlined,
                  title: 'Settings',
                  subtitle: 'Appearance and app preferences',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SettingsV2Page(),
                    ),
                  ),
                ),
                const _MenuDivider(),
                _MenuRow(
                  itemKey: 'profile-open-help',
                  icon: Icons.help_outline_rounded,
                  title: 'Help & Support',
                  subtitle: 'Using the app and getting help',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const _HelpPage()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            key: const Key('profile-sign-out'),
            onPressed: onSignOut,
            icon: const Icon(Icons.logout_rounded, size: 19),
            label: const Text('Sign out'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AdaptivePalette.navy,
              backgroundColor: AdaptivePalette.surface,
              side: BorderSide(color: AdaptivePalette.border),
              padding: const EdgeInsets.symmetric(vertical: 17),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(17),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Appearance and notification settings for the student preview.
class SettingsV2Page extends StatefulWidget {
  const SettingsV2Page({super.key});

  @override
  State<SettingsV2Page> createState() => _SettingsV2PageState();
}

class _SettingsV2PageState extends State<SettingsV2Page> {
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: AppAppearance.darkMode,
    builder: (context, dark, _) => _buildSettings(context, dark),
  );

  Widget _buildSettings(BuildContext context, bool dark) {
    final background = AdaptivePalette.background;
    final surface = AdaptivePalette.surface;
    final foreground = AdaptivePalette.ink;
    final subtle = AdaptivePalette.muted;
    final border = AdaptivePalette.border;
    final accent = AdaptivePalette.navy;

    return Scaffold(
      key: const Key('settings-v2-page'),
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: foreground,
        title: const Text('Settings'),
        titleTextStyle: TextStyle(
          fontFamily: Theme.of(context).textTheme.titleLarge?.fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: foreground,
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
              children: [
                Text('ACCOUNT', style: _sectionLabel(color: subtle)),
                const SizedBox(height: 11),
                Container(
                  decoration: _cardDecoration(surface: surface, border: border),
                  child: _SettingsRow(
                    itemKey: 'settings-account',
                    icon: Icons.manage_accounts_outlined,
                    label: 'Account',
                    subtitle: 'Profile photo, name and password',
                    foreground: foreground,
                    muted: subtle,
                    accent: accent,
                    onTap: LiveMode.of(context)
                        ? () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const _AccountPage(),
                            ),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 27),
                Text('APPEARANCE', style: _sectionLabel(color: subtle)),
                const SizedBox(height: 11),
                Container(
                  decoration: _cardDecoration(surface: surface, border: border),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 9, 8, 9),
                    child: Row(
                      children: [
                        Icon(Icons.dark_mode_outlined, color: accent, size: 23),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Dark Mode',
                                style: TextStyle(
                                  color: foreground,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                dark
                                    ? 'Dark mode enabled'
                                    : 'Light mode enabled',
                                style: TextStyle(color: subtle, fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          key: const Key('settings-dark-mode-switch'),
                          value: dark,
                          onChanged: AppAppearance.setDarkMode,
                          activeTrackColor: AdaptivePalette.blue,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 27),
                Text('PREFERENCES', style: _sectionLabel(color: subtle)),
                const SizedBox(height: 11),
                ValueListenableBuilder<bool>(
                  valueListenable: NotificationPreference.enabled,
                  builder: (context, alertsOn, _) => Container(
                    decoration: _cardDecoration(
                      surface: surface,
                      border: border,
                    ),
                    child: Padding(
                      key: const Key('settings-notifications'),
                      padding: const EdgeInsets.fromLTRB(16, 9, 8, 9),
                      child: Row(
                        children: [
                          Icon(
                            Icons.notifications_none_rounded,
                            color: accent,
                            size: 23,
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Notifications',
                                  style: TextStyle(
                                    color: foreground,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  !NotificationPreference.supportedOnThisDevice
                                      ? 'Phone alerts are available in the Android app'
                                      : alertsOn
                                      ? 'Notification preference on'
                                      : 'Notification preference off',
                                  style: TextStyle(
                                    color: subtle,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch.adaptive(
                            key: const Key('settings-notifications-switch'),
                            value:
                                NotificationPreference.supportedOnThisDevice &&
                                alertsOn,
                            onChanged:
                                NotificationPreference.supportedOnThisDevice
                                ? NotificationPreference.set
                                : null,
                            activeTrackColor: AdaptivePalette.blue,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 27),
                Text('GENERAL', style: _sectionLabel(color: subtle)),
                const SizedBox(height: 11),
                Container(
                  decoration: _cardDecoration(surface: surface, border: border),
                  child: Column(
                    children: [
                      _SettingsRow(
                        itemKey: 'settings-about',
                        icon: Icons.info_outline_rounded,
                        label: 'About App',
                        subtitle: 'Campus Safety Reporter',
                        foreground: foreground,
                        muted: subtle,
                        accent: accent,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const _AboutPage(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The account card at the top of Profile. Tapping it opens the Account page.
/// It listens to Supabase Auth, so a new name or photo shows straight away.
class _AccountCard extends StatelessWidget {
  const _AccountCard();

  @override
  Widget build(BuildContext context) {
    // The demo app and widget tests run without Supabase: show the
    // placeholder account and do not touch Supabase at all.
    if (!LiveMode.of(context)) {
      return _card(
        context,
        displayName: 'Student account',
        userEmail: 'No email linked',
        avatarPath: null,
        live: false,
      );
    }
    final auth = Supabase.instance.client.auth;
    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      builder: (context, _) {
        final user = auth.currentUser;
        return _card(
          context,
          displayName: AccountService.displayNameOf(user) ?? 'Student Account',
          userEmail: user?.email ?? 'No email linked',
          avatarPath: AccountService.avatarPathOf(user),
          live: true,
        );
      },
    );
  }

  Widget _card(
    BuildContext context, {
    required String displayName,
    required String userEmail,
    required String? avatarPath,
    required bool live,
  }) {
    return Container(
      decoration: _cardDecoration(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('profile-open-account'),
          borderRadius: BorderRadius.circular(23),
          onTap: live
              ? () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const _AccountPage()),
                )
              : null,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _AvatarImage(path: avatarPath, radius: 29, iconSize: 30),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AdaptivePalette.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        userEmail,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: AdaptivePalette.muted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const _RoleTag(),
                    ],
                  ),
                ),
                if (live)
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AdaptivePalette.muted,
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Round profile photo, or the person icon when there is none.
class _AvatarImage extends StatefulWidget {
  const _AvatarImage({
    required this.path,
    required this.radius,
    required this.iconSize,
  });

  final String? path;
  final double radius;
  final double iconSize;

  @override
  State<_AvatarImage> createState() => _AvatarImageState();
}

class _AvatarImageState extends State<_AvatarImage> {
  // Signed links are valid for 1 hour; reuse them for 50 minutes.
  static final Map<String, (String, DateTime)> _links = {};

  String? _url;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _AvatarImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) _load();
  }

  Future<void> _load() async {
    final path = widget.path;
    _failed = false;
    if (path == null) {
      setState(() => _url = null);
      return;
    }
    final cached = _links[path];
    if (cached != null && DateTime.now().isBefore(cached.$2)) {
      setState(() => _url = cached.$1);
      return;
    }
    setState(() => _url = null);
    final url = await AccountService().avatarUrl(path);
    if (url != null) {
      _links[path] = (url, DateTime.now().add(const Duration(minutes: 50)));
    }
    if (mounted && widget.path == path) setState(() => _url = url);
  }

  @override
  Widget build(BuildContext context) {
    final url = _url;
    return CircleAvatar(
      radius: widget.radius,
      backgroundColor: AdaptivePalette.paleBlue,
      foregroundImage: url == null || _failed ? null : NetworkImage(url),
      onForegroundImageError: url == null || _failed
          ? null
          : (_, _) {
              if (mounted) setState(() => _failed = true);
            },
      child: Icon(
        Icons.person_outline_rounded,
        color: AdaptivePalette.navy,
        size: widget.iconSize,
      ),
    );
  }
}

/// Opened by tapping the account card on Profile: profile photo, name and
/// password for the logged-in student.
class _AccountPage extends StatefulWidget {
  const _AccountPage();

  @override
  State<_AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<_AccountPage> {
  final _account = AccountService();
  bool _photoBusy = false;

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _changePhoto(bool hasPhoto) async {
    if (_photoBusy) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AdaptivePalette.surface,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('avatar-take-photo'),
              leading: Icon(
                Icons.photo_camera_outlined,
                color: AdaptivePalette.navy,
              ),
              title: const Text('Take photo'),
              onTap: () => Navigator.of(sheetContext).pop('camera'),
            ),
            ListTile(
              key: const Key('avatar-choose-photo'),
              leading: Icon(
                Icons.photo_library_outlined,
                color: AdaptivePalette.navy,
              ),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.of(sheetContext).pop('gallery'),
            ),
            if (hasPhoto)
              ListTile(
                key: const Key('avatar-remove-photo'),
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: AdaptivePalette.muted,
                ),
                title: const Text('Remove photo'),
                onTap: () => Navigator.of(sheetContext).pop('remove'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    setState(() => _photoBusy = true);
    try {
      if (choice == 'remove') {
        await _account.removeAvatar();
        if (mounted) _toast('Profile photo removed');
        return;
      }
      final file = await ImagePicker().pickImage(
        source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
        preferredCameraDevice: CameraDevice.front,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      await _account.uploadAvatar(
        bytes,
        fileName: file.name,
        mimeType: file.mimeType,
      );
      if (mounted) _toast('Profile photo updated');
    } catch (error) {
      if (mounted) {
        _toast(
          error is AccountFormError
              ? error.message
              : 'Unable to update the photo. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;
    return Scaffold(
      key: const Key('account-v2-page'),
      backgroundColor: AdaptivePalette.background,
      appBar: AppBar(title: const Text('Account')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: StreamBuilder<AuthState>(
              stream: auth.onAuthStateChange,
              builder: (context, _) {
                final user = auth.currentUser;
                final name = AccountService.displayNameOf(user);
                final avatarPath = AccountService.avatarPathOf(user);
                return ListView(
                  key: const Key('account-v2-list'),
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
                  children: [
                    Center(
                      child: Semantics(
                        button: true,
                        label: 'Change profile photo',
                        child: InkWell(
                          key: const Key('account-change-photo'),
                          customBorder: const CircleBorder(),
                          onTap: _photoBusy
                              ? null
                              : () => _changePhoto(avatarPath != null),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              _AvatarImage(
                                path: avatarPath,
                                radius: 44,
                                iconSize: 44,
                              ),
                              if (_photoBusy)
                                const SizedBox(
                                  width: 30,
                                  height: 30,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                  ),
                                ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: AdaptivePalette.navy,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AdaptivePalette.background,
                                      width: 2,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.photo_camera_outlined,
                                    size: 15,
                                    color: AdaptivePalette.surface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      name ?? 'Student Account',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AdaptivePalette.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      user?.email ?? 'No email linked',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AdaptivePalette.muted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Center(child: _RoleTag()),
                    const SizedBox(height: 28),
                    Text('ACCOUNT', style: _sectionLabel()),
                    const SizedBox(height: 11),
                    Container(
                      decoration: _cardDecoration(),
                      child: Column(
                        children: [
                          _MenuRow(
                            itemKey: 'profile-change-photo',
                            icon: Icons.account_circle_outlined,
                            title: 'Profile Photo',
                            subtitle: avatarPath == null
                                ? 'Add a photo'
                                : 'Change or remove your photo',
                            onTap: () {
                              if (!_photoBusy) _changePhoto(avatarPath != null);
                            },
                          ),
                          const _MenuDivider(),
                          _MenuRow(
                            itemKey: 'profile-edit-name',
                            icon: Icons.badge_outlined,
                            title: 'Edit Name',
                            subtitle: name ?? 'Update your display name',
                            onTap: () async {
                              final saved = await Navigator.of(context).push(
                                MaterialPageRoute<bool>(
                                  builder: (_) => EditNameUiPage(
                                    initialName: name ?? '',
                                    onSave: _account.updateDisplayName,
                                  ),
                                ),
                              );
                              if (saved == true && mounted) {
                                _toast('Name updated');
                              }
                            },
                          ),
                          const _MenuDivider(),
                          _MenuRow(
                            itemKey: 'profile-change-password',
                            icon: Icons.lock_outline_rounded,
                            title: 'Change Password',
                            subtitle: 'Update your account password',
                            onTap: () async {
                              final saved = await Navigator.of(context).push(
                                MaterialPageRoute<bool>(
                                  builder: (_) => ChangePasswordUiPage(
                                    onSave: _account.changePassword,
                                  ),
                                ),
                              );
                              if (saved == true && mounted) {
                                _toast('Password changed');
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleTag extends StatelessWidget {
  const _RoleTag();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: AdaptivePalette.paleBlue,
      borderRadius: BorderRadius.circular(9),
    ),
    child: Text(
      'STUDENT',
      style: TextStyle(
        color: AdaptivePalette.navy,
        fontWeight: FontWeight.w800,
        letterSpacing: .5,
        fontSize: 9.5,
      ),
    ),
  );
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.itemKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String itemKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      key: Key(itemKey),
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 17),
        child: Row(
          children: [
            Icon(icon, color: AdaptivePalette.navy, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: AdaptivePalette.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: AdaptivePalette.muted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: AdaptivePalette.muted,
              size: 20,
            ),
          ],
        ),
      ),
    ),
  );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    this.itemKey,
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.foreground,
    required this.muted,
    required this.accent,
    this.onTap,
  });

  final String? itemKey;
  final IconData icon;
  final String label;
  final String subtitle;
  final Color foreground;
  final Color muted;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      key: itemKey == null ? null : Key(itemKey!),
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 18),
        child: Row(
          children: [
            Icon(icon, size: 22, color: accent),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: foreground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: TextStyle(color: muted, fontSize: 11.5),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              Icon(Icons.chevron_right_rounded, color: muted, size: 20),
          ],
        ),
      ),
    ),
  );
}

class _MenuDivider extends StatelessWidget {
  const _MenuDivider();

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 17),
    child: Divider(height: 1, color: AdaptivePalette.border),
  );
}

class _PreviewLabel extends StatelessWidget {
  const _PreviewLabel();

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AdaptivePalette.paleBlue,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Text(
        'DEMO',
        style: TextStyle(
          fontSize: 9,
          letterSpacing: .8,
          fontWeight: FontWeight.w900,
          color: AdaptivePalette.navy,
        ),
      ),
    ),
  );
}

class _HelpPage extends StatelessWidget {
  const _HelpPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    key: const Key('help-v2-page'),
    backgroundColor: AdaptivePalette.background,
    appBar: AppBar(title: const Text('Help & Support')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: ListView(
            key: const Key('help-v2-list'),
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
            children: [
              Text(
                'A quick guide to reporting and tracking campus safety issues.',
                style: TextStyle(
                  color: AdaptivePalette.muted,
                  fontSize: 13.5,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 26),
              Text('SAFETY GUIDANCE', style: _sectionLabel()),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(19),
                decoration: BoxDecoration(
                  color: AdaptivePalette.warningBg,
                  border: Border.all(color: AdaptivePalette.warningBorder),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: AdaptivePalette.warningFg,
                      size: 23,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Urgent situations',
                            style: TextStyle(
                              color: AdaptivePalette.ink,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'For an urgent danger, contact campus security or local emergency services directly. Do not rely on this app for immediate assistance.',
                            style: TextStyle(
                              color: AdaptivePalette.ink,
                              fontSize: 12.5,
                              height: 1.55,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 27),
              Text('HOW TO USE THE APP', style: _sectionLabel()),
              const SizedBox(height: 12),
              const _HelpStepCard(
                step: '01',
                icon: Icons.campaign_outlined,
                title: 'Report an issue',
                description: 'Tap Report an Issue, choose a category, describe the problem, and select a Campus Area. Add a Specific Location if needed.',
              ),
              const SizedBox(height: 11),
              const _HelpStepCard(
                step: '02',
                icon: Icons.add_location_alt_outlined,
                title: 'Add location and media',
                description: 'Tap Use GPS or Choose on map. Use Camera or Gallery to add up to 3 photos and 1 video. Tap Review report, then Submit report.',
              ),
              const SizedBox(height: 11),
              const _HelpStepCard(
                step: '03',
                icon: Icons.description_outlined,
                title: 'Track your reports',
                description: 'Open My Reports to view your submissions. Search by Report ID or issue, then check the details and status: Pending, In Progress, or Resolved.',
              ),
              const SizedBox(height: 11),
              const _HelpStepCard(
                step: '04',
                icon: Icons.groups_2_outlined,
                title: 'Browse campus reports',
                description: 'Tap Campus to open Campus reports. Browse issues, filter by category, and tap I also noticed if you have experienced the same problem.',
              ),
              const SizedBox(height: 11),
              const _HelpStepCard(
                step: '05',
                icon: Icons.chat_bubble_outline_rounded,
                title: 'Comment and react',
                description: 'Tap Comments to share information. Use Post comment to add a comment, mark other comments as Helpful, and read Campus Safety Team replies.',
              ),
              const SizedBox(height: 11),
              const _HelpStepCard(
                step: '06',
                icon: Icons.notifications_none_rounded,
                title: 'Check notifications',
                description: 'Open Notifications to see updates about your reports. Filter by All or Unread and mark notifications as read.',
              ),
              const SizedBox(height: 11),
              const _HelpStepCard(
                step: '07',
                icon: Icons.wifi_off_rounded,
                title: 'Use offline mode',
                description: 'On Android, view previously cached reports and notifications without internet. New reports are saved as drafts and sent when the connection returns.',
              ),
              const SizedBox(height: 11),
              const _HelpStepCard(
                step: '08',
                icon: Icons.manage_accounts_outlined,
                title: 'Manage your account',
                description: 'In Profile, tap your account card (or open Settings, then Account) to change your profile photo, Edit Name or Change Password.',
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _AboutPage extends StatelessWidget {
  const _AboutPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    key: const Key('about-v2-page'),
    backgroundColor: AdaptivePalette.background,
    appBar: AppBar(title: const Text('About App')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: ListView(
            key: const Key('about-v2-list'),
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: _cardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AdaptivePalette.paleBlue,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        Icons.shield_outlined,
                        size: 28,
                        color: AdaptivePalette.navy,
                      ),
                    ),
                    const SizedBox(height: 17),
                    Text(
                      'Campus Safety Reporter',
                      style: TextStyle(
                        color: AdaptivePalette.ink,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      'A mobile application for reporting campus safety issues and tracking their status.',
                      style: TextStyle(
                        color: AdaptivePalette.muted,
                        fontSize: 13.5,
                        height: 1.55,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Divider(height: 1, color: AdaptivePalette.border),
                    const _AboutMetaRow(label: 'Version', value: '1.0.0'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _HelpStepCard extends StatelessWidget {
  const _HelpStepCard({
    required this.step,
    required this.icon,
    required this.title,
    required this.description,
  });

  final String step;
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: _cardDecoration(),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: AdaptivePalette.paleBlue,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: AdaptivePalette.navy, size: 23),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'STEP $step',
                style: TextStyle(
                  color: AdaptivePalette.muted,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                  fontSize: 9,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                style: TextStyle(
                  color: AdaptivePalette.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                description,
                style: TextStyle(
                  color: AdaptivePalette.muted,
                  fontSize: 12.5,
                  height: 1.55,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _AboutMetaRow extends StatelessWidget {
  const _AboutMetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 17),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: AdaptivePalette.muted, fontSize: 13),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: AdaptivePalette.ink,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ],
    ),
  );
}

BoxDecoration _cardDecoration({Color? surface, Color? border}) => BoxDecoration(
  color: surface ?? AdaptivePalette.surface,
  border: Border.all(color: border ?? AdaptivePalette.border),
  borderRadius: BorderRadius.circular(23),
);

TextStyle _sectionLabel({Color? color}) => TextStyle(
  fontSize: 10,
  fontWeight: FontWeight.w800,
  letterSpacing: 1.5,
  color: color ?? AdaptivePalette.muted,
);