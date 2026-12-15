import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'auth_landing_screen.dart';
import 'auth_provider.dart';

Future<bool> requireLogin(BuildContext context, {String? reason}) async {
  final auth = context.read<AuthProvider>();
  if (auth.isSignedIn) return true;

  final signedIn = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => AuthLandingScreen(reason: reason),
    ),
  );
  return signedIn ?? false;
}
