import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shoplite/features/auth/data/auth_failure.dart';
import 'package:shoplite/features/auth/presentation/auth_provider.dart';
import 'package:shoplite/features/auth/presentation/forgot_password_screen.dart';

import '../../../helpers/auth_rig.dart';
import '../../../helpers/widget_harness.dart';

class _Opened {
  final AuthRig rig;
  final List<bool> popped;

  _Opened(this.rig, this.popped);
}

Future<_Opened> _open(WidgetTester tester, {String email = ''}) async {
  useTallScreen(tester);
  final rig = AuthRig();
  await rig.auth.restore();
  final popped = <bool>[];

  await pumpScreen(
    tester,
    Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () async {
              await Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => ForgotPasswordScreen(initialEmail: email),
                ),
              );
              popped.add(true);
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
    providers: [ChangeNotifierProvider<AuthProvider>.value(value: rig.auth)],
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return _Opened(rig, popped);
}

void main() {
  testWidgets('the email typed on the login screen is carried over', (
    tester,
  ) async {
    await _open(tester, email: 'emily@x.test');

    expect(find.text('emily@x.test'), findsOneWidget);
  });

  testWidgets('an empty or malformed email is rejected before sending', (
    tester,
  ) async {
    final env = await _open(tester);

    await tester.tap(find.text('Send reset link'));
    await tester.pump();
    expect(find.text('Enter your email'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'nope');
    await tester.tap(find.text('Send reset link'));
    await tester.pump();
    expect(find.text('Enter a valid email address'), findsOneWidget);

    expect(env.rig.gateway.resetCalls, 0);
  });

  testWidgets(
    'a good email sends the link and does not confirm that an account exists',
    (tester) async {
      final env = await _open(tester);

      await tester.enterText(find.byType(TextFormField), 'emily@x.test');
      await tester.tap(find.text('Send reset link'));
      await tester.pumpAndSettle();

      expect(env.rig.gateway.resetCalls, 1);
      expect(
        find.textContaining('If there is an account for emily@x.test'),
        findsOneWidget,
      );
      expect(find.text('Back to sign in'), findsOneWidget);
    },
  );

  testWidgets('a failure shows the message and keeps the form', (tester) async {
    final env = await _open(tester);
    env.rig.gateway.failNextWith = AuthFailure.fromCode(
      'network-request-failed',
    );

    await tester.enterText(find.byType(TextFormField), 'emily@x.test');
    await tester.tap(find.text('Send reset link'));
    await tester.pumpAndSettle();

    expect(
      find.text('No internet connection. Check your network and try again.'),
      findsOneWidget,
    );
    expect(find.text('Send reset link'), findsOneWidget);
  });

  testWidgets('"Back to sign in" closes the screen', (tester) async {
    final env = await _open(tester);

    await tester.enterText(find.byType(TextFormField), 'emily@x.test');
    await tester.tap(find.text('Send reset link'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to sign in'));
    await tester.pumpAndSettle();

    expect(env.popped, [true]);
  });

  testWidgets('the reset screen meets the accessibility guidelines', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _open(tester);

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));

    handle.dispose();
  });
}
