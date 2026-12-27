import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/core/errors/app_exception.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/features/auth/domain/user.dart';
import 'package:tonde/features/organizations/data/repositories/mock_organization_repository.dart';
import 'package:tonde/features/organizations/data/repositories/organization_repository_provider.dart';

import '../../helpers/fakes.dart';
import '../../helpers/screen.dart';

const _server500 = ApiException(
  statusCode: 500,
  code: 'SERVER_ERROR',
  serverMessage: 'Erreur interne du serveur. Contactez le support Tonde.',
);

class _Failing500AuthService extends FakeAuthService {
  @override
  Future<User> login({required String email, required String password}) async {
    throw _server500;
  }
}

void main() {
  List<Override> overrides() => [
    organizationRepositoryProvider.overrideWithValue(
      const MockOrganizationRepository(latency: Duration.zero),
    ),
    authServiceProvider.overrideWithValue(_Failing500AuthService()),
  ];

  setUp(usePhoneSurfaceForEachTest);

  testWidgets(
    'erreur 500 traduite puis bannière absente sur Sign up et après saisie modifiée',
    (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('en')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);

      await tester.pumpWidget(
        ProviderScope(overrides: overrides(), child: const TondeApp()),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'vital@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass123');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();

      const localized =
          'The server is temporarily unavailable. Please try again shortly.';
      expect(find.text(localized), findsOneWidget);
      expect(find.textContaining('Erreur interne du serveur'), findsNothing);

      // Aller sur « Create an account » : la bannière du login ne doit pas
      // suivre l'utilisateur sur l'inscription.
      await tester.ensureVisible(find.text('Create an account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create an account'));
      await tester.pumpAndSettle();

      expect(find.text(localized), findsNothing);

      // Soumettre le formulaire d'inscription vide déclenche les erreurs
      // locales SANS réveiller l'ancienne erreur 500.
      await tester.tap(find.widgetWithText(FilledButton, 'Sign up'));
      await tester.pumpAndSettle();
      expect(find.text('This field is required.'), findsWidgets);
      expect(find.text(localized), findsNothing);

      // Revenir à la connexion via le lien en bas de l'inscription : pas de
      // bannière résiduelle sur l'écran de connexion non plus.
      await tester.ensureVisible(find.widgetWithText(TextButton, 'Sign in'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Sign in'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
      expect(find.text(localized), findsNothing);
    },
  );

  testWidgets('modifier un champ efface aussitôt une erreur serveur affichée', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await tester.pumpWidget(
      ProviderScope(overrides: overrides(), child: const TondeApp()),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'vital@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass123');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    const localized =
        'The server is temporarily unavailable. Please try again shortly.';
    expect(find.text(localized), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass124');
    await tester.pumpAndSettle();
    expect(find.text(localized), findsNothing);
  });
}
