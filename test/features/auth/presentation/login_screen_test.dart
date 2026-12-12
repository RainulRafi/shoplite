import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shoplite/features/auth/data/auth_failure.dart';
import 'package:shoplite/features/auth/presentation/auth_provider.dart';
import 'package:shoplite/features/auth/presentation/login_screen.dart';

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
                MaterialPageRoute(
                  fullscreenDialog: true,
                  builder: (_) =>
                      const LoginScreen(reason: 'Sign in to check out.'),
                ),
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

void main() {
  testWidgets('it says why you are being asked to sign in', (tester) async {
    await _open(tester);

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in to check out.'), findsOneWidget);
    expect(find.text('Continue browsing'), findsOneWidget);
  });

  testWidgets('submitting empty fields shows what is missing', (tester) async {
    await _open(tester);

    await tester.tap(find.text('Sign in'));
    await tester.pump();

    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
  });

  testWidgets('an email that is not an email is rejected', (tester) async {
    final env = await _open(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'not-an-email');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret1');
    await tester.tap(find.text('Sign in'));
    await tester.pump();

    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(env.rig.gateway.signInCalls, 0);
  });

  testWidgets('the password is hidden until you ask to see it', (tester) async {
    await _open(tester);

    bool obscured() => tester
        .widget<EditableText>(
          find.descendant(
            of: find.byType(TextFormField).at(1),
            matching: find.byType(EditableText),
          ),
        )
        .obscureText;

    expect(obscured(), isTrue);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(obscured(), isFalse);

    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(obscured(), isTrue);
  });

  testWidgets('a wrong password shows the message and keeps the screen open', (
    tester,
  ) async {
    final env = await _open(tester);
    env.rig.gateway.failNextWith = AuthFailure.fromCode('wrong-password');

    await tester.enterText(find.byType(TextFormField).at(0), 'emily@x.test');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Incorrect email or password.'), findsOneWidget);
    expect(env.outcome.popped, isFalse);
    expect(env.rig.auth.isSignedIn, isFalse);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets(
    'a good sign in closes the screen with true and signs the person in',
    (tester) async {
      final env = await _open(tester);

      await tester.enterText(find.byType(TextFormField).at(0), 'emily@x.test');
      await tester.enterText(find.byType(TextFormField).at(1), 'secret1');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(env.outcome.popped, isTrue);
      expect(env.outcome.value, isTrue);
      expect(env.rig.auth.isSignedIn, isTrue);
    },
  );

  testWidgets('closing and "Continue browsing" both return false', (
    tester,
  ) async {
    final closed = await _open(tester);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(closed.outcome.value, isFalse);

    final browsing = await _open(tester);
    await tester.tap(find.text('Continue browsing'));
    await tester.pumpAndSettle();
    expect(browsing.outcome.value, isFalse);
  });

  testWidgets(
    '"Forgot password?" opens the reset screen with the typed email',
    (tester) async {
      await _open(tester);

      await tester.enterText(find.byType(TextFormField).at(0), 'emily@x.test');
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();

      expect(find.text('Reset your password'), findsOneWidget);
      expect(find.text('emily@x.test'), findsOneWidget);
    },
  );

  testWidgets('"Create account" opens the sign up screen', (tester) async {
    await _open(tester);

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);
  });

  testWidgets(
    'creating an account from here closes the login screen with true',
    (tester) async {
      final env = await _open(tester);

      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'New Person');
      await tester.enterText(find.byType(TextFormField).at(1), 'new@x.test');
      await tester.enterText(find.byType(TextFormField).at(2), 'secret1');
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      expect(env.outcome.popped, isTrue);
      expect(env.outcome.value, isTrue);
      expect(env.rig.auth.isSignedIn, isTrue);
    },
  );

  testWidgets('the login screen meets the accessibility guidelines', (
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
