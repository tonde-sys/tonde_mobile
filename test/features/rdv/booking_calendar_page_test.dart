import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/features/auth/domain/user.dart';
import 'package:tonde/features/organizations/data/repositories/mock_organization_repository.dart';
import 'package:tonde/features/organizations/data/repositories/organization_repository_provider.dart';
import 'package:tonde/features/rdv/data/booking_service_provider.dart';
import 'package:tonde/features/rdv/data/mock_booking_service.dart';
import 'package:tonde/features/rdv/data/mock_slot_service.dart';
import 'package:tonde/features/rdv/data/slot_service_provider.dart';
import 'package:tonde/features/rdv/domain/entities/slot.dart';
import 'package:tonde/features/rdv/domain/slot_service.dart';
import 'package:tonde/features/rdv/presentation/controllers/booking_flow_controller.dart';
import 'package:tonde/features/rdv/presentation/pages/booking_calendar_page.dart';
import 'package:tonde/features/rdv/presentation/rdv_clock_provider.dart';

import '../../helpers/fakes.dart';
import '../../helpers/screen.dart';

/// Horloge figée : jeudi 17 décembre 2026, pendant les heures d'agence.
/// Décembre 2026 compte donc des jours passés (1–16), un jour courant (17)
/// et des jours à venir — de quoi vérifier les trois états de la grille.
final DateTime _fixedNow = DateTime(2026, 12, 17, 9, 30);

const _user = User(
  id: 'u-rdv-calendar',
  name: 'Jospin Kanani',
  email: 'jospin@example.com',
  organization: 'org-horizon',
);

/// Aucun jour disponible : le calendrier doit l'afficher clairement plutôt que
/// de présenter une grille vide muette.
class _NoDateSlotService implements SlotService {
  @override
  Future<List<Slot>> availableSlots({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required DateTime date,
  }) async => const [];

  @override
  Future<Set<DateTime>?> availableDates({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required DateTime month,
  }) async => const <DateTime>{};
}

List<Override> _overrides({SlotService? slotService}) => [
  rdvClockProvider.overrideWithValue(() => _fixedNow),
  organizationRepositoryProvider.overrideWithValue(
    MockOrganizationRepository(latency: Duration.zero),
  ),
  authServiceProvider.overrideWithValue(FakeAuthService(current: _user)),
  slotServiceProvider.overrideWithValue(
    slotService ?? MockSlotService(latency: Duration.zero),
  ),
  bookingServiceProvider.overrideWithValue(
    MockBookingService(latency: Duration.zero),
  ),
];

/// Pompe le calendrier avec le flux déjà rempli (agence + service), comme dans
/// le parcours réel : l'en-tête de la page reprend alors ces deux choix.
Future<void> _pumpCalendar(
  WidgetTester tester, {
  SlotService? slotService,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: _overrides(slotService: slotService),
      child: MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: appSupportedLocales,
        home: const Scaffold(body: BookingCalendarPage()),
      ),
    ),
  );
  final container = ProviderScope.containerOf(
    tester.element(find.byType(BookingCalendarPage)),
  );
  final flow = container.read(bookingFlowControllerProvider.notifier);
  flow.loadAgencies();
  await tester.pumpAndSettle();
  final agencies = container.read(bookingFlowControllerProvider).agencies;
  if (agencies.isNotEmpty) {
    flow.selectAgency(agencies.first);
    await tester.pumpAndSettle();
  }
  final services = container.read(bookingFlowControllerProvider).services;
  if (services.isNotEmpty) {
    flow.selectService(services.first);
    await tester.pumpAndSettle();
  }
}

/// Le geste attaché à la case d'un jour du mois (`null` = case neutre).
VoidCallback? dayTap(WidgetTester tester, String day) =>
    tester
        .widget<GestureDetector>(
          find
              .ancestor(
                of: find.text(day),
                matching: find.byType(GestureDetector),
              )
              .first,
        )
        .onTap;

void main() {
  setUp(usePhoneSurfaceForEachTest);

  testWidgets('le calendrier affiche le mois et la date choisie', (
    tester,
  ) async {
    await _pumpCalendar(tester);

    expect(find.text('décembre 2026'), findsOneWidget);
    // Le flux est rempli : l'en-tête reprend l'agence et le service.
    expect(find.text('Agence Bujumbura Centre'), findsOneWidget);
    expect(find.text('Ouverture de compte'), findsOneWidget);
    // La date choisie est répétée en toutes lettres.
    expect(find.textContaining('Date choisie'), findsOneWidget);
    expect(find.textContaining('jeudi 17 décembre'), findsOneWidget);
  });

  testWidgets(
    'un jour ouvré est sélectionnable, un jour passé ne l\'est pas',
    (tester) async {
    await _pumpCalendar(tester);

    // Le 18 est un vendredi : proposé par le service fictif.
    await tester.tap(find.text('18'));
    await tester.pumpAndSettle();
    expect(find.textContaining('vendredi 18 décembre'), findsOneWidget);

    // Le 1er décembre est passé : sa case n'a aucun geste attaché.
    expect(dayTap(tester, '1'), isNull);
    expect(find.textContaining('vendredi 18 décembre'), findsOneWidget);
  });

  testWidgets('le mois précédent est verrouillé au mois courant', (
    tester,
  ) async {
    await _pumpCalendar(tester);

    // `find.byTooltip` remonte au widget `Tooltip`, pas au bouton : on
    // remonte donc à l'`IconButton` qui le porte.
    final previous = tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('Mois précédent'),
        matching: find.byType(IconButton),
      ),
    );
    expect(previous.onPressed, isNull);

    final next = tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('Mois suivant'),
        matching: find.byType(IconButton),
      ),
    );
    expect(next.onPressed, isNotNull);
  });

  testWidgets('un mois sans disponibilité affiche un état lisible', (
    tester,
  ) async {
    await _pumpCalendar(tester, slotService: _NoDateSlotService());

    expect(find.text('Aucune date disponible ce mois-ci.'), findsWidgets);
    // La grille reste affichée, neutralisée : aucune case n'est sélectionnable.
    expect(dayTap(tester, '18'), isNull);
    expect(dayTap(tester, '17'), isNull);
    expect(find.textContaining('jeudi 17 décembre'), findsOneWidget);
  });
}
