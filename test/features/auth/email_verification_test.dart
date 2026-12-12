import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/core/config/app_config.dart';
import 'package:tonde/core/config/app_config_provider.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/features/organizations/data/repositories/mock_organization_repository.dart';
import 'package:tonde/features/organizations/data/repositories/organization_repository_provider.dart';

import '../../helpers/fakes.dart';

/// Vérification d'e-mail : construite, désactivée tant que le repère est éteint.
AppConfig _config(bool emailVerification) => AppConfig.parse(
  environmentName: 'dev',
  apiBaseUrlRaw: 'https://api.example.test',
  enableHttpLogging: false,
  emailVerificationEnabled: emailVerification,
);

List<Override> _overrides(
  FakeAuthService auth, {
  bool emailVerification = true,
}) => [
  appConfigProvider.overrideWithValue(_config(emailVerification)),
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

void main() {
  testWidgets('désactivé : l\'inscription explique, sans bouton de confirmation',
      (tester) async {
    final auth = FakeAuthService();
    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(auth, emailVerification: false),
        child: const TondeApp(),
      ),
    );
    await tester.pumpAndSettle();

    // L'app démarre sur la connexion : on passe à l'inscription.
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Jospin');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'jospin@example.com',
    );
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'mot-de-passe-long',
    );

    // La note indique que la vérification n'est pas encore activée.
    expect(
      find.textContaining('No email verification right now'),
      findsOneWidget,
    );

    await _tap(tester, find.widgetWithText(FilledButton, 'Sign up'));

    // Aucun écran de vérification : la session est ouverte directement.
    expect(find.text('Verify your email'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('activé : inscription, confirmation, session', (tester) async {
    final auth = FakeAuthService();
    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(auth, emailVerification: true),
        child: const TondeApp(),
      ),
    );
    await tester.pumpAndSettle();

    // L'app démarre sur la connexion : on passe à l'inscription.
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();

    // Formulaire d'inscription.
    await tester.enterText(find.byType(TextFormField).at(0), 'Jospin');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'jospin@example.com',
    );
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'mot-de-passe-long',
    );
    await _tap(tester, find.widgetWithText(FilledButton, 'Sign up'));

    // La vérification est demandée : l'adresse est confirmée avant l'accueil.
    expect(find.text('Verify your email'), findsOneWidget);
    expect(find.textContaining('jospin@example.com'), findsOneWidget);

    await _tap(tester, find.widgetWithText(FilledButton, "I've verified my address"));

    // La confirmation adopte la session : retour à l'accueil.
    expect(find.text('Home'), findsOneWidget);
    expect(auth.registered, ['jospin@example.com']);
  });

  testWidgets('le retour à la connexion quitte l\'écran de vérification', (
    tester,
  ) async {
    final auth = FakeAuthService();
    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(auth, emailVerification: true),
        child: const TondeApp(),
      ),
    );
    await tester.pumpAndSettle();

    // L'app démarre sur la connexion : on passe à l'inscription.
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Jospin');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'jospin@example.com',
    );
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'mot-de-passe-long',
    );
    await _tap(tester, find.widgetWithText(FilledButton, 'Sign up'));

    // L'écran de vérification est affiché.
    expect(find.text('Verify your email'), findsOneWidget);

    // « Retour à la connexion » laisse l'inscription en attente.
    await _tap(tester, find.widgetWithText(TextButton, 'Back to sign in'));
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
    expect(find.text('Verify your email'), findsNothing);
    expect(auth.registered, ['jospin@example.com']);
  });
}
