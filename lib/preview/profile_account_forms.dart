import 'package:flutter/material.dart';

import '../features/account/account_service.dart' show AccountFormError;
import 'preview_theme.dart';

// UI-only form pages. Keep all original Profile and Help & Support styling.
// The Supabase Auth callbacks are passed in by the caller (onSave).
String _errorText(Object error, String fallback) =>
    error is AccountFormError ? error.message : fallback;

typedef SaveDisplayName = Future<void> Function(String name);
typedef SaveAccountPassword = Future<void> Function(
  String currentPassword,
  String newPassword,
);

class EditNameUiPage extends StatefulWidget {
  const EditNameUiPage({
    super.key,
    required this.initialName,
    this.onSave,
  });

  final String initialName;
  final SaveDisplayName? onSave;

  @override
  State<EditNameUiPage> createState() => _EditNameUiPageState();
}

class _EditNameUiPageState extends State<EditNameUiPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || widget.onSave == null || !_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await widget.onSave!(_name.text.trim());
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_errorText(error, 'Unable to update your name. Please try again.')),
      ));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _AccountFormScaffold(
    pageKey: 'edit-name-page',
    title: 'Edit Name',
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('DISPLAY NAME', style: _formLabel()),
          const SizedBox(height: 11),
          TextFormField(
            key: const Key('edit-name-input'),
            controller: _name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            maxLength: 60,
            decoration: const InputDecoration(hintText: 'Enter your name'),
            validator: (value) {
              final name = (value ?? '').trim();
              if (name.isEmpty) return 'Enter your name';
              if (name.length < 2) return 'Name must contain at least 2 characters';
              return null;
            },
            onFieldSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 18),
          _SaveButton(
            key: const Key('edit-name-save'),
            title: 'Save changes',
            loading: _busy,
            enabled: widget.onSave != null,
            onPressed: _save,
          ),
          if (widget.onSave == null) const _WiringNote(),
        ],
      ),
    ),
  );
}

class ChangePasswordUiPage extends StatefulWidget {
  const ChangePasswordUiPage({super.key, this.onSave});

  final SaveAccountPassword? onSave;

  @override
  State<ChangePasswordUiPage> createState() => _ChangePasswordUiPageState();
}

class _ChangePasswordUiPageState extends State<ChangePasswordUiPage> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirm = TextEditingController();
  bool _showCurrent = false;
  bool _showNew = false;
  bool _showConfirm = false;
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _newPassword.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || widget.onSave == null || !_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      // The caller must verify the current password / reauthenticate securely
      // before calling Supabase Auth's password update API.
      await widget.onSave!(_current.text, _newPassword.text);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_errorText(error, 'Unable to change your password. Please try again.')),
      ));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _passwordField({
    required Key key,
    required String label,
    required TextEditingController controller,
    required bool visible,
    required VoidCallback toggle,
    required String? Function(String?) validator,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: _formLabel()),
      const SizedBox(height: 11),
      TextFormField(
        key: key,
        controller: controller,
        obscureText: !visible,
        enableSuggestions: false,
        autocorrect: false,
        decoration: InputDecoration(
          hintText: label == 'NEW PASSWORD' ? 'At least 6 characters' : 'Enter password',
          suffixIcon: IconButton(
            tooltip: visible ? 'Hide password' : 'Show password',
            onPressed: toggle,
            icon: Icon(visible
                ? Icons.visibility_outlined : Icons.visibility_off_outlined,
              color: AdaptivePalette.muted),
          ),
        ),
        validator: validator,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => _AccountFormScaffold(
    pageKey: 'change-password-page',
    title: 'Change Password',
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _passwordField(
            key: const Key('password-current'),
            label: 'CURRENT PASSWORD',
            controller: _current,
            visible: _showCurrent,
            toggle: () => setState(() => _showCurrent = !_showCurrent),
            validator: (v) => (v ?? '').isEmpty ? 'Enter current password' : null,
          ),
          const SizedBox(height: 22),
          _passwordField(
            key: const Key('password-new'),
            label: 'NEW PASSWORD',
            controller: _newPassword,
            visible: _showNew,
            toggle: () => setState(() => _showNew = !_showNew),
            validator: (v) => (v ?? '').length < 6
                ? 'Password must be at least 6 characters' : null,
          ),
          const SizedBox(height: 22),
          _passwordField(
            key: const Key('password-confirm'),
            label: 'CONFIRM NEW PASSWORD',
            controller: _confirm,
            visible: _showConfirm,
            toggle: () => setState(() => _showConfirm = !_showConfirm),
            validator: (v) => v != _newPassword.text
                ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: 26),
          _SaveButton(
            key: const Key('password-save'),
            title: 'Change password',
            loading: _busy,
            enabled: widget.onSave != null,
            onPressed: _save,
          ),
          if (widget.onSave == null) const _WiringNote(),
        ],
      ),
    ),
  );
}

class _AccountFormScaffold extends StatelessWidget {
  const _AccountFormScaffold({
    required this.pageKey,
    required this.title,
    required this.child,
  });

  final String pageKey;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    key: Key(pageKey),
    backgroundColor: AdaptivePalette.background,
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AdaptivePalette.surface,
                  border: Border.all(color: AdaptivePalette.border),
                  borderRadius: BorderRadius.circular(23),
                ),
                padding: const EdgeInsets.all(20),
                child: child,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

TextStyle _formLabel() => TextStyle(
  fontSize: 10,
  fontWeight: FontWeight.w800,
  letterSpacing: 1.5,
  color: AdaptivePalette.muted,
);

class _SaveButton extends StatelessWidget {
  const _SaveButton({
    super.key,
    required this.title,
    required this.loading,
    required this.enabled,
    required this.onPressed,
  });

  final String title;
  final bool loading;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: !enabled || loading ? null : onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: AdaptivePalette.navy,
      foregroundColor: AdaptivePalette.surface,
      padding: const EdgeInsets.symmetric(vertical: 17),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
    ),
    child: loading
        ? const SizedBox(height: 18, width: 18,
            child: CircularProgressIndicator(strokeWidth: 2))
        : Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
  );
}

class _WiringNote extends StatelessWidget {
  const _WiringNote();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Text(
      'Account changes are not connected yet.',
      style: TextStyle(fontSize: 12, color: AdaptivePalette.muted),
      textAlign: TextAlign.center,
    ),
  );
}
