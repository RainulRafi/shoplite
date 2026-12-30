import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_info.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_input.dart';
import '../../auth/data/auth_failure.dart';
import '../../auth/presentation/auth_owner.dart';
import '../../auth/presentation/auth_provider.dart';
import '../data/account_data_repository.dart';
import 'settings_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _busyWith;

  bool get _busy => _busyWith != null;

  Future<bool> _confirm({
    required String title,
    required String body,
    required String action,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) {
            final c = dialogContext.colors;
            return AlertDialog(
              backgroundColor: c.surface,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: c.border),
              ),
              title: Text(
                title,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              content: Text(
                body,
                style: TextStyle(fontSize: 14, height: 1.45, color: c.muted),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      color: c.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: Text(
                    action,
                    style: TextStyle(
                      color: c.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            );
          },
        ) ??
        false;
  }

  Future<void> _deleteData(String owner) async {
    final confirmed = await _confirm(
      title: 'Delete my data?',
      body:
          'This removes your cart, addresses, wishlist, orders and profile '
          'changes from your account, and your reviews and history from this '
          'phone, then signs you out. It cannot be undone. Your sign-in account '
          'stays, so you can sign in again with an empty profile.',
      action: 'Delete my data',
    );
    if (!confirmed || !mounted) return;

    final repo = context.read<AccountDataRepository>();
    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _busyWith = 'data');
    try {
      await repo.eraseOwner(owner);
      await auth.signOut();
      navigator.pop();
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('Your data was deleted and you were signed out.'),
          ),
        );
    } on Exception catch (e) {
      if (kDebugMode) debugPrint('Could not delete the data: $e');
      if (mounted) setState(() => _busyWith = null);
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('Could not delete your data. Nothing was changed.'),
          ),
        );
    }
  }

  Future<AuthFailure?> _confirmIdentity(AuthProvider auth) async {
    if (auth.usesPassword) {
      final password = await showDialog<String>(
        context: context,
        builder: (_) => const _PasswordDialog(),
      );
      if (password == null) {
        return const AuthFailure(AuthFailureType.cancelled, 'Cancelled');
      }
      return auth.reauthenticateWithPassword(password);
    }
    if (auth.usesGoogle) return auth.reauthenticateWithGoogle();
    return null;
  }

  Future<void> _deleteAccount(String owner) async {
    final confirmed = await _confirm(
      title: 'Delete my account?',
      body:
          'This permanently deletes your account and everything saved with it: '
          'your cart, addresses, wishlist, orders, reviews and history. You '
          'will be signed out and cannot sign in with this account again. It '
          'cannot be undone.',
      action: 'Delete my account',
    );
    if (!confirmed || !mounted) return;

    final repo = context.read<AccountDataRepository>();
    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    void say(String text) => messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));

    setState(() => _busyWith = 'account');

    final check = await _confirmIdentity(auth);
    if (!mounted) return;
    if (check != null) {
      setState(() => _busyWith = null);
      if (check.type != AuthFailureType.cancelled) say(check.message);
      return;
    }

    try {
      await repo.eraseOwner(owner);
    } on Exception catch (e) {
      if (kDebugMode) debugPrint('Could not delete the data: $e');
      if (mounted) setState(() => _busyWith = null);
      say('Could not delete your account. Nothing was changed.');
      return;
    }

    final failure = await auth.deleteAccount();
    if (failure != null) {
      if (mounted) setState(() => _busyWith = null);
      say(
        'Your data was deleted, but the account was not. Please try again. '
        '${failure.message}',
      );
      return;
    }

    navigator.pop();
    say('Your account and all its data were deleted.');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final settings = context.watch<SettingsProvider>();
    final owner = context.watch<AuthProvider>().userOwner;

    Widget tile(String label, ThemeMode mode) => _ThemeTile(
      label: label,
      mode: mode,
      selected: settings.themeMode == mode,
      onTap: () => context.read<SettingsProvider>().setThemeMode(mode),
    );

    OutlinedButton dangerButton({
      required String label,
      required VoidCallback? onPressed,
    }) {
      return OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: c.danger,
          side: BorderSide(color: c.border),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
        child: Text(label),
      );
    }

    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: c.bg,
        appBar: AppBar(
          backgroundColor: c.bg,
          elevation: 0,
          scrolledUnderElevation: 0,
          iconTheme: IconThemeData(color: c.ink),
          centerTitle: false,
          title: Text(
            'Settings',
            style: TextStyle(
              color: c.ink,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            const _SectionLabel('APPEARANCE'),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                tile('Light', ThemeMode.light),
                const SizedBox(width: 10),
                tile('Dark', ThemeMode.dark),
                const SizedBox(width: 10),
                tile('System', ThemeMode.system),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              "System follows your phone's light or dark setting.",
              style: TextStyle(fontSize: 13, height: 1.4, color: c.faint),
            ),

            if (owner != null) ...[
              const SizedBox(height: 32),
              const _SectionLabel('YOUR DATA'),
              const SizedBox(height: 12),
              _Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your cart, addresses, wishlist and orders are saved with '
                      'your account. You can delete the data, or the whole '
                      'account, at any time.',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: c.muted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    dangerButton(
                      label: _busyWith == 'data'
                          ? 'Deleting...'
                          : 'Delete my data',
                      onPressed: _busy ? null : () => _deleteData(owner),
                    ),
                    const SizedBox(height: 10),
                    dangerButton(
                      label: _busyWith == 'account'
                          ? 'Deleting...'
                          : 'Delete my account',
                      onPressed: _busy ? null : () => _deleteAccount(owner),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 32),
            const _SectionLabel('ABOUT'),
            const SizedBox(height: 12),
            _Card(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      AppInfo.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                  ),
                  Text(
                    'Version ${AppInfo.version}',
                    style: TextStyle(fontSize: 14, color: c.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog();

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _controller = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_controller.text.isEmpty) return;
    Navigator.pop(context, _controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return AlertDialog(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: c.border),
      ),
      title: Text(
        'Confirm it is you',
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: c.ink,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enter your password to delete your account.',
            style: TextStyle(fontSize: 14, height: 1.45, color: c.muted),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            autofocus: true,
            obscureText: _obscure,
            autocorrect: false,
            enableSuggestions: false,
            style: TextStyle(color: c.ink, fontSize: 16),
            decoration: appInputDecoration(
              context,
              hint: 'Your password',
              suffix: TextButton(
                onPressed: () => setState(() => _obscure = !_obscure),
                style: TextButton.styleFrom(
                  foregroundColor: c.accentFg,
                  minimumSize: const Size(56, 48),
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                child: Text(_obscure ? 'Show' : 'Hide'),
              ),
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: TextStyle(color: c.muted, fontWeight: FontWeight.w600),
          ),
        ),
        TextButton(
          onPressed: _submit,
          child: Text(
            'Continue',
            style: TextStyle(color: c.danger, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.5,
        color: context.colors.faint,
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }
}

class _ThemeTile extends StatelessWidget {
  final String label;
  final ThemeMode mode;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeTile({
    required this.label,
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  Widget _preview() {
    switch (mode) {
      case ThemeMode.light:
        return const _MiniScreen(AppColors.light);
      case ThemeMode.dark:
        return const _MiniScreen(AppColors.dark);
      case ThemeMode.system:
        return const Row(
          children: [
            Expanded(child: _MiniScreen(AppColors.light)),
            Expanded(child: _MiniScreen(AppColors.dark)),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: '$label theme',
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(
                color: selected ? c.accentFg : c.border,
                width: selected ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    height: 64,
                    width: double.infinity,
                    child: _preview(),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniScreen extends StatelessWidget {
  final AppColors palette;

  const _MiniScreen(this.palette);

  Widget _bar(Color color, double height) => Container(
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(3),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = palette;

    return Container(
      color: p.bg,
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FractionallySizedBox(widthFactor: 0.6, child: _bar(p.ink, 6)),
          const SizedBox(height: 5),
          FractionallySizedBox(widthFactor: 1, child: _bar(p.muted, 4)),
          const SizedBox(height: 3),
          FractionallySizedBox(widthFactor: 0.8, child: _bar(p.muted, 4)),
          const Spacer(),
          FractionallySizedBox(widthFactor: 0.5, child: _bar(p.accent, 10)),
        ],
      ),
    );
  }
}
