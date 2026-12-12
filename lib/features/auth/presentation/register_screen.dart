import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_input.dart';
import 'auth_provider.dart';
import 'auth_widgets.dart';

// ============================================
// নতুন account খোলার screen। সফল হলে true নিয়ে বন্ধ হয় (Login screen সেটা দেখে নিজেও
// true নিয়ে বন্ধ হয়)। account তৈরির পর Firebase email যাচাইয়ের চিঠি পাঠায়।
// ============================================
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _obscure = true;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });

    final failure = await auth.register(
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

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return AuthPage(
      busy: _submitting,
      closeIcon: Icons.arrow_back,
      closeTooltip: 'Back',
      children: [
        const AuthHeading(
          title: 'Create your account',
          subtitle: 'Save your cart, orders and addresses.',
        ),

        AutofillGroup(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const FieldLabel('Full name'),
                TextFormField(
                  controller: _name,
                  enabled: !_submitting,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  style: TextStyle(color: c.ink, fontSize: 16),
                  decoration: appInputDecoration(context, hint: 'Your name'),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Enter your name' : null,
                  onFieldSubmitted: (_) => _emailFocus.requestFocus(),
                ),
                const SizedBox(height: 18),

                const FieldLabel('Email'),
                TextFormField(
                  controller: _email,
                  focusNode: _emailFocus,
                  enabled: !_submitting,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  enableSuggestions: false,
                  style: TextStyle(color: c.ink, fontSize: 16),
                  decoration: appInputDecoration(
                    context,
                    hint: 'you@example.com',
                  ),
                  validator: validateEmail,
                  onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                ),
                const SizedBox(height: 18),

                const FieldLabel('Password'),
                TextFormField(
                  controller: _password,
                  focusNode: _passwordFocus,
                  enabled: !_submitting,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.newPassword],
                  autocorrect: false,
                  enableSuggestions: false,
                  style: TextStyle(color: c.ink, fontSize: 16),
                  decoration: appInputDecoration(
                    context,
                    hint: 'At least 6 characters',
                    suffix: IconButton(
                      tooltip: _obscure ? 'Show password' : 'Hide password',
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: c.subtle,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),

                  validator: (v) {
                    final value = v ?? '';
                    if (value.isEmpty) return 'Enter a password';
                    if (value.length < 6) return 'Use at least 6 characters';
                    return null;
                  },
                  onFieldSubmitted: (_) => _submit(),
                ),
              ],
            ),
          ),
        ),

        AuthErrorBox(message: _error),
        const SizedBox(height: 8),

        AuthSubmitButton(
          label: 'Create account',
          busyLabel: 'Creating account...',
          busy: _submitting,
          onPressed: _submit,
        ),
        const SizedBox(height: 12),
        Text(
          'We will email you a link to confirm your address.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, height: 1.4, color: c.faint),
        ),
        const SizedBox(height: 8),

        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            foregroundColor: c.accentFg,
            minimumSize: const Size.fromHeight(48),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          child: const Text('I already have an account'),
        ),
      ],
    );
  }
}
