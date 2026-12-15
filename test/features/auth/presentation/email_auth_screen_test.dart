import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shoplite/features/auth/data/auth_failure.dart';
import 'package:shoplite/features/auth/presentation/auth_provider.dart';
import 'package:shoplite/features/auth/presentation/email_auth_screen.dart';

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

Future<_Opened> _open(WidgetTester tester, {int tab = 0}) async {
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
                  builder: (_) => EmailAuthScreen(initialTab: tab),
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

Finder _field(int index) => find.byType(TextFormField).at(index);

Finder _submitButton(String label) => find.widgetWithText(FilledButton, label);

void main() {
  testWidgets('it opens on the log in tab with two fields', (tester) async {
    await _open(tester);

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('Forgot password?'), findsOneWidget);
  });

  testWidgets('the create account tab also asks for a name', (tester) async {
    await _open(tester);

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(3));
    expect(find.text('Forgot password?'), findsNothing);
  });

  testWidgets('it can open straight on the create account tab', (tester) async {
    await _open(tester, tab: 1);

    expect(find.text('Create your account'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(3));
  });

  testWidgets('empty log in fields show what is missing', (tester) async {
    await _open(tester);

    await tester.tap(_submitButton('Log in'));
    await tester.pump();

    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
  });

  testWidgets('an email that is not an email is rejected', (tester) async {
    final env = await _open(tester);

    await tester.enterText(_field(0), 'not-an-email');
    await tester.enterText(_field(1), 'secret1');
    await tester.tap(_submitButton('Log in'));
    await tester.pump();

    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(env.rig.gateway.signInCalls, 0);
  });

  testWidgets('the password is hidden until you tap Show', (tester) async {
    await _open(tester);

    bool obscured() => tester
        .widget<EditableText>(
          find.descendant(of: _field(1), matching: find.byType(EditableText)),
        )
        .obscureText;

    expect(obscured(), isTrue);

    await tester.tap(find.text('Show'));
    await tester.pump();
    expect(obscured(), isFalse);

    await tester.tap(find.text('Hide'));
    await tester.pump();
    expect(obscured(), isTrue);
  });

  testWidgets('a wrong password shows the message and keeps the screen', (
    tester,
  ) async {
    final env = await _open(tester);
    env.rig.gateway.failNextWith = AuthFailure.fromCode('wrong-password');

    await tester.enterText(_field(0), 'emily@x.test');
    await tester.enterText(_field(1), 'wrong1');
    await tester.tap(_submitButton('Log in'));
    await tester.pumpAndSettle();

    expect(find.text('Incorrect email or password.'), findsOneWidget);
    expect(env.outcome.popped, isFalse);
    expect(env.rig.auth.isSignedIn, isFalse);
  });

  testWidgets('a good log in closes the screen with true', (tester) async {
    final env = await _open(tester);

    await tester.enterText(_field(0), 'emily@x.test');
    await tester.enterText(_field(1), 'secret1');
    await tester.tap(_submitButton('Log in'));
    await tester.pumpAndSettle();

    expect(env.outcome.popped, isTrue);
    expect(env.outcome.value, isTrue);
    expect(env.rig.auth.isSignedIn, isTrue);
  });

  testWidgets('switching tabs keeps the email and clears the password', (
    tester,
  ) async {
    await _open(tester);

    await tester.enterText(_field(0), 'emily@x.test');
    await tester.enterText(_field(1), 'secret1');
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('emily@x.test'), findsOneWidget);
    expect(find.text('secret1'), findsNothing);
  });

  testWidgets('empty sign up fields show what is missing', (tester) async {
    await _open(tester, tab: 1);

    await tester.tap(_submitButton('Create account'));
    await tester.pump();

    expect(find.text('Enter your name'), findsOneWidget);
    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Enter a password'), findsOneWidget);
  });

  testWidgets('a short password is rejected before anything is sent', (
    tester,
  ) async {
    final env = await _open(tester, tab: 1);

    await tester.enterText(_field(0), 'New Person');
    await tester.enterText(_field(1), 'new@x.test');
    await tester.enterText(_field(2), '123');
    await tester.tap(_submitButton('Create account'));
    await tester.pump();

    expect(find.text('Use at least 6 characters'), findsOneWidget);
    expect(env.rig.gateway.registerCalls, 0);
  });

  testWidgets('a good sign up creates the account and closes with true', (
    tester,
  ) async {
    final env = await _open(tester, tab: 1);

    await tester.enterText(_field(0), 'New Person');
    await tester.enterText(_field(1), 'new@x.test');
    await tester.enterText(_field(2), 'secret1');
    await tester.tap(_submitButton('Create account'));
    await tester.pumpAndSettle();

    expect(env.outcome.popped, isTrue);
    expect(env.outcome.value, isTrue);
    expect(env.rig.auth.isSignedIn, isTrue);
    expect(env.rig.auth.user!.fullName, 'New Person');
    expect(env.rig.gateway.verificationCalls, 1);
  });

  testWidgets('an email that is already used shows the message', (
    tester,
  ) async {
    final env = await _open(tester, tab: 1);
    env.rig.gateway.failNextWith = AuthFailure.fromCode('email-already-in-use');

    await tester.enterText(_field(0), 'New Person');
    await tester.enterText(_field(1), 'emily@x.test');
    await tester.enterText(_field(2), 'secret1');
    await tester.tap(_submitButton('Create account'));
    await tester.pumpAndSettle();

    expect(
      find.text('An account with this email already exists.'),
      findsOneWidget,
    );
    expect(env.outcome.popped, isFalse);
  });

  testWidgets('Google works from here too and closes with true', (
    tester,
  ) async {
    final env = await _open(tester);

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(env.rig.gateway.googleCalls, 1);
    expect(env.outcome.value, isTrue);
    expect(env.rig.auth.isSignedIn, isTrue);
  });

  testWidgets('closing the Google sheet shows no error', (tester) async {
    final env = await _open(tester);
    env.rig.gateway.failNextWith = AuthFailure.fromCode('canceled');

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(find.text('Sign-in was cancelled.'), findsNothing);
    expect(env.outcome.popped, isFalse);
  });

  testWidgets('"Forgot password?" opens the reset screen with the email', (
    tester,
  ) async {
    await _open(tester);

    await tester.enterText(_field(0), 'emily@x.test');
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();

    expect(find.text('Reset your password'), findsOneWidget);
    expect(find.text('emily@x.test'), findsOneWidget);
  });

  testWidgets('going back returns nothing', (tester) async {
    final env = await _open(tester);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(env.outcome.popped, isTrue);
    expect(env.outcome.value, isNull);
  });

  testWidgets('the email screen meets the accessibility guidelines', (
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
