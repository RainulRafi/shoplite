import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shoplite/features/auth/data/auth_failure.dart';
import 'package:shoplite/features/auth/presentation/auth_landing_screen.dart';
import 'package:shoplite/features/auth/presentation/auth_provider.dart';
import 'package:shoplite/features/help/presentation/legal_screen.dart';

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

Future<_Opened> _open(WidgetTester tester, {String? reason}) async {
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
                  builder: (_) => AuthLandingScreen(reason: reason),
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
  testWidgets('it shows the ways forward and the legal links', (tester) async {
    await _open(tester);

    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with email'), findsOneWidget);
    expect(find.text('Continue browsing'), findsOneWidget);
    expect(find.text('Terms of use'), findsOneWidget);
    expect(find.text('Privacy policy'), findsOneWidget);
  });

  testWidgets('without a reason it shows the default line', (tester) async {
    await _open(tester);

    expect(
      find.text(
        'Sign in to keep your orders, wishlist and addresses in one place.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a reason replaces the default line', (tester) async {
    await _open(tester, reason: 'Sign in to check out.');

    expect(find.text('Sign in to check out.'), findsOneWidget);
    expect(
      find.text(
        'Sign in to keep your orders, wishlist and addresses in one place.',
      ),
      findsNothing,
    );
  });

  testWidgets('Google signs the person in and closes with true', (
    tester,
  ) async {
    final env = await _open(tester);

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(env.rig.gateway.googleCalls, 1);
    expect(env.rig.auth.isSignedIn, isTrue);
    expect(env.outcome.popped, isTrue);
    expect(env.outcome.value, isTrue);
  });

  testWidgets('closing the Google sheet shows no error and keeps the screen', (
    tester,
  ) async {
    final env = await _open(tester);
    env.rig.gateway.failNextWith = AuthFailure.fromCode('canceled');

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(find.text('Sign-in was cancelled.'), findsNothing);
    expect(env.outcome.popped, isFalse);
    expect(env.rig.auth.isSignedIn, isFalse);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('a Google failure shows its message', (tester) async {
    final env = await _open(tester);
    env.rig.gateway.failNextWith = AuthFailure.fromCode(
      'network-request-failed',
    );

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(
      find.text('No internet connection. Check your network and try again.'),
      findsOneWidget,
    );
    expect(env.outcome.popped, isFalse);
  });

  testWidgets('"Continue with email" opens the email screen', (tester) async {
    await _open(tester);

    await tester.tap(find.text('Continue with email'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Log in'), findsWidgets);
  });

  testWidgets('signing in on the email screen closes both screens with true', (
    tester,
  ) async {
    final env = await _open(tester);

    await tester.tap(find.text('Continue with email'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'emily@x.test');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret1');
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();

    expect(env.outcome.popped, isTrue);
    expect(env.outcome.value, isTrue);
    expect(env.rig.auth.isSignedIn, isTrue);
  });

  testWidgets('"Continue browsing" and the close button both return false', (
    tester,
  ) async {
    final browsing = await _open(tester);
    await tester.tap(find.text('Continue browsing'));
    await tester.pumpAndSettle();
    expect(browsing.outcome.value, isFalse);

    final closed = await _open(tester);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(closed.outcome.value, isFalse);
  });

  testWidgets('the terms link opens the terms of use', (tester) async {
    await _open(tester);

    await tester.tap(find.text('Terms of use'));
    await tester.pumpAndSettle();

    expect(find.byType(LegalScreen), findsOneWidget);
  });

  testWidgets('the entry screen meets the accessibility guidelines', (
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
