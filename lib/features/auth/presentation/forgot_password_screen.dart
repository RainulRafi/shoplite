import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_input.dart';
import 'auth_provider.dart';
import 'auth_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String initialEmail;

  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email = TextEditingController(
    text: widget.initialEmail,
  );

  bool _submitting = false;
  bool _sent = false;
  String _sentTo = '';
  String? _error;

  @override
  void dispose() {
    _email.dispose();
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

    final failure = await auth.sendPasswordReset(_email.text);
    if (!mounted) return;

    setState(() {
      _submitting = false;
      if (failure == null) {
        _sent = true;
        _sentTo = _email.text.trim();
      } else {
        _error = failure.message;
      }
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
          title: 'Reset your password',
          subtitle:
              'Enter the email you signed up with and we will send a link to '
              'choose a new password.',
        ),

        if (_sent) ...[
          Semantics(
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: c.surface,
                border: Border.all(color: c.border),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'If there is an account for $_sentTo, a link to reset the '
                'password is on its way. Check your spam folder too.',
                style: TextStyle(fontSize: 14, height: 1.45, color: c.ink),
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            style: FilledButton.styleFrom(
              backgroundColor: c.accent,
              foregroundColor: c.onAccent,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            child: const Text('Back to sign in'),
          ),
        ] else ...[
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const FieldLabel('Email'),
                TextFormField(
                  controller: _email,
                  enabled: !_submitting,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  enableSuggestions: false,
                  style: TextStyle(color: c.ink, fontSize: 16),
                  decoration: appInputDecoration(
                    context,
                    hint: 'you@example.com',
                  ),
                  validator: validateEmail,
                  onFieldSubmitted: (_) => _submit(),
                ),
              ],
            ),
          ),
          AuthErrorBox(message: _error),
          const SizedBox(height: 8),
          AuthSubmitButton(
            label: 'Send reset link',
            busyLabel: 'Sending...',
            busy: _submitting,
            onPressed: _submit,
          ),
        ],
      ],
    );
  }
}
