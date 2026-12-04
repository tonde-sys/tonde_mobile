import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/features/tracking/presentation/widgets/eta_countdown.dart';

Widget _countdown(int? minutes, DateTime since) {
  return MaterialApp(
    locale: const Locale('fr'),
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: appSupportedLocales,
    home: Scaffold(
      body: EtaCountdown(minutes: minutes, since: since),
    ),
  );
}

void main() {
  group('formatage', () {
    test('deux chiffres pour les minutes et les secondes', () {
      expect(EtaCountdown.format(const Duration(seconds: 65)), '01:05');
      expect(EtaCountdown.format(const Duration(seconds: 5)), '00:05');
    });

    test('les heures restent visibles au-delà d’une heure', () {
      expect(
        EtaCountdown.format(const Duration(hours: 1, minutes: 2, seconds: 3)),
        '01:02:03',
      );
    });

    test('un dépassement n’affiche jamais de valeur négative', () {
      expect(EtaCountdown.format(const Duration(seconds: -12)), '00:00');
    });
  });

  testWidgets('sans estimation, rien n’est promis', (tester) async {
    await tester.pumpWidget(_countdown(null, DateTime.now()));

    expect(find.text('Estimation en cours'), findsOneWidget);
  });

  testWidgets('zéro minute annonce un tour proche, pas 00:00', (tester) async {
    await tester.pumpWidget(_countdown(0, DateTime.now()));

    expect(find.text('Bientôt votre tour'), findsOneWidget);
    expect(find.text('00:00'), findsNothing);
  });

  testWidgets('une estimation donne un compte à rebours immédiat', (
    tester,
  ) async {
    final now = DateTime.now();
    await tester.pumpWidget(_countdown(4, now));

    // Arrondi vers le haut : l'estimation du serveur n'a pas déjà perdu une
    // seconde au moment où elle s'affiche.
    expect(find.text('04:00'), findsOneWidget);
  });

  testWidgets('une estimation dépassée bascule sur « bientôt »', (tester) async {
    await tester.pumpWidget(
      _countdown(4, DateTime.now().subtract(const Duration(minutes: 10))),
    );

    expect(find.text('Bientôt votre tour'), findsOneWidget);
  });
}
