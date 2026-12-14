import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_input.dart';
import '../data/auth_failure.dart';
import 'auth_provider.dart';
import 'auth_widgets.dart';
import 'forgot_password_screen.dart';

class EmailAuthScreen extends StatefulWidget {
  // 0 = Log in, 1 = Create account
  final int initialTab;

  const EmailAuthScreen({super.key, this.initialTab = 0});

  @override
  State<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends State<EmailAuthScreen> {
  final _loginKey = GlobalKey<FormState>();
  final _registerKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  late int _tab = widget.initialTab;
  bool _obscure = true;
  bool _submitting = false;
  bool _googleRunning = false;
  String? _error;

  bool get _isLogin => _tab == 0;
  bool get _busy => _submitting || _googleRunning;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _switchTab(int index) {
    if (index == _tab) return;
    setState(() {
      _tab = index;
      _error = null;
      _obscure = true;
      _password.clear();
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    final form = (_isLogin ? _loginKey : _registerKey).currentState;
    if (form == null || !form.validate()) return;

    final auth = context.read<AuthProvider>();
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });

    final failure = _isLogin
        ? await auth.signInWithEmail(_email.text, _password.text)
        : await auth.register(
            email: _email.text,
            password: _password.text,
            name: _name.text,
          );
    if (!mounted) return;

    if (failure == null) {
      TextInput.finishAutofillContext();
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _submitting = false;
      _error = failure.message;
    });
  }

  Future<void> _google() async {
    if (_busy) return;

    final auth = context.read<AuthProvider>();
    FocusScope.of(context).unfocus();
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

  void _openForgotPassword() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ForgotPasswordScreen(initialEmail: _email.text.trim()),
      ),
    );
  }

  Widget _nameField(AppColors c) {
    return TextFormField(
      controller: _name,
      enabled: !_busy,
      textInputAction: TextInputAction.next,
      textCapitalization: TextCapitalization.words,
      autofillHints: const [AutofillHints.name],
      style: TextStyle(color: c.ink, fontSize: 16),
      decoration: appInputDecoration(context, hint: 'Your name').copyWith(
        prefixIcon: Icon(Icons.person_outline, size: 20, color: c.subtle),
      ),
      validator: (v) => (v ?? '').trim().isEmpty ? 'Enter your name' : null,
      onFieldSubmitted: (_) => _emailFocus.requestFocus(),
    );
  }

  Widget _emailField(AppColors c) {
    return TextFormField(
      controller: _email,
      focusNode: _emailFocus,
      enabled: !_busy,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.email],
      autocorrect: false,
      enableSuggestions: false,
      style: TextStyle(color: c.ink, fontSize: 16),
      decoration: appInputDecoration(context, hint: 'you@example.com').copyWith(
        prefixIcon: Icon(Icons.mail_outline, size: 20, color: c.subtle),
      ),
      validator: validateEmail,
      onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
    );
  }

  Widget _passwordField(AppColors c) {
    return TextFormField(
      controller: _password,
      focusNode: _passwordFocus,
      enabled: !_busy,
      obscureText: _obscure,
      textInputAction: TextInputAction.done,
      autofillHints: [
        _isLogin ? AutofillHints.password : AutofillHints.newPassword,
      ],
      autocorrect: false,
      enableSuggestions: false,
      style: TextStyle(color: c.ink, fontSize: 16),
      decoration:
          appInputDecoration(
            context,
            hint: _isLogin ? 'Your password' : 'At least 6 characters',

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
          ).copyWith(
            prefixIcon: Icon(Icons.lock_outline, size: 20, color: c.subtle),
          ),

      validator: (v) {
        final value = v ?? '';
        if (value.isEmpty) {
          return _isLogin ? 'Enter your password' : 'Enter a password';
        }
        if (!_isLogin && value.length < 6) return 'Use at least 6 characters';
        return null;
      },
      onFieldSubmitted: (_) => _submit(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: c.bg,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: LayoutBuilder(
                builder: (context, box) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Stack(
                      children: [
                        TileStrip(width: box.maxWidth),
                        Positioned(
                          left: 8,
                          top: 8,
                          child: Material(
                            color: c.surface,
                            shape: CircleBorder(
                              side: BorderSide(color: c.border),
                            ),
                            child: IconButton(
                              tooltip: 'Back',
                              icon: Icon(Icons.arrow_back, color: c.ink),
                              onPressed: _busy
                                  ? null
                                  : () => Navigator.of(context).pop(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AuthHeading(
                              title: _isLogin
                                  ? 'Welcome back'
                                  : 'Create your account',
                              subtitle: _isLogin
                                  ? 'Sign in to continue.'
                                  : 'Save your cart, orders and addresses.',
                            ),
                            AuthTabSwitch(
                              labels: const ['Log in', 'Create account'],
                              index: _tab,
                              enabled: !_busy,
                              onChanged: _switchTab,
                            ),
                            const SizedBox(height: 20),
                            AutofillGroup(
                              child: _isLogin
                                  ? Form(
                                      key: _loginKey,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          const FieldLabel('Email'),
                                          _emailField(c),
                                          const SizedBox(height: 16),
                                          const FieldLabel('Password'),
                                          _passwordField(c),
                                        ],
                                      ),
                                    )
                                  : Form(
                                      key: _registerKey,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          const FieldLabel('Full name'),
                                          _nameField(c),
                                          const SizedBox(height: 16),
                                          const FieldLabel('Email'),
                                          _emailField(c),
                                          const SizedBox(height: 16),
                                          const FieldLabel('Password'),
                                          _passwordField(c),
                                        ],
                                      ),
                                    ),
                            ),
                            if (_isLogin)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: _busy ? null : _openForgotPassword,
                                  style: TextButton.styleFrom(
                                    foregroundColor: c.accentFg,
                                    minimumSize: const Size(48, 48),
                                    textStyle: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  child: const Text('Forgot password?'),
                                ),
                              ),
                            AuthErrorBox(message: _error),
                            const SizedBox(height: 8),
                            AuthSubmitButton(
                              label: _isLogin ? 'Log in' : 'Create account',
                              busyLabel: _isLogin
                                  ? 'Signing in...'
                                  : 'Creating account...',
                              busy: _submitting,
                              showArrow: true,
                              onPressed: _googleRunning ? null : _submit,
                            ),
                            if (!_isLogin) ...[
                              const SizedBox(height: 12),
                              Text(
                                'We will email you a link to confirm your address.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  color: c.faint,
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            const AuthOrDivider(),
                            const SizedBox(height: 20),
                            GoogleButton(
                              onPressed: _submitting ? null : _google,
                              busy: _googleRunning,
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
        ),
      ),
    );
  }
}
