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
import 'package:tonde/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:tonde/features/organizations/data/repositories/mock_organization_repository.dart';
import 'package:tonde/features/organizations/data/repositories/organization_repository_provider.dart';

import '../../helpers/fakes.dart';

/// Connexion par SMS : construite, désactivée tant que le repère est éteint.
AppConfig _config(bool phoneOtp) => AppConfig.parse(
  environmentName: 'dev',
  apiBaseUrlRaw: 'https://api.example.test',
  enableHttpLogging: false,
  phoneOtpEnabled: phoneOtp,
);

List<Override> _overrides(FakeAuthService auth, {bool phoneOtp = true}) => [
  appConfigProvider.overrideWithValue(_config(phoneOtp)),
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

/// Ouvre l'écran de connexion puis passe à l'écran « connexion par SMS ».
Future<void> _openPhoneSignIn(WidgetTester tester, FakeAuthService auth) async {
  await tester.pumpWidget(
    ProviderScope(overrides: _overrides(auth), child: const TondeApp()),
  );
  await tester.pumpAndSettle();
  await _tap(tester, find.text('Sign in with SMS'));
}

void main() {
  testWidgets('désactivé : l\'entrée dit qu\'elle arrive', (tester) async {
    final auth = FakeAuthService();
    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(auth, phoneOtp: false),
        child: const TondeApp(),
      ),
    );
    await tester.pumpAndSettle();

    // L'entrée est là, avec « Bientôt disponible » en explication.
    expect(find.text('Sign in with SMS'), findsOneWidget);
    expect(
      find.widgetWithText(AuthDisabledAction, 'Sign in with SMS'),
      findsOneWidget,
    );

    // Taper ne passe pas à l'écran de saisie du numéro.
    await _tap(tester, find.text('Sign in with SMS'));
    expect(find.text('Phone number'), findsNothing);
    expect(find.text('Send the code'), findsNothing);
  });

  testWidgets('parcours complet : numéro, code, session', (tester) async {
    final auth = FakeAuthService();
    await _openPhoneSignIn(tester, auth);

    expect(find.text('Phone number'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), '799 123 456');
    await _tap(tester, find.widgetWithText(FilledButton, 'Send the code'));

    // Le code est envoyé, la saisie du code s'affiche.
    expect(auth.otpRequests, ['799 123 456']);
    expect(find.text('Code sent'), findsOneWidget);
    expect(
      find.textContaining('A 6-digit code was just sent to 799 123 456'),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const ValueKey('otp')), '123456');
    await _tap(tester, find.widgetWithText(FilledButton, 'Sign in'));

    // Session ouverte : retour à l'accueil.
    expect(auth.lastVerifiedPhone, '799 123 456');
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('un numéro invalide est refusé avant tout appel réseau', (
    tester,
  ) async {
    final auth = FakeAuthService();
    await _openPhoneSignIn(tester, auth);

    // Trop court : la validation bloque l'envoi.
    await tester.enterText(find.byType(TextFormField).at(0), '12');
    await _tap(tester, find.widgetWithText(FilledButton, 'Send the code'));

    expect(find.text('Invalid phone number.'), findsOneWidget);
    expect(auth.otpRequests, isEmpty);
    expect(find.text('Code sent'), findsNothing);
  });

  testWidgets('un code refusé explique le problème', (tester) async {
    final auth = FakeAuthService()..rejectOtp = true;
    await _openPhoneSignIn(tester, auth);

    await tester.enterText(find.byType(TextFormField).at(0), '799 123 456');
    await _tap(tester, find.widgetWithText(FilledButton, 'Send the code'));
    await tester.enterText(find.byKey(const ValueKey('otp')), '123456');
    await _tap(tester, find.widgetWithText(FilledButton, 'Sign in'));

    expect(
      find.text('The code is incorrect or has expired.'),
      findsOneWidget,
    );
    expect(auth.lastVerifiedPhone, isNull);
  });

  testWidgets('un code trop souvent demandé lance le décompte', (tester) async {
    final auth = FakeAuthService()..otpRetryAfterSeconds = 30;
    await _openPhoneSignIn(tester, auth);

    await tester.enterText(find.byType(TextFormField).at(0), '799 123 456');
    await _tap(tester, find.widgetWithText(FilledButton, 'Send the code'));
    await tester.enterText(find.byKey(const ValueKey('otp')), '123456');

    // Le décompte est un `Timer.periodic` : on évite `pumpAndSettle`, qui
    // ne pourrait jamais se stabiliser tant que le timer tourne.
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();

    expect(
      find.text('Too many attempts. Try again in 30 s.'),
      findsOneWidget,
    );
    // Le renvoi est désactivé pendant le décompte.
    expect(
      find.widgetWithText(TextButton, 'Resend the code'),
      findsNothing,
    );
    expect(
      find.textContaining('Resend in'),
      findsOneWidget,
    );
  });

  test('la démo hors serveur suit les mêmes règles', () async {
    final service = MockAuthService(latency: Duration.zero);

    // Un code non demandé est refusé.
    await expectLater(
      service.verifyPhoneOtp(phone: '799123456', otp: MockAuthService.demoOtp),
      throwsA(isA<InvalidOtpException>()),
    );

    await service.requestPhoneOtp(phone: '799123456');
    final user = await service.verifyPhoneOtp(
      phone: '799123456',
      otp: MockAuthService.demoOtp,
    );
    expect(user.phone, '799123456');
  });
}
