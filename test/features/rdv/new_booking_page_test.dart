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
import 'package:tonde/features/rdv/domain/booking_service.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/data/mock_booking_service.dart';
import 'package:tonde/features/rdv/data/mock_slot_service.dart';
import 'package:tonde/features/rdv/data/slot_service_provider.dart';
import 'package:tonde/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tonde/features/rdv/presentation/controllers/booking_flow_controller.dart';
import 'package:tonde/features/rdv/presentation/pages/booking_calendar_page.dart';
import 'package:tonde/features/rdv/presentation/pages/new_booking_page.dart';
import 'package:tonde/features/rdv/presentation/rdv_clock_provider.dart';

import '../../helpers/fakes.dart';
import '../../helpers/screen.dart';

/// Horloge figée des tests : un jeudi de décembre, pendant les heures
/// d'agence. Le calendrier s'ouvre ainsi sur un mois et un jour ouvré
/// constants, et les libellés « aujourd'hui » / « demain » sont stables.
final DateTime _fixedNow = DateTime(2026, 12, 17, 9, 30);

const _user = User(
  id: 'u-rdv-page',
  name: 'Jospin Kanani',
  email: 'jospin@example.com',
  organization: 'org-horizon',
);

/// Service de réservation qui refuse tout : il simule un créneau devenu
/// indisponible entre la consultation et la confirmation.
class _ConflictBookingService implements BookingService {
  const _ConflictBookingService();

  @override
  Future<List<Booking>> myBookings(String organizationId) async => const [];

  @override
  Future<Booking> book({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required String slotId,
    String? visitorLabel,
  }) async => throw const BookingConflictException('Créneau indisponible');

  @override
  Future<void> cancel(
    String organizationId,
    String bookingId, {
    String? reason,
  }) async {}
}

List<Override> _overrides() => [
  rdvClockProvider.overrideWithValue(() => _fixedNow),
  organizationRepositoryProvider.overrideWithValue(
    MockOrganizationRepository(latency: Duration.zero),
  ),
  authServiceProvider.overrideWithValue(FakeAuthService(current: _user)),
  slotServiceProvider.overrideWithValue(
    MockSlotService(latency: Duration.zero),
  ),
  bookingServiceProvider.overrideWithValue(
    MockBookingService(latency: Duration.zero),
  ),
];

Future<void> _pumpPage(
  WidgetTester tester, {
  List<Override>? overrides,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides ?? _overrides(),
      child: MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: appSupportedLocales,
        home: const Scaffold(
          body: _LoadingHost(child: NewBookingPage()),
        ),
      ),
    ),
  );
  // authControllerProvider est async :
  // - 1er pump : l'identité se résout.
  // - 2e pump : loadAgencies (async, latency zéro) met à jour le state.
  // - pumpAndSettle : stabilise le widget avec les agences chargées.
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

/// Host de test : suit l'identité async et déclenche loadAgencies dès que
/// l'organisation est connue. Permet de tester le flux de réservation de
/// manière déterministe, indépendamment du timing async du widget.
class _LoadingHost extends ConsumerWidget {
  const _LoadingHost({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    if (auth.value?.organization != null) {
      Future.microtask(() {
        final st = ref.read(bookingFlowControllerProvider);
        if (st.agencies.isEmpty && !st.isLoadingAgencies) {
          ref.read(bookingFlowControllerProvider.notifier).loadAgencies();
        }
      });
    }
    return child;
  }
}

/// Fait défiler la `ListView` de la page jusqu'à rendre un texte visible.
///
/// La page est une `ListView` paresseuse : sur une surface de téléphone
/// (390×844), les étapes suivantes la ligne de flottaison ne sont pas
/// construites tant qu'on n'a pas défilé. Sans ce défilement, les tests
/// cherchent des widgets qui n'existent pas encore dans l'arbre.
Future<void> _scrollToText(WidgetTester tester, String label) async {
  await tester.scrollUntilVisible(
    find.text(label),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

/// Fait défiler la page jusqu'à l'étape 4 (créneaux).
Future<void> _scrollToSlots(WidgetTester tester) =>
    _scrollToText(tester, '09:00');

/// Parcours jusqu'au choix du créneau : agence → service → date → créneau.
Future<void> _goToSlot(
  WidgetTester tester, {
  List<Override>? overrides,
}) async {
  await _pumpPage(tester, overrides: overrides);
  await tester.tap(find.text('Agence Bujumbura Centre'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Ouverture de compte'));
  await tester.pumpAndSettle();
  // Choisir une date pour charger les créneaux (étape 3 sous la ligne de
  // flottaison une fois le service sélectionné).
  await _scrollToText(tester, 'Choisir une date');
  await tester.tap(find.text('Choisir une date'));
  await tester.pumpAndSettle();
  // Le calendrier mensuel s'ouvre : on choisit un jour ouvré puis on valide.
  // Le bouton « Continuer » du calendrier est distingué de celui de l'étape 4,
  // resté dans l'arbre sous la route poussée.
  await tester.tap(find.text('18'));
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(BookingCalendarPage),
      matching: find.text('Continuer'),
    ),
  );
  await tester.pumpAndSettle();
  await _scrollToSlots(tester);
}

void main() {
  setUp(usePhoneSurfaceForEachTest);

  testWidgets(
      'le flux complet : agence → service → date → créneau → récapitulatif → confirmation',
      (WidgetTester tester) async {
    await _goToSlot(tester);

    // Étape 4 : le créneau de 09 h 00 est proposé, le complet est signalé.
    expect(find.text('09:00'), findsWidgets);
    expect(find.text('Complet'), findsOneWidget);

    // Choisir le créneau ne réserve pas : il active « Continuer ».
    await tester.tap(find.text('09:00').first);
    await tester.pumpAndSettle();
    await _scrollToText(tester, 'Continuer');
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    // Étape 5 : le récapitulatif reprend les quatre choix.
    await _scrollToText(tester, 'Récapitulatif');
    expect(find.text('Récapitulatif'), findsOneWidget);
    expect(find.text('Agence Bujumbura Centre'), findsOneWidget);
    expect(find.text('Ouverture de compte'), findsOneWidget);

    // Étape 6 : la confirmation crée le rendez-vous.
    await _scrollToText(tester, 'Confirmer le rendez-vous');
    await tester.tap(find.text('Confirmer le rendez-vous'));
    await tester.pumpAndSettle();

    expect(find.text('Réservation confirmée'), findsOneWidget);
    expect(find.textContaining('Créneau :'), findsOneWidget);
    expect(find.text('OK'), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Réservation confirmée'), findsNothing);
  });

  testWidgets('un créneau complet reste affiché mais non sélectionnable',
      (WidgetTester tester) async {
    await _goToSlot(tester);

    await _scrollToText(tester, 'Complet');
    expect(find.textContaining('30 min'), findsWidgets);
    expect(find.text('Fermé'), findsNothing);
    // Le créneau complet n'ouvre pas le récapitulatif.
    await tester.tap(find.text('Complet'));
    await tester.pumpAndSettle();
    expect(find.text('Récapitulatif'), findsNothing);
  });

  testWidgets(
      'la confirmation reste inactive tant qu\'aucun créneau n\'est choisi',
      (WidgetTester tester) async {
    await _goToSlot(tester);

    final continueButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Continuer'),
    );
    expect(continueButton.enabled, isFalse);
  });

  testWidgets('revenir au choix du créneau depuis le récapitulatif',
      (WidgetTester tester) async {
    await _goToSlot(tester);
    await tester.tap(find.text('09:00').first);
    await tester.pumpAndSettle();
    await _scrollToText(tester, 'Continuer');
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    expect(find.text('Récapitulatif'), findsOneWidget);

    await tester.tap(find.text('Retour'));
    await tester.pumpAndSettle();
    expect(find.text('Récapitulatif'), findsNothing);
    // Retour à la liste des créneaux, remontée au début de la page.
    await _scrollToText(tester, '09:00');
    expect(find.text('09:00'), findsWidgets);
  });

  testWidgets('un conflit de réservation ramène à la liste des créneaux',
      (WidgetTester tester) async {
    final conflictOverrides = [
      rdvClockProvider.overrideWithValue(() => _fixedNow),
      organizationRepositoryProvider.overrideWithValue(
        MockOrganizationRepository(latency: Duration.zero),
      ),
      authServiceProvider.overrideWithValue(FakeAuthService(current: _user)),
      slotServiceProvider.overrideWithValue(
        MockSlotService(latency: Duration.zero),
      ),
      bookingServiceProvider.overrideWithValue(
        const _ConflictBookingService(),
      ),
    ];
    await _goToSlot(tester, overrides: conflictOverrides);
    await tester.tap(find.text('09:00').first);
    await tester.pumpAndSettle();
    await _scrollToText(tester, 'Continuer');
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    await _scrollToText(tester, 'Confirmer le rendez-vous');
    await tester.tap(find.text('Confirmer le rendez-vous'));
    await tester.pumpAndSettle();

    // Pas d'écran de confirmation : on revient aux créneaux, avec le jour
    // rechargé pour montrer l'état réel de la file.
    expect(find.text('Réservation confirmée'), findsNothing);
    expect(find.text('Récapitulatif'), findsNothing);
    expect(find.textContaining('Créneau indisponible'), findsOneWidget);
    await _scrollToText(tester, '09:00');
    expect(find.text('09:00'), findsWidgets);
  });

  testWidgets('affiche l\'état vide sans agence', (WidgetTester tester) async {
    // Compte sans organisation : aucune agence ne peut être chargée.
    final noOrgUser = _user.copyWith(organization: null, clearOrganization: true);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          rdvClockProvider.overrideWithValue(() => _fixedNow),
          organizationRepositoryProvider.overrideWithValue(
            MockOrganizationRepository(latency: Duration.zero),
          ),
          authServiceProvider.overrideWithValue(FakeAuthService(current: noOrgUser)),
          slotServiceProvider.overrideWithValue(
    MockSlotService(latency: Duration.zero),
  ),
          bookingServiceProvider.overrideWithValue(
            MockBookingService(latency: Duration.zero),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('fr'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: appSupportedLocales,
          home: const Scaffold(body: NewBookingPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle réservation'), findsOneWidget);
    expect(find.textContaining('Aucune agence'), findsOneWidget);
  });
}
