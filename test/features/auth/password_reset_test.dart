import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/core/config/app_config.dart';
import 'package:tonde/core/config/app_config_provider.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/features/auth/data/mock_auth_service.dart';
import 'package:tonde/features/auth/domain/auth_service.dart';
import 'package:tonde/features/auth/presentation/password_reset_input.dart';
import 'package:tonde/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:tonde/features/organizations/data/repositories/mock_organization_repository.dart';
import 'package:tonde/features/organizations/data/repositories/organization_repository_provider.dart';

import '../../helpers/fakes.dart';

const _token = 'Abcdefghijklmnopqrstuvwxyz0123456789_-ABCDE';

/// Configuration avec le mot de passe oublié activé : le parcours est
/// construit, et le repère le rend opérationnel.
AppConfig _config(bool passwordReset) => AppConfig.parse(
  environmentName: 'dev',
  apiBaseUrlRaw: 'https://api.example.test',
  enableHttpLogging: false,
  passwordResetEnabled: passwordReset,
);

List<Override> _overrides(FakeAuthService auth, {bool passwordReset = true}) => [
  appConfigProvider.overrideWithValue(_config(passwordReset)),
  organizationRepositoryProvider.overrideWithValue(
    MockOrganizationRepository(latency: Duration.zero),
  ),
  authServiceProvider.overrideWithValue(auth),
];

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openForgotPassword(WidgetTester tester, FakeAuthService auth) async {
  await tester.pumpWidget(
    ProviderScope(overrides: _overrides(auth), child: const TondeApp()),
  );
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byType(TextFormField).at(0),
    'jospin@example.com',
  );
  await _tap(tester, find.text('Forgot password?'));
}

Future<void> _fillReset(
  WidgetTester tester, {
  required String link,
  String password = 'nouveau-mdp',
  String? confirm,
}) async {
  await tester.enterText(find.byKey(const ValueKey('reset-token')), link);
  await tester.enterText(find.byKey(const ValueKey('reset-password')), password);
  await tester.enterText(
    find.byKey(const ValueKey('reset-confirm')),
    confirm ?? password,
  );
  await _tap(tester, find.widgetWithText(FilledButton, 'Save password'));
}

void main() {
  group('extractResetToken', () {
    test('accepte le lien entier de l\'e-mail', () {
      expect(
        extractResetToken('https://app.tonde.app/reset-password?token=$_token'),
        _token,
      );
    });

    test('accepte le jeton seul, espaces et retours compris', () {
      expect(extractResetToken('  $_token\n'), _token);
    });

    test('accepte un lien avec d\'autres paramètres', () {
      expect(
        extractResetToken('https://x.test/r?lang=fr&token=$_token&utm=mail'),
        _token,
      );
    });

    test('refuse un texte qui ne peut pas être un jeton', () {
      expect(extractResetToken(''), isNull);
      expect(extractResetToken('court'), isNull);
      expect(extractResetToken('https://app.tonde.app/reset-password'), isNull);
      expect(extractResetToken('bonjour je ne trouve pas le lien'), isNull);
    });
  });

  testWidgets('parcours complet : demande, lien collé, nouveau mot de passe', (
    tester,
  ) async {
    final auth = FakeAuthService();
    await _openForgotPassword(tester, auth);

    // L'adresse tapée sur l'écran de connexion est reprise.
    expect(find.text('jospin@example.com'), findsOneWidget);
    await _tap(tester, find.widgetWithText(FilledButton, 'Send the link'));

    expect(auth.resetRequests, ['jospin@example.com']);
    // Confirmation neutre : jamais « un e-mail vous a été envoyé ».
    expect(find.text('Check your email'), findsOneWidget);
    expect(find.textContaining('If an account exists for'), findsOneWidget);

    await _tap(tester, find.text('I have the link'));
    await _fillReset(
      tester,
      link: 'https://app.tonde.app/reset-password?token=$_token',
    );

    expect(auth.resets, [(_token, 'nouveau-mdp')]);
    // Retour à la connexion, avec la confirmation en tête.
    expect(find.textContaining('Password changed.'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
  });

  testWidgets('désactivé : l\'entrée reste visible et dit qu\'elle arrive', (
    tester,
  ) async {
    final auth = FakeAuthService();
    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(auth, passwordReset: false),
        child: const TondeApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Le lien est présent, avec son libellé « Bientôt disponible ».
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(
      find.widgetWithText(AuthDisabledAction, 'Forgot password?'),
      findsOneWidget,
    );

    // Taper ne passe pas à l'écran de demande : la fonction est désactivée.
    await _tap(tester, find.text('Forgot password?'));
    expect(find.widgetWithText(FilledButton, 'Send the link'), findsNothing);
    expect(find.text('Check your email'), findsNothing);
  });

  testWidgets('un lien expiré propose d\'en demander un nouveau', (
    tester,
  ) async {
    final auth = FakeAuthService()
      ..resetError = const InvalidResetTokenException();
    await _openForgotPassword(tester, auth);
    await _tap(tester, find.text('I have the link'));

    await _fillReset(tester, link: _token);

    expect(find.textContaining('This link has expired'), findsOneWidget);
    await _tap(tester, find.text('Request a new link'));
    expect(find.widgetWithText(FilledButton, 'Send the link'), findsOneWidget);
  });

  testWidgets('un compte sans mot de passe est expliqué, pas « erreur »', (
    tester,
  ) async {
    final auth = FakeAuthService()..resetError = const PasswordNotSetException();
    await _openForgotPassword(tester, auth);
    await _tap(tester, find.text('I have the link'));

    await _fillReset(tester, link: _token);

    expect(find.textContaining('SMS code'), findsOneWidget);
  });

  testWidgets('la saisie est validée avant tout appel réseau', (tester) async {
    final auth = FakeAuthService();
    await _openForgotPassword(tester, auth);
    await _tap(tester, find.text('I have the link'));

    await _fillReset(
      tester,
      link: 'pas un lien',
      password: 'court',
      confirm: 'autre',
    );

    expect(find.textContaining("This isn't a Tonde reset link"), findsOneWidget);
    expect(find.textContaining('at least 8 characters'), findsOneWidget);
    expect(find.text("The two passwords don't match."), findsOneWidget);
    expect(auth.resets, isEmpty);
  });

  test('la démo hors serveur suit les mêmes règles', () async {
    final service = MockAuthService(latency: Duration.zero);

    // Sans demande préalable, même le bon jeton est refusé.
    await expectLater(
      service.resetPassword(
        token: MockAuthService.demoResetToken,
        newPassword: 'nouveau-mdp',
      ),
      throwsA(isA<InvalidResetTokenException>()),
    );

    await service.requestPasswordReset(email: MockAuthService.demoEmail);
    await service.resetPassword(
      token: MockAuthService.demoResetToken,
      newPassword: 'nouveau-mdp',
    );
    final user = await service.login(
      email: MockAuthService.demoEmail,
      password: 'nouveau-mdp',
    );
    expect(user.email, MockAuthService.demoEmail);

    // Usage unique.
    await expectLater(
      service.resetPassword(
        token: MockAuthService.demoResetToken,
        newPassword: 'encore-autre',
      ),
      throwsA(isA<InvalidResetTokenException>()),
    );
  });
}
