import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shoplite/features/auth/data/auth_failure.dart';
import 'package:shoplite/features/auth/data/auth_user.dart';
import 'package:shoplite/features/auth/presentation/auth_provider.dart';
import 'package:shoplite/features/settings/data/account_data_repository.dart';
import 'package:shoplite/features/settings/presentation/settings_provider.dart';
import 'package:shoplite/features/settings/presentation/settings_screen.dart';

import '../../helpers/auth_rig.dart';
import '../../helpers/widget_harness.dart';

class _Env {
  final AuthRig rig;
  final FakeSettingsRepository settingsRepo;
  final SettingsProvider settings;
  final MockAccountDataRepository accountData;

  _Env(this.rig, this.settingsRepo, this.settings, this.accountData);

  List<SingleChildWidget> get providers => [
    ChangeNotifierProvider<AuthProvider>.value(value: rig.auth),
    ChangeNotifierProvider<SettingsProvider>.value(value: settings),
    Provider<AccountDataRepository>.value(value: accountData),
  ];
}

Future<_Env> _env({
  required bool signedIn,
  List<String> providers = const [],
}) async {
  final rig = AuthRig();
  await rig.auth.restore();
  if (signedIn) {
    if (providers.isEmpty) {
      await rig.signIn();
    } else {
      rig.gateway.userToReturn = AuthUser(
        uid: '1',
        email: 'emily@x.test',
        displayName: 'Emily Johnson',
        providerIds: providers,
      );
      await rig.auth.signInWithEmail('emily@x.test', 'pw');
    }
  }
  final repo = FakeSettingsRepository();
  return _Env(rig, repo, SettingsProvider(repo), MockAccountDataRepository());
}

Future<void> _confirmDeleteAccount(WidgetTester tester) async {
  await tester.tap(find.text('Delete my account'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  expect(find.text('Delete my account?'), findsOneWidget);

  await tester.tap(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Delete my account'),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _typePasswordAndContinue(
  WidgetTester tester,
  String password,
) async {
  expect(find.text('Confirm it is you'), findsOneWidget);
  await tester.enterText(find.byType(TextField), password);
  await tester.tap(find.text('Continue'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets('choosing Dark switches the theme and remembers it', (
    tester,
  ) async {
    final env = await _env(signedIn: false);
    await pumpScreen(tester, const SettingsScreen(), providers: env.providers);

    await tester.tap(find.text('Dark'));
    await tester.pump();

    expect(env.settings.themeMode, ThemeMode.dark);
    expect(env.settingsRepo.values['theme_mode'], 'dark');
  });

  testWidgets(
    'a guest has no "Delete my data" option, a signed in person does',
    (tester) async {
      final guest = await _env(signedIn: false);
      await pumpScreen(
        tester,
        const SettingsScreen(),
        providers: guest.providers,
      );
      expect(find.text('Delete my data'), findsNothing);

      final signedIn = await _env(signedIn: true);
      await pumpScreen(
        tester,
        const SettingsScreen(),
        providers: signedIn.providers,
      );
      await tester.pump();
      expect(find.text('Delete my data'), findsOneWidget);
    },
  );

  testWidgets('deleting my data erases the account data and signs out', (
    tester,
  ) async {
    final env = await _env(signedIn: true);
    when(() => env.accountData.eraseOwner(any())).thenAnswer((_) async {});
    await pumpPushed(tester, const SettingsScreen(), providers: env.providers);

    await tester.tap(find.text('Delete my data'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Delete my data?'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Delete my data'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    verify(() => env.accountData.eraseOwner('user:1')).called(1);
    expect(env.rig.auth.isSignedIn, isFalse);
    expect(
      find.text('Your data was deleted and you were signed out.'),
      findsOneWidget,
    );
  });

  testWidgets('if erasing fails, nothing changes and you stay signed in', (
    tester,
  ) async {
    final env = await _env(signedIn: true);
    when(() => env.accountData.eraseOwner(any()))
        .thenAnswer((_) => Future.error(Exception('disk error')));
    await pumpPushed(tester, const SettingsScreen(), providers: env.providers);

    await tester.tap(find.text('Delete my data'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Delete my data'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(env.rig.auth.isSignedIn, isTrue);
    expect(
      find.text('Could not delete your data. Nothing was changed.'),
      findsOneWidget,
    );
  });

  group('deleting the account', () {
    testWidgets(
      'a guest has no "Delete my account" option, a signed in person does',
      (tester) async {
        final guest = await _env(signedIn: false);
        await pumpScreen(
          tester,
          const SettingsScreen(),
          providers: guest.providers,
        );
        expect(find.text('Delete my account'), findsNothing);

        final signedIn = await _env(signedIn: true);
        await pumpScreen(
          tester,
          const SettingsScreen(),
          providers: signedIn.providers,
        );
        await tester.pump();
        expect(find.text('Delete my account'), findsOneWidget);
      },
    );

    testWidgets(
      'it checks the password, erases the data, then deletes the account',
      (tester) async {
        final env = await _env(signedIn: true, providers: ['password']);
        when(() => env.accountData.eraseOwner(any())).thenAnswer((_) async {});
        await pumpPushed(
          tester,
          const SettingsScreen(),
          providers: env.providers,
        );

        await _confirmDeleteAccount(tester);
        await _typePasswordAndContinue(tester, 'secret1');

        expect(env.rig.gateway.reauthPasswordCalls, 1);
        expect(env.rig.gateway.lastPassword, 'secret1');
        verify(() => env.accountData.eraseOwner('user:1')).called(1);
        expect(env.rig.gateway.deleteCalls, 1);
        expect(env.rig.auth.isSignedIn, isFalse);
        expect(
          find.text('Your account and all its data were deleted.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('a wrong password stops everything and deletes nothing', (
      tester,
    ) async {
      final env = await _env(signedIn: true, providers: ['password']);
      env.rig.gateway.failNextWith = AuthFailure.fromCode('wrong-password');
      await pumpPushed(
        tester,
        const SettingsScreen(),
        providers: env.providers,
      );

      await _confirmDeleteAccount(tester);
      await _typePasswordAndContinue(tester, 'nope');

      expect(find.text('Incorrect email or password.'), findsOneWidget);
      verifyNever(() => env.accountData.eraseOwner(any()));
      expect(env.rig.gateway.deleteCalls, 0);
      expect(env.rig.auth.isSignedIn, isTrue);
    });

    testWidgets('closing the password box changes nothing', (tester) async {
      final env = await _env(signedIn: true, providers: ['password']);
      await pumpPushed(
        tester,
        const SettingsScreen(),
        providers: env.providers,
      );

      await _confirmDeleteAccount(tester);
      expect(find.text('Confirm it is you'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Cancel'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      verifyNever(() => env.accountData.eraseOwner(any()));
      expect(env.rig.gateway.reauthPasswordCalls, 0);
      expect(env.rig.gateway.deleteCalls, 0);
      expect(env.rig.auth.isSignedIn, isTrue);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a Google account is checked with Google, not a password', (
      tester,
    ) async {
      final env = await _env(signedIn: true, providers: ['google.com']);
      when(() => env.accountData.eraseOwner(any())).thenAnswer((_) async {});
      await pumpPushed(
        tester,
        const SettingsScreen(),
        providers: env.providers,
      );

      await _confirmDeleteAccount(tester);
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Confirm it is you'), findsNothing);
      expect(env.rig.gateway.reauthGoogleCalls, 1);
      expect(env.rig.gateway.reauthPasswordCalls, 0);
      expect(env.rig.gateway.deleteCalls, 1);
      expect(env.rig.auth.isSignedIn, isFalse);
    });

    testWidgets('if erasing the data fails, the account is kept', (
      tester,
    ) async {
      final env = await _env(signedIn: true, providers: ['password']);
      when(() => env.accountData.eraseOwner(any()))
          .thenAnswer((_) => Future.error(Exception('disk error')));
      await pumpPushed(
        tester,
        const SettingsScreen(),
        providers: env.providers,
      );

      await _confirmDeleteAccount(tester);
      await _typePasswordAndContinue(tester, 'secret1');

      expect(
        find.text('Could not delete your account. Nothing was changed.'),
        findsOneWidget,
      );
      expect(env.rig.gateway.deleteCalls, 0);
      expect(env.rig.auth.isSignedIn, isTrue);
    });

    testWidgets(
      'if the account cannot be deleted after the data is gone, it says so',
      (tester) async {
        final env = await _env(signedIn: true);
        when(() => env.accountData.eraseOwner(any())).thenAnswer((_) async {});
        env.rig.gateway.failNextWith = AuthFailure.fromCode(
          'requires-recent-login',
        );
        await pumpPushed(
          tester,
          const SettingsScreen(),
          providers: env.providers,
        );

        await _confirmDeleteAccount(tester);
        await tester.pump(const Duration(milliseconds: 500));

        verify(() => env.accountData.eraseOwner('user:1')).called(1);
        expect(
          find.textContaining(
            'Your data was deleted, but the account was not.',
          ),
          findsOneWidget,
        );
        expect(env.rig.auth.isSignedIn, isTrue);
      },
    );
  });
}
