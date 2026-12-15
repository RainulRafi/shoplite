import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_info.dart';
import '../../../core/theme/app_colors.dart';
import '../../help/presentation/legal_documents.dart';
import '../../help/presentation/legal_screen.dart';
import '../data/auth_failure.dart';
import 'auth_provider.dart';
import 'auth_widgets.dart';
import 'email_auth_screen.dart';

class AuthLandingScreen extends StatefulWidget {
  final String? reason;

  const AuthLandingScreen({super.key, this.reason});

  @override
  State<AuthLandingScreen> createState() => _AuthLandingScreenState();
}

class _AuthLandingScreenState extends State<AuthLandingScreen> {
  bool _googleRunning = false;
  String? _error;

  Future<void> _google() async {
    if (_googleRunning) return;

    final auth = context.read<AuthProvider>();
    setState(() {
      _googleRunning = true;
      _error = null;
    });

    final failure = await auth.signInWithGoogle();
    if (!mounted) return;

    if (failure == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _googleRunning = false;

      if (failure.type != AuthFailureType.cancelled) _error = failure.message;
    });
  }

  Future<void> _email() async {
    final done = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const EmailAuthScreen()));
    if (done == true && mounted) Navigator.of(context).pop(true);
  }

  void _openLegal(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final linkStyle = TextButton.styleFrom(
      foregroundColor: c.accentFg,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
    );

    return PopScope(
      canPop: !_googleRunning,
      child: Scaffold(
        backgroundColor: c.bg,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
                            child: Row(
                              children: [
                                const BrandMark(size: 32),
                                const SizedBox(width: 10),
                                Text(
                                  AppInfo.name,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: c.ink,
                                  ),
                                ),
                                const Spacer(),
                                Material(
                                  color: c.surface,
                                  shape: CircleBorder(
                                    side: BorderSide(color: c.border),
                                  ),
                                  child: IconButton(
                                    tooltip: 'Close',
                                    icon: Icon(Icons.close, color: c.ink),
                                    onPressed: _googleRunning
                                        ? null
                                        : () =>
                                              Navigator.of(context).pop(false),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TileMosaic(width: box.maxWidth),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text.rich(
                                    TextSpan(
                                      style: TextStyle(
                                        fontSize: 32,
                                        height: 1.12,
                                        fontWeight: FontWeight.w800,
                                        color: c.ink,
                                      ),
                                      children: [
                                        const TextSpan(text: 'Shop what\nyou '),
                                        TextSpan(
                                          text: 'love.',
                                          style: TextStyle(color: c.highlight),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  widget.reason ??
                                      'Sign in to keep your orders, wishlist '
                                          'and addresses in one place.',
                                  style: TextStyle(
                                    fontSize: 15,
                                    height: 1.45,
                                    color: c.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                AuthErrorBox(message: _error),
                                const SizedBox(height: 8),
                                GoogleButton(
                                  onPressed: _google,
                                  busy: _googleRunning,
                                ),
                                const SizedBox(height: 12),
                                AuthSubmitButton(
                                  label: 'Continue with email',
                                  busyLabel: 'Please wait...',
                                  busy: false,
                                  showArrow: true,
                                  onPressed: _googleRunning ? null : _email,
                                ),
                                const SizedBox(height: 4),
                                TextButton(
                                  onPressed: _googleRunning
                                      ? null
                                      : () => Navigator.of(context).pop(false),
                                  style: TextButton.styleFrom(
                                    foregroundColor: c.accentFg,
                                    minimumSize: const Size.fromHeight(48),
                                    textStyle: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                  child: const Text('Continue browsing'),
                                ),
                                Text(
                                  'By continuing you agree to our',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: c.faint,
                                  ),
                                ),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    TextButton(
                                      style: linkStyle,
                                      onPressed: () => _openLegal(
                                        const LegalScreen(document: termsOfUse),
                                      ),
                                      child: const Text('Terms of use'),
                                    ),
                                    Text(
                                      'and',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: c.faint,
                                      ),
                                    ),
                                    TextButton(
                                      style: linkStyle,
                                      onPressed: () => _openLegal(
                                        const LegalScreen(
                                          document: privacyPolicy,
                                        ),
                                      ),
                                      child: const Text('Privacy policy'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
