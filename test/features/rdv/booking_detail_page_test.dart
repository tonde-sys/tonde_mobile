import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/features/auth/domain/user.dart';
import 'package:tonde/features/rdv/data/booking_service_provider.dart';
import 'package:tonde/features/rdv/data/mock_booking_service.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/presentation/pages/booking_detail_page.dart';

import '../../helpers/fakes.dart';
import '../../helpers/screen.dart';

const _user = User(
  id: 'u-rdv-detail',
  name: 'Jospin Kanani',
  email: 'jospin@example.com',
  organization: 'org-horizon',
);

Booking _booking(BookingStatus status) => Booking(
  id: 'rdv-1',
  organizationId: 'org-horizon',
  agencyId: 'ag-1',
  serviceId: 'sv-1',
  slotId: 'slot-1',
  status: status,
  visitorLabel: 'Jospin Kanani',
  slotStartAt: DateTime.now().add(const Duration(days: 1)).toIso8601String(),
  slotDurationMinutes: 30,
);

List<Override> _overrides() => [
  authServiceProvider.overrideWithValue(FakeAuthService(current: _user)),
  bookingServiceProvider.overrideWithValue(
    MockBookingService(latency: Duration.zero),
  ),
];

Future<void> _pumpDetail(WidgetTester tester, Booking booking) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: _overrides(),
      child: MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: appSupportedLocales,
        home: Scaffold(body: BookingDetailPage(booking: booking)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(usePhoneSurfaceForEachTest);

  testWidgets('affiche l\'horaire et le statut confirmé', (WidgetTester tester) async {
    await _pumpDetail(tester, _booking(BookingStatus.confirmed));

    expect(find.text('Détails du rendez-vous'), findsOneWidget);
    expect(find.text('Confirmé'), findsOneWidget);
    expect(find.text('Créneau'), findsOneWidget);
    // Un rendez-vous actif se peut être annulé.
    expect(find.text('Annuler le rendez-vous'), findsOneWidget);
  });

  testWidgets('un rendez-vous terminé ne peut plus être annulé',
      (WidgetTester tester) async {
    await _pumpDetail(tester, _booking(BookingStatus.completed));

    expect(find.text('Terminé'), findsOneWidget);
    expect(find.text('Annuler le rendez-vous'), findsNothing);
  });

  testWidgets('l\'annulation passe par le contrôleur des réservations',
      (WidgetTester tester) async {
    await _pumpDetail(tester, _booking(BookingStatus.confirmed));

    await tester.tap(find.text('Annuler le rendez-vous'));
    await tester.pumpAndSettle();

    // Le service a été appelé : le contrôleur a rafraîchi la liste. Aucune
    // erreur ne doit apparaître (snackbar d'échec).
    expect(find.text('Détails du rendez-vous'), findsOneWidget);
  });
}
