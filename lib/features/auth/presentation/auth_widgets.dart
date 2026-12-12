import 'package:flutter/material.dart';

import '../../../core/config/app_info.dart';
import '../../../core/theme/app_colors.dart';

final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validateEmail(String? value) {
  final email = (value ?? '').trim();
  if (email.isEmpty) return 'Enter your email';
  if (!_emailPattern.hasMatch(email)) return 'Enter a valid email address';
  return null;
}

class AuthPage extends StatelessWidget {
  final bool busy;
  final IconData closeIcon;
  final String closeTooltip;

  final bool? closeResult;
  final List<Widget> children;

  const AuthPage({
    super.key,
    required this.busy,
    required this.children,
    this.closeIcon = Icons.close,
    this.closeTooltip = 'Close',
    this.closeResult,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return PopScope(
      canPop: !busy,
      child: Scaffold(
        backgroundColor: c.bg,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: closeTooltip,
                        icon: Icon(closeIcon, color: c.ink),
                        onPressed: busy
                            ? null
                            : () => Navigator.of(context).pop(closeResult),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        ExcludeSemantics(
                          child: Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: c.accent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'S',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: c.onAccent,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          AppInfo.name,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 36),
                    ...children,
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

class AuthHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const AuthHeading({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 30,
              height: 1.15,
              fontWeight: FontWeight.w800,
              color: c.ink,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: TextStyle(fontSize: 15, height: 1.4, color: c.muted),
        ),
        const SizedBox(height: 28),
      ],
    );
  }
}

class AuthErrorBox extends StatelessWidget {
  final String? message;

  const AuthErrorBox({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SizedBox(
      width: double.infinity,
      child: message == null
          ? const SizedBox(height: 20)
          : Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 4),
              child: Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: c.danger),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    message!,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: c.danger,
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class AuthSubmitButton extends StatelessWidget {
  final String label;
  final String busyLabel;
  final bool busy;
  final VoidCallback onPressed;

  const AuthSubmitButton({
    super.key,
    required this.label,
    required this.busyLabel,
    required this.busy,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        disabledBackgroundColor: c.accent,
        disabledForegroundColor: c.onAccent,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
      child: busy
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: c.onAccent,
                  ),
                ),
                const SizedBox(width: 12),
                Text(busyLabel),
              ],
            )
          : Text(label),
    );
  }
}
