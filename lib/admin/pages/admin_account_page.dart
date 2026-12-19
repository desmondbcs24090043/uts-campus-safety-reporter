import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../widgets/status_chip.dart';

/// Staff "My account": who is signed in, their access and when they last
/// signed in, plus Sign out. Workspace options (theme, About) live in
/// [AdminSettingsPage].
class AdminAccountPage extends StatelessWidget {
  const AdminAccountPage({super.key, this.user, this.onSignOut});

  /// The signed-in staff user. Defaults to the current Supabase user; tests
  /// pass their own.
  final User? user;

  /// Defaults to signing out of Supabase.
  final Future<void> Function()? onSignOut;

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'You will need to sign in again to use the staff workspace.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    // Back to the workspace first, so the sign-in screen is not hidden
    // behind this page.
    Navigator.of(context).popUntil((route) => route.isFirst);
    await (onSignOut ?? Supabase.instance.client.auth.signOut)();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final account = user ?? Supabase.instance.client.auth.currentUser;
    final email = account?.email ?? 'Not available';
    final lastSignIn = DateTime.tryParse(account?.lastSignInAt ?? '');

    Widget field(String label, Widget value) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 7),
          value,
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('My account')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('My account', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  'The staff account you are signed in with.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: scheme.primaryContainer,
                              child: Icon(
                                Icons.person_outline_rounded,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                'Campus Safety staff',
                                style: theme.textTheme.titleLarge,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        field(
                          'Signed-in email',
                          SelectableText(
                            email,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        field('Access', const Text('Campus safety staff')),
                        field(
                          'Last signed in',
                          Text(
                            lastSignIn == null
                                ? 'Not available'
                                : formatDateTime(lastSignIn),
                          ),
                        ),
                        const SizedBox(height: 4),
                        OutlinedButton.icon(
                          key: const Key('admin-account-sign-out'),
                          onPressed: () => _signOut(context),
                          icon: const Icon(Icons.logout_rounded),
                          label: const Text('Sign out'),
                        ),
                      ],
                    ),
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
