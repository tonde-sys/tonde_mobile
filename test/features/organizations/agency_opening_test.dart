import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/features/organizations/domain/agency_opening.dart';
import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/presentation/widgets/agency_opening_badge.dart';

Agency _agency({
  bool isOpen = true,
  String? opensAt = '08:00',
  String? closesAt = '17:00',
}) => Agency(
  id: 'ag-1',
  name: 'Agence Centre',
  address: 'Bujumbura',
  waitingCount: 0,
  isOpen: isOpen,
  opensAt: opensAt,
  closesAt: closesAt,
);

Future<void> _pumpBadge(WidgetTester tester, Agency agency, DateTime now) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('fr'),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: appSupportedLocales,
      home: Scaffold(
        body: Center(child: AgencyOpeningBadge(agency: agency, now: now)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('agencyOpeningAt', () {
    test('pendant les heures, l’agence est ouverte jusqu’à la fermeture', () {
      final opening = agencyOpeningAt(_agency(), DateTime(2026, 12, 2, 10, 30));

      expect(opening.state, AgencyOpeningState.open);
      expect(opening.hour, '17:00');
    });

    test('avant l’ouverture, la réouverture du jour est annoncée', () {
      final opening = agencyOpeningAt(_agency(), DateTime(2026, 12, 2, 6, 15));

      expect(opening.state, AgencyOpeningState.closedUntil);
      expect(opening.hour, '08:00');
    });

    test('après la fermeture, l’heure d’ouverture reste annoncée', () {
      // C'est exactement le cas du ticket fantôme : 18h14 pour une agence
      // qui ferme à 17h.
      final opening = agencyOpeningAt(_agency(), DateTime(2026, 12, 2, 18, 14));

      expect(opening.state, AgencyOpeningState.closedUntil);
      expect(opening.hour, '08:00');
    });

    test('l’heure de fermeture pile est déjà fermée', () {
      final opening = agencyOpeningAt(_agency(), DateTime(2026, 12, 2, 17, 0));

      expect(opening.state, AgencyOpeningState.closedUntil);
    });

    test('une fermeture décidée par l’administrateur est respectée', () {
      final opening = agencyOpeningAt(
        _agency(isOpen: false),
        DateTime(2026, 12, 2, 10, 0),
      );

      // Fermée alors que les horaires disent ouvert : panne ou fermeture
      // exceptionnelle. On n'invente pas d'heure de réouverture.
      expect(opening.state, AgencyOpeningState.closed);
      expect(opening.hour, isNull);
    });

    test('un créneau de nuit est géré', () {
      final night = _agency(opensAt: '22:00', closesAt: '02:00');

      expect(
        agencyOpeningAt(night, DateTime(2026, 12, 2, 23, 30)).state,
        AgencyOpeningState.open,
      );
      expect(
        agencyOpeningAt(night, DateTime(2026, 12, 2, 1, 30)).state,
        AgencyOpeningState.open,
      );
      final afternoon = agencyOpeningAt(night, DateTime(2026, 12, 2, 15, 0));
      expect(afternoon.state, AgencyOpeningState.closedUntil);
      expect(afternoon.hour, '22:00');
    });

    test('sans horaires, le drapeau du serveur tranche', () {
      final open = agencyOpeningAt(
        _agency(opensAt: null, closesAt: null),
        DateTime(2026, 12, 2, 3, 0),
      );
      expect(open.state, AgencyOpeningState.open);
      expect(open.hour, isNull);

      final closed = agencyOpeningAt(
        _agency(opensAt: null, closesAt: null, isOpen: false),
        DateTime(2026, 12, 2, 3, 0),
      );
      expect(closed.state, AgencyOpeningState.closed);
    });

    test('des horaires illisibles ne bloquent pas l’affichage', () {
      final opening = agencyOpeningAt(
        _agency(opensAt: '8h', closesAt: 'n/a'),
        DateTime(2026, 12, 2, 10, 0),
      );

      expect(opening.state, AgencyOpeningState.open);
      expect(opening.hour, isNull);
    });
  });

  group('AgencyOpeningBadge', () {
    testWidgets('affiche l’heure de fermeture quand l’agence est ouverte', (
      tester,
    ) async {
      await _pumpBadge(tester, _agency(), DateTime(2026, 12, 2, 10, 0));

      expect(find.text('Ouverte · ferme à 17:00'), findsOneWidget);
    });

    testWidgets('affiche l’heure de réouverture quand elle est fermée', (
      tester,
    ) async {
      await _pumpBadge(tester, _agency(), DateTime(2026, 12, 2, 18, 14));

      expect(find.text('Fermée · ouvre à 08:00'), findsOneWidget);
    });
  });
}
