import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shoplite/features/auth/data/auth_failure.dart';
import 'package:shoplite/features/auth/presentation/auth_provider.dart';
import 'package:shoplite/features/auth/presentation/register_screen.dart';

import '../../../helpers/auth_rig.dart';
import '../../../helpers/widget_harness.dart';

class _Outcome {
  bool? value;
  bool popped = false;
}

class _Opened {
  final AuthRig rig;
  final _Outcome outcome;

  _Opened(this.rig, this.outcome);
}

Future<_Opened> _open(WidgetTester tester) async {
  useTallScreen(tester);
  final rig = AuthRig();
  await rig.auth.restore();
  final outcome = _Outcome();

  await pumpScreen(
    tester,
    Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () async {
              outcome.value = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => const RegisterScreen()),
              );
              outcome.popped = true;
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
  return _Opened(rig, outcome);
}

Future<void> _fill(
  WidgetTester tester, {
  String name = 'New Person',
  String email = 'new@x.test',
  String password = 'secret1',
}) async {
  await tester.enterText(find.byType(TextFormField).at(0), name);
  await tester.enterText(find.byType(TextFormField).at(1), email);
  await tester.enterText(find.byType(TextFormField).at(2), password);
}

void main() {
  testWidgets('empty fields show what is missing', (tester) async {
    await _open(tester);

    await tester.tap(find.text('Create account'));
    await tester.pump();

    expect(find.text('Enter your name'), findsOneWidget);
    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Enter a password'), findsOneWidget);
  });

  testWidgets('a short password is rejected before anything is sent', (
    tester,
  ) async {
    final env = await _open(tester);

    await _fill(tester, password: '123');
    await tester.tap(find.text('Create account'));
    await tester.pump();

    expect(find.text('Use at least 6 characters'), findsOneWidget);
    expect(env.rig.gateway.registerCalls, 0);
  });

  testWidgets(
    'a good form creates the account, signs in and closes with true',
    (tester) async {
      final env = await _open(tester);

      await _fill(tester);
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      expect(env.outcome.popped, isTrue);
      expect(env.outcome.value, isTrue);
      expect(env.rig.auth.isSignedIn, isTrue);
      expect(env.rig.auth.user!.fullName, 'New Person');
      expect(env.rig.gateway.registerCalls, 1);
      expect(env.rig.gateway.verificationCalls, 1);
    },
  );

  testWidgets('an email that is already used shows the message and stays', (
    tester,
  ) async {
    final env = await _open(tester);
    env.rig.gateway.failNextWith = AuthFailure.fromCode('email-already-in-use');

    await _fill(tester);
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(
      find.text('An account with this email already exists.'),
      findsOneWidget,
    );
    expect(env.outcome.popped, isFalse);
    expect(env.rig.auth.isSignedIn, isFalse);
  });

  testWidgets('going back returns nothing and creates no account', (
    tester,
  ) async {
    final env = await _open(tester);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(env.outcome.popped, isTrue);
    expect(env.outcome.value, isNull);
    expect(env.rig.gateway.registerCalls, 0);
  });

  testWidgets('the sign up screen meets the accessibility guidelines', (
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
