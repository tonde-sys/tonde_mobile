// Captures de revue de design — Rendez-vous & créneaux (lot B).
// Voir flutter_test_config.dart. Ces tests ne vérifient rien : ils
// photographient les écrans RDV/créneaux avec les vraies polices et les
// données fictives du code (MockSlotService / MockBookingService /
// MockOrganizationRepository / FakeAuthService) — le même état démo que
// les captures existantes. Le workflow design-screenshots.yml régénère
// les goldens via `flutter test screenshots --update-goldens`.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/app/theme/app_theme.dart';
import 'package:tonde/core/config/app_config.dart';
import 'package:tonde/core/config/app_config_provider.dart';
import 'package:tonde/core/settings/settings_providers.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/features/auth/domain/user.dart';
import 'package:tonde/features/dashboard/presentation/pages/rendezvous_tab.dart';
import 'package:tonde/features/dashboard/presentation/widgets/tonde_navigation_bar.dart';
import 'package:tonde/features/organizations/data/repositories/mock_organization_repository.dart';
import 'package:tonde/features/organizations/data/repositories/organization_repository_provider.dart';
import 'package:tonde/features/rdv/data/booking_service_provider.dart';
import 'package:tonde/features/rdv/data/mock_booking_service.dart';
import 'package:tonde/features/rdv/data/mock_slot_service.dart';
import 'package:tonde/features/rdv/data/slot_service_provider.dart';
import 'package:tonde/features/rdv/domain/booking_service.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/domain/entities/slot.dart';
import 'package:tonde/features/rdv/domain/slot_service.dart';
import 'package:tonde/features/rdv/presentation/controllers/booking_flow_controller.dart';
import 'package:tonde/features/rdv/presentation/rdv_clock_provider.dart';
import 'package:tonde/features/rdv/presentation/pages/booking_detail_page.dart';
import 'package:tonde/features/rdv/presentation/pages/new_booking_page.dart';

import '../test/helpers/fakes.dart';

const _phone = Size(390, 844);
const _ratio = 2.0;

/// Horloge figée des captures : un jeudi de décembre, pendant les heures
/// d'agence. Les rendez-vous factices restent ainsi plausibles (journée,
/// 09 h 30) et la date affichée ne dépend pas du jour où on relance le
/// workflow.
final DateTime _fixedNow = DateTime(2026, 12, 17, 9, 30);

/// Compte connecté rattachée à une organisation : le flux RDV nécessite une
/// organisation pour charger agences, services et créneaux.
const _user = User(
  id: 'u-aline',
  name: 'Aline Niyonsaba',
  email: 'aline@example.com',
  organization: 'org-horizon',
);

/// Services fictifs de remplacement pour les états spécifiques (vide,
/// erreur réseau, jour sans créneau). Ce sont des fixtures de capture, pas
/// de la logique de production.
class _EmptyBookingService implements BookingService {
  @override
  Future<List<Booking>> myBookings(String organizationId) async => [];

  @override
  Future<Booking> book({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required String slotId,
    String? visitorLabel,
  }) async => throw const BookingConflictException('Aucune réservation');

  @override
  Future<void> cancel(
    String organizationId,
    String bookingId, {
    String? reason,
  }) async {}

  @override
  Future<List<Booking>> myBookingsEverywhere() async =>
      myBookings('org-horizon');

  @override
  Future<Booking> bookFull({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required String slotId,
    String? visitorLabel,
    String? customerName,
    String? customerPhone,
    String? notes,
    String? clientActionId,
  }) => book(
    organizationId: organizationId,
    agencyId: agencyId,
    serviceId: serviceId,
    slotId: slotId,
    visitorLabel: customerName ?? visitorLabel,
  );

  @override
  Future<Booking> reschedule({
    required String organizationId,
    required String bookingId,
    required String newSlotId,
    String? reason,
  }) async => throw const BookingConflictException('Indisponible');

  @override
  Future<BookingConversion> convertToTicket({
    required String organizationId,
    required String bookingId,
  }) async => throw const BookingConflictException('Indisponible');
}

class _FailingBookingService implements BookingService {
  @override
  Future<List<Booking>> myBookings(String organizationId) async =>
      throw Exception('Erreur réseau');

  @override
  Future<Booking> book({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required String slotId,
    String? visitorLabel,
  }) async => throw Exception('Erreur réseau');

  @override
  Future<void> cancel(
    String organizationId,
    String bookingId, {
    String? reason,
  }) async {}

  @override
  Future<List<Booking>> myBookingsEverywhere() async =>
      myBookings('org-horizon');

  @override
  Future<Booking> bookFull({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required String slotId,
    String? visitorLabel,
    String? customerName,
    String? customerPhone,
    String? notes,
    String? clientActionId,
  }) => book(
    organizationId: organizationId,
    agencyId: agencyId,
    serviceId: serviceId,
    slotId: slotId,
    visitorLabel: customerName ?? visitorLabel,
  );

  @override
  Future<Booking> reschedule({
    required String organizationId,
    required String bookingId,
    required String newSlotId,
    String? reason,
  }) async => throw const BookingConflictException('Indisponible');

  @override
  Future<BookingConversion> convertToTicket({
    required String organizationId,
    required String bookingId,
  }) async => throw const BookingConflictException('Indisponible');
}

class _FailingSlotService implements SlotService {
  @override
  Future<List<Slot>> availableSlots({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required DateTime date,
  }) async => throw Exception('Erreur réseau');

  @override
  Future<Set<DateTime>?> availableDates({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required DateTime month,
  }) async => throw Exception('Erreur réseau');
}

/// Un seul créneau, déjà complet.
class _FullSlotService implements SlotService {
  @override
  Future<List<Slot>> availableSlots({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required DateTime date,
  }) async {
    final day = DateTime(date.year, date.month, date.day, 9, 30);
    return [
      Slot(
        id: 'slot-full',
        agencyId: agencyId,
        serviceId: serviceId,
        startAt: day.toIso8601String(),
        durationMinutes: 30,
        capacity: 2,
        status: SlotStatus.open,
        remaining: 0,
        available: false,
      ),
    ];
  }

  @override
  Future<Set<DateTime>?> availableDates({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required DateTime month,
  }) async => const <DateTime>{};
}

/// Aucun créneau ce jour.
class _NoSlotService implements SlotService {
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

List<Override> _overrides({
  ThemeMode theme = ThemeMode.light,
  BookingService? bookingService,
  SlotService? slotService,
}) {
  final resolvedBooking =
      bookingService ??
      MockBookingService(latency: Duration.zero, clock: () => _fixedNow);
  if (resolvedBooking is MockBookingService) {
    // « Mes RDV » interroge myBookingsEverywhere (cross-institutions) qui ne
    // sème rien de lui-même : on amorce la démo comme myBookings(org) le fait.
    resolvedBooking.seedDemoBookings('org-horizon', 'hor-1', 'hor-1-account');
  }
  return [
    // Horloge figée : le calendrier ouvre sur le mois de la capture, pas sur
    // celui de la date d'exécution du workflow.
    rdvClockProvider.overrideWithValue(() => _fixedNow),
    appConfigProvider.overrideWithValue(
      AppConfig.parse(
        environmentName: 'dev',
        apiBaseUrlRaw: 'https://api.example.test',
        enableHttpLogging: false,
        passwordResetEnabled: true,
        emailVerificationEnabled: true,
        phoneOtpEnabled: true,
      ),
    ),
    organizationRepositoryProvider.overrideWithValue(
      MockOrganizationRepository(latency: Duration.zero),
    ),
    authServiceProvider.overrideWithValue(FakeAuthService(current: _user)),
    // États fictifs du code (lot B) : les mêmes mocks que l'application de démo.
    slotServiceProvider.overrideWithValue(
      slotService ?? MockSlotService(latency: Duration.zero),
    ),
    bookingServiceProvider.overrideWithValue(resolvedBooking),
    localeProvider.overrideWith(_FrenchLocale.new),
    themeModeProvider.overrideWith(() => _FixedTheme(theme)),
  ];
}

class _FrenchLocale extends LocaleNotifier {
  @override
  Locale? build() => const Locale('fr');
}

class _FixedTheme extends ThemeModeNotifier {
  _FixedTheme(this.mode);
  final ThemeMode mode;
  @override
  ThemeMode build() => mode;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  // Images d'assets : décodées hors de l'horloge factice.
  final images = find.byType(Image).evaluate().toList();
  for (final element in images) {
    final widget = element.widget as Image;
    await tester.runAsync(() => precacheImage(widget.image, element));
  }
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Héberge l'onglet Rendez-vous comme dans l'application.
///
/// `RendezvousTab` est un **corps d'onglet** : il n'a pas de `Scaffold`, c'est
/// `DashboardShell` qui peint le fond. Pomper l'onglet seul donne une capture
/// transparente, replaquée en noir à la relecture (titre sombre sur noir,
/// onglets illisibles). On le pose donc sur le même `Scaffold` que la coquille.
Future<void> _pumpTab(
  WidgetTester tester, {
  ThemeMode theme = ThemeMode.light,
  List<Override>? overrides,
}) {
  return _pumpApp(
    tester,
    const Scaffold(body: RendezvousTab()),
    overrides: overrides,
    theme: theme,
  );
}

/// Fait défiler la page jusqu'à rendre une section visible.
///
/// La page est une `ListView` paresseuse : sans défilement, les étapes sous
/// la ligne de flottaison n'apparaissent pas dans la capture.
Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await _settle(tester);
}

Future<void> _shot(WidgetTester tester, String name) async {
  await expectLater(
    find.byType(MaterialApp).first,
    matchesGoldenFile('goldens/$name.png'),
  );
  // Les invariants de flutter_test sont vérifiés avant le tearDown.
  debugDisableShadows = true;
}

/// Onglet « Mes RDV » posé avec le vrai dock Apple en bas pour montrer où se
/// place le bouton flottant (en pilule pendant 2 s, puis cercle).
Future<void> _pumpRdvWithDock(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: _overrides(),
      child: MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('fr'),
        supportedLocales: appSupportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: const RendezvousTab(),
          bottomNavigationBar: TondeNavigationBar(
            selectedIndex: 2,
            onDestinationSelected: (_) {},
            destinations: const [
              TondeNavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Accueil',
              ),
              TondeNavigationDestination(
                icon: Icon(Icons.confirmation_number_outlined),
                selectedIcon: Icon(Icons.confirmation_number),
                label: 'Tickets',
              ),
              TondeNavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month),
                label: 'Rendez-vous',
              ),
              TondeNavigationDestination(
                icon: Icon(Icons.headset_mic_outlined),
                selectedIcon: Icon(Icons.headset_mic),
                label: 'Assistance',
              ),
              TondeNavigationDestination(
                icon: Icon(Icons.menu),
                selectedIcon: Icon(Icons.menu),
                label: 'Plus',
              ),
            ],
          ),
        ),
      ),
    ),
  );
  final images = find.byType(Image).evaluate().toList();
  for (final element in images) {
    final widget = element.widget as Image;
    await tester.runAsync(() => precacheImage(widget.image, element));
  }
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _pumpApp(
  WidgetTester tester,
  Widget home, {
  List<Override>? overrides,
  ThemeMode theme = ThemeMode.light,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides ?? _overrides(theme: theme),
      child: MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: theme,
        locale: const Locale('fr'),
        // Sans `supportedLocales`, MaterialApp retombe sur en_US et les
        // libellés de l'application s'affichent en anglais dans les captures.
        supportedLocales: appSupportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        debugShowCheckedModeBanner: false,
        home: home,
      ),
    ),
  );
  await _settle(tester);
}

/// Construit un rendez-vous fictif (données du code) pour le détail.
Booking _booking({required BookingStatus status, String? cancelledAt}) {
  // Un jour ouvré à 09 h 30, comme dans les données fictives du dépôt.
  final start = status == BookingStatus.cancelled
      ? DateTime(2026, 12, 15, 10, 0)
      : DateTime(2026, 12, 18, 9, 30);
  return Booking(
    id: 'rdv-demo-${status.serverValue}',
    organizationId: 'org-horizon',
    agencyId: 'hor-1',
    serviceId: 'hor-1-account',
    slotId: 'slot-demo-1',
    status: status,
    visitorLabel: 'Aline Niyonsaba',
    slotStartAt: start.toIso8601String(),
    slotDurationMinutes: 30,
    reminderSentAt: status == BookingStatus.confirmed
        ? DateTime(2026, 12, 17, 8, 0).toIso8601String()
        : null,
    cancelledAt: cancelledAt,
    createdAt: DateTime(2026, 12, 16, 14, 0).toIso8601String(),
  );
}

/// Pilote le flux de nouvelle réservation jusqu'à l'état demandé.
/// `upToService` capture l'état des services ; sinon on va jusqu'aux créneaux.
///
/// Les méthodes du contrôleur sont asynchrones et contiennent des timers
/// (`Future.delayed` dans les mocks). Avec l'horloge factice de flutter_test,
/// ces timers ne se déclenchent qu'au `pump` : on ne peut pas `await`er ces
/// futurs directement (ça pendait, faisant planter le workflow au timeout).
/// On déclenche l'appel, puis on pumpe pour laisser l'horloge avancer.
Future<void> _driveFlow(
  WidgetTester tester, {
  bool upToAgency = false,
  bool upToService = false,
  bool upToDateStep = false,
  bool upToSlot = false,
}) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(NewBookingPage)),
  );
  final flow = container.read(bookingFlowControllerProvider.notifier);

  // Étape 1/4 : institution, agence et service.
  flow.loadAgencies();
  await _settle(tester);
  var state = container.read(bookingFlowControllerProvider);

  if (state.agencies.isNotEmpty) {
    flow.selectAgency(state.agencies.first);
    await _settle(tester);
  }

  if (upToAgency) return;

  state = container.read(bookingFlowControllerProvider);
  if (state.services.isNotEmpty) {
    flow.selectService(state.services.first);
    await _settle(tester);
  }

  if (upToService) return;

  // Étape 2/4 : Date et heure (via le CTA « Continuer » de la barre basse).
  await tester.tap(find.text('Continuer'));
  await _settle(tester);

  // Choisit un jour ouvré proche (lundi-vendredi) pour la grille d'horaires.
  final now = DateTime.now();
  var day = DateTime(now.year, now.month, now.day);
  while (day.weekday > DateTime.friday) {
    day = day.add(const Duration(days: 1));
  }
  flow.selectDate(day);
  await _settle(tester);

  if (upToDateStep) {
    return;
  }

  state = container.read(bookingFlowControllerProvider);
  for (final slot in state.slots) {
    if (slot.available) {
      flow.selectSlot(slot);
      await _settle(tester);
      break;
    }
  }

  if (upToSlot) return;
}

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.physicalSize = _phone * _ratio;
    view.devicePixelRatio = _ratio;
    debugDisableShadows = false;
  });

  testWidgets('rdv onglet rendez-vous', (tester) async {
    await _pumpTab(tester);
    await _shot(tester, 'rdv_list');
  });

  testWidgets('rdv bouton flottant pilule 2 s au-dessus du dock', (tester) async {
    await _pumpRdvWithDock(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await _shot(tester, 'rdv_fab_pill');
  });

  testWidgets('rdv bouton flottant cercle icône au-dessus du dock', (
    tester,
  ) async {
    await _pumpRdvWithDock(tester);
    await tester.pump(const Duration(milliseconds: 2600));
    await tester.pump(const Duration(milliseconds: 450));
    await _shot(tester, 'rdv_fab_circle');
  });

  testWidgets('rdv onglet rendez-vous sombre', (tester) async {
    await _pumpTab(tester, theme: ThemeMode.dark);
    await _shot(tester, 'rdv_list_dark');
  });

  testWidgets('rdv onglet rendez-vous vide', (tester) async {
    await _pumpTab(
      tester,
      overrides: _overrides(bookingService: _EmptyBookingService()),
    );
    await _shot(tester, 'rdv_list_empty');
  });

  testWidgets('rdv onglet rendez-vous historique', (tester) async {
    await _pumpTab(tester);
    // Bascule sur l'onglet Historique : le rendez-vous passé y apparaît.
    await tester.tap(find.text('Historique'));
    await _settle(tester);
    await _shot(tester, 'rdv_list_history');
  });

  testWidgets('rdv onglet rendez-vous erreur', (tester) async {
    await _pumpTab(
      tester,
      overrides: _overrides(bookingService: _FailingBookingService()),
    );
    await _shot(tester, 'rdv_list_error');
  });

  testWidgets('rdv nouveau rendez-vous agences', (tester) async {
    await _pumpApp(tester, const NewBookingPage());
    await _driveFlow(tester, upToAgency: true);
    await _shot(tester, 'new_booking_agencies');
  });

  testWidgets('rdv nouveau rendez-vous services', (tester) async {
    await _pumpApp(tester, const NewBookingPage());
    await _driveFlow(tester, upToService: true);
    await _reveal(tester, find.text('Ouverture de compte'));
    await _shot(tester, 'new_booking_services');
  });

  testWidgets('rdv nouveau rendez-vous créneaux', (tester) async {
    await _pumpApp(tester, const NewBookingPage());
    await _driveFlow(tester);
    await _reveal(tester, find.text('09:00'));
    await _shot(tester, 'new_booking_slots');
  });

  testWidgets('rdv calendrier de date', (tester) async {
    await _pumpApp(tester, const NewBookingPage());
    await _driveFlow(tester, upToDateStep: true);
    await _shot(tester, 'new_booking_calendar');
  });

  testWidgets('rdv calendrier de date onglet après-midi', (tester) async {
    await _pumpApp(tester, const NewBookingPage());
    await _driveFlow(tester, upToDateStep: true);
    await tester.tap(find.byKey(const ValueKey('rdv-period-afternoon')));
    await _settle(tester);
    await _shot(tester, 'new_booking_calendar_afternoon');
  });

  testWidgets('rdv calendrier de date sombre', (tester) async {
    await _pumpApp(tester, const NewBookingPage(), theme: ThemeMode.dark);
    await _driveFlow(tester, upToDateStep: true);
    await _shot(tester, 'new_booking_calendar_dark');
  });

  testWidgets('rdv nouveau rendez-vous créneaux sombre', (tester) async {
    await _pumpApp(tester, const NewBookingPage(), theme: ThemeMode.dark);
    await _driveFlow(tester);
    await _reveal(tester, find.text('09:00'));
    await _shot(tester, 'new_booking_slots_dark');
  });

  testWidgets('rdv créneau complet', (tester) async {
    await _pumpApp(
      tester,
      const NewBookingPage(),
      overrides: _overrides(slotService: _FullSlotService()),
    );
    await _driveFlow(tester);
    await _reveal(tester, find.text('Complet'));
    await _shot(tester, 'new_booking_slot_full');
  });

  testWidgets('rdv aucun créneau ce jour', (tester) async {
    await _pumpApp(
      tester,
      const NewBookingPage(),
      overrides: _overrides(slotService: _NoSlotService()),
    );
    await _driveFlow(tester);
    await _reveal(tester, find.text('Aucun créneau disponible cette semaine'));
    await _shot(tester, 'new_booking_no_slot');
  });

  testWidgets('rdv erreur réseau des créneaux', (tester) async {
    await _pumpApp(
      tester,
      const NewBookingPage(),
      overrides: _overrides(slotService: _FailingSlotService()),
    );
    await _driveFlow(tester);
    await _reveal(
      tester,
      find.text('Pas de connexion. Vérifiez votre réseau puis réessayez.'),
    );
    await _shot(tester, 'new_booking_slots_error');
  });

  testWidgets('rdv récapitulatif', (tester) async {
    await _pumpApp(tester, const NewBookingPage());
    await _driveFlow(tester, upToSlot: true);
    // Le bouton « Continuer » de la barre basse ouvre « Vos informations ».
    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    await _shot(tester, 'new_booking_review');
  });

  testWidgets('rdv confirmation', (tester) async {
    await _pumpApp(tester, const NewBookingPage());
    await _driveFlow(tester, upToSlot: true);
    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    await tester.tap(find.text('Confirmer le rendez-vous'));
    await _settle(tester);
    await _shot(tester, 'new_booking_success');
  });

  testWidgets('rdv détail confirmé', (tester) async {
    await _pumpApp(
      tester,
      BookingDetailPage(booking: _booking(status: BookingStatus.confirmed)),
    );
    await _shot(tester, 'booking_detail_confirmed');
  });

  testWidgets('rdv détail annulé', (tester) async {
    await _pumpApp(
      tester,
      BookingDetailPage(
        booking: _booking(
          status: BookingStatus.cancelled,
          cancelledAt: DateTime(2026, 12, 16, 16, 0).toIso8601String(),
        ),
      ),
    );
    await _shot(tester, 'booking_detail_cancelled');
  });
}
