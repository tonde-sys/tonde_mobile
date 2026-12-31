import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/features/auth/domain/user.dart';
import 'package:tonde/features/organizations/data/repositories/mock_organization_repository.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/domain/entities/organization.dart';
import 'package:tonde/features/organizations/domain/repositories/organization_repository.dart';
import 'package:tonde/features/organizations/data/repositories/organization_repository_provider.dart';
import 'package:tonde/features/rdv/data/booking_service_provider.dart';
import 'package:tonde/features/rdv/data/mock_slot_service.dart';
import 'package:tonde/features/rdv/data/location_service.dart';
import 'package:tonde/features/rdv/data/rdv_device_actions.dart';
import 'package:tonde/features/rdv/data/slot_explorer_service_provider.dart';
import 'package:tonde/features/rdv/data/slot_service_provider.dart';
import 'package:tonde/features/rdv/domain/booking_service.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/domain/entities/slot.dart';
import 'package:tonde/features/rdv/domain/entities/slot_explorer_item.dart';
import 'package:tonde/features/rdv/domain/slot_explorer_service.dart';
import 'package:tonde/features/rdv/domain/slot_service.dart';
import 'package:tonde/features/rdv/presentation/controllers/rdv_tab_mode_provider.dart';
import 'package:tonde/features/dashboard/presentation/controllers/dashboard_tab_provider.dart';
import 'package:tonde/features/rdv/presentation/pages/new_booking_page.dart';
import 'package:tonde/features/tickets/data/ticket_service_provider.dart';
import 'package:tonde/features/tracking/data/queue_tracking_service_provider.dart';

import '../../helpers/fakes.dart';
import '../../helpers/screen.dart';

const _user = User(
  id: 'u-rdv-page',
  name: 'Jospin Kanani',
  email: 'jospin@example.com',
  phone: '+25779000001',
  organization: 'org-horizon',
);

class _RecordingBookingService implements BookingService {
  _RecordingBookingService({this.conflictCode});

  final String? conflictCode;
  int bookFullCalls = 0;
  String? lastName;
  String? lastPhone;
  String? lastNotes;
  String? lastClientActionId;

  @override
  Future<List<Booking>> myBookings(String organizationId) async => const [];

  @override
  Future<List<Booking>> myBookingsEverywhere() async => const [];

  @override
  Future<Booking> book({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required String slotId,
    String? visitorLabel,
  }) => bookFull(
    organizationId: organizationId,
    agencyId: agencyId,
    serviceId: serviceId,
    slotId: slotId,
    customerName: visitorLabel,
  );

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
  }) async {
    bookFullCalls++;
    lastName = customerName;
    lastPhone = customerPhone;
    lastNotes = notes;
    lastClientActionId = clientActionId;
    if (conflictCode != null) {
      throw BookingConflictException('Conflit simulé', code: conflictCode);
    }
    final start = DateTime.now().add(const Duration(hours: 3));
    return Booking(
      id: 'rdv-new-1',
      organizationId: organizationId,
      agencyId: agencyId,
      serviceId: serviceId,
      slotId: slotId,
      status: BookingStatus.confirmed,
      visitorLabel: customerName ?? visitorLabel,
      customerPhone: customerPhone,
      notes: notes,
      referenceCode: 'RDV-ABCDEF',
      slotStartAt: start.toIso8601String(),
      slotDurationMinutes: 30,
      createdAt: DateTime.now().toIso8601String(),
    );
  }

  @override
  Future<void> cancel(
    String organizationId,
    String bookingId, {
    String? reason,
  }) async {}

  @override
  Future<Booking> reschedule({
    required String organizationId,
    required String bookingId,
    required String newSlotId,
    String? reason,
  }) async => Booking(
    id: bookingId,
    organizationId: organizationId,
    agencyId: 'a',
    serviceId: 's',
    slotId: newSlotId,
    status: BookingStatus.confirmed,
  );

  @override
  Future<BookingConversion> convertToTicket({
    required String organizationId,
    required String bookingId,
  }) async => BookingConversion(
    booking: Booking(
      id: bookingId,
      organizationId: organizationId,
      agencyId: 'a',
      serviceId: 's',
      slotId: 'sl',
      status: BookingStatus.completed,
    ),
  );
}

class _FakeExplorerService implements SlotExplorerService {
  int subscribeCalls = 0;

  @override
  Future<List<SlotExplorerItem>> explore({
    String? query,
    String? sector,
    String window = 'all',
    List<String>? organizationIds,
    bool onlyPublished = false,
  }) async => const <SlotExplorerItem>[];

  @override
  Future<SlotAlert> subscribeAlert({
    required String organizationId,
    required String serviceId,
    String? branchId,
    DateTime? targetDate,
  }) async {
    subscribeCalls++;
    return SlotAlert(
      id: 'alert-1',
      orgId: organizationId,
      branchId: branchId ?? '',
      serviceId: serviceId,
      active: true,
    );
  }

  @override
  Future<List<SlotAlert>> myAlerts({bool activeOnly = true}) async => const [];

  @override
  Future<void> deleteAlert(String alertId) async {}
}

class _FakeCalendarAdder implements CalendarAdder {
  Booking? added;

  @override
  Future<bool> addBooking(Booking booking) async {
    added = booking;
    return true;
  }
}

class _FakeReceiptSharer implements ReceiptSharer {
  String? lastText;

  @override
  Future<void> shareReceipt(String text, {String? subject}) async {
    lastText = text;
  }
}

class _EmptySlotService implements SlotService {
  @override
  Future<List<Slot>> availableSlots({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required DateTime date,
  }) async => const <Slot>[];

  @override
  Future<Set<DateTime>?> availableDates({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required DateTime month,
  }) async => const <DateTime>{};
}

class _MorningAfternoonSlotService implements SlotService {
  @override
  Future<List<Slot>> availableSlots({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required DateTime date,
  }) async {
    Slot at(int h, int m) => Slot(
      id: 's-$h-$m',
      agencyId: agencyId,
      serviceId: serviceId,
      startAt: DateTime(
        date.year,
        date.month,
        date.day,
        h,
        m,
      ).toIso8601String(),
      durationMinutes: 30,
      capacity: 3,
      status: SlotStatus.open,
      remaining: 3,
      available: true,
    );
    return [at(9, 30), at(14, 0)];
  }

  @override
  Future<Set<DateTime>?> availableDates({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required DateTime month,
  }) async => const <DateTime>{};
}

List<Override> _baseOverrides({
  BookingService? bookingService,
  SlotService? slotService,
  _FakeExplorerService? explorer,
  _FakeCalendarAdder? calendar,
  _FakeReceiptSharer? sharer,
  User user = _user,
}) {
  return [
    organizationRepositoryProvider.overrideWithValue(
      const _RichOrgRepository(),
    ),
    authServiceProvider.overrideWithValue(FakeAuthService(current: user)),
    slotServiceProvider.overrideWithValue(
      slotService ?? MockSlotService(latency: Duration.zero),
    ),
    bookingServiceProvider.overrideWithValue(
      bookingService ?? _RecordingBookingService(),
    ),
    if (explorer != null)
      slotExplorerServiceProvider.overrideWithValue(explorer),
    if (calendar != null) calendarAdderProvider.overrideWithValue(calendar),
    if (sharer != null) receiptSharerProvider.overrideWithValue(sharer),
    ticketServiceProvider.overrideWithValue(FakeTicketService()),
    queueTrackingServiceProvider.overrideWithValue(
      StaticQueueTrackingService(),
    ),
    locationServiceProvider.overrideWithValue(const _NullLocationService()),
  ];
}

class _NullLocationService implements LocationService {
  const _NullLocationService();
  @override
  Future<GeoPoint?> currentPosition() async => null;
}

Future<void> _pumpPage(
  WidgetTester tester, {
  List<Override>? overrides,
  NewBookingPage page = const NewBookingPage(),
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides ?? _baseOverrides(),
      child: MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: appSupportedLocales,
        home: Scaffold(body: page),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

Future<void> _openStep2WithSlot(
  WidgetTester tester, {
  List<Override>? overrides,
}) async {
  await _pumpPage(tester, overrides: overrides);
  await tester.tap(find.text('Ouverture de compte').first);
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Continuer'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('09:00').first);
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Continuer'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(usePhoneSurfaceForEachTest);

  testWidgets(
    'Parcours A complet en 4 étapes avec calendrier, partage et mes RDV',
    (tester) async {
      final calendar = _FakeCalendarAdder();
      final sharer = _FakeReceiptSharer();
      final bookingService = _RecordingBookingService();

      await _pumpPage(
        tester,
        overrides: _baseOverrides(
          bookingService: bookingService,
          calendar: calendar,
          sharer: sharer,
        ),
      );

      // Étape 1 : l'institution et l'agence sont pré-sélectionnées, le service affiche sa durée.
      expect(find.text('1/4'), findsOneWidget);
      expect(find.text('Agence Bujumbura Centre'), findsWidgets);
      expect(find.textContaining('Durée moyenne'), findsWidgets);

      await tester.tap(find.text('Ouverture de compte').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Continuer'));
      await tester.pumpAndSettle();

      // Étape 2 : grille Matin / Après-midi et créneaux.
      expect(find.text('2/4'), findsOneWidget);
      expect(find.text('09:00'), findsOneWidget);
      expect(find.text('Complet'), findsOneWidget);

      await tester.tap(find.text('09:00'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Continuer'));
      await tester.pumpAndSettle();

      // Étape 3 : coordonnées préremplies et récapitulatif.
      expect(find.text('3/4'), findsOneWidget);
      expect(find.text('Vos informations'), findsOneWidget);
      expect(find.text('Jospin Kanani'), findsWidgets);

      await tester.enterText(
        find.byKey(const ValueKey('booking-phone-field')),
        '+257 79 111 222',
      );
      await tester.enterText(
        find.byKey(const ValueKey('booking-notes-field')),
        'Dossier complet',
      );
      await tester.tap(
        find.widgetWithText(FilledButton, 'Confirmer le rendez-vous'),
      );
      await tester.pumpAndSettle();

      // Étape 4 : confirmation, QR, référence et actions.
      expect(find.text('4/4'), findsOneWidget);
      expect(find.text('RDV confirmé'), findsWidgets);
      expect(find.textContaining('RDV-ABCDEF'), findsOneWidget);
      expect(bookingService.bookFullCalls, 1);
      expect(bookingService.lastPhone, '+257 79 111 222');
      expect(bookingService.lastNotes, 'Dossier complet');
      expect(bookingService.lastClientActionId, isNotNull);

      await tester.ensureVisible(
        find.byKey(const ValueKey('rdv-add-calendar')),
      );
      await tester.tap(find.byKey(const ValueKey('rdv-add-calendar')));
      await tester.pumpAndSettle();
      expect(calendar.added, isNotNull);

      await tester.ensureVisible(
        find.byKey(const ValueKey('rdv-share-receipt')),
      );
      await tester.tap(find.byKey(const ValueKey('rdv-share-receipt')));
      await tester.pumpAndSettle();
      expect(sharer.lastText, isNotNull);
      expect(sharer.lastText, contains('RDV-ABCDEF'));

      final container = ProviderScope.containerOf(
        tester.element(find.byType(NewBookingPage)),
      );
      container.read(rdvTabModeProvider.notifier).select(1);
      ScaffoldMessenger.of(
        tester.element(find.byType(NewBookingPage)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('rdv-view-my-rdv')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('rdv-view-my-rdv')));
      await tester.pumpAndSettle();
      expect(container.read(rdvTabModeProvider), 0);
      expect(container.read(dashboardTabProvider), 2);
    },
  );

  testWidgets('un créneau complet reste affiché mais non sélectionnable', (
    tester,
  ) async {
    await _pumpPage(tester);
    await tester.tap(find.text('Ouverture de compte').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Continuer'));
    await tester.pumpAndSettle();

    expect(find.text('Complet'), findsOneWidget);
    final before = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Continuer'),
    );
    expect(before.enabled, isFalse);

    await tester.tap(find.text('Complet'));
    await tester.pumpAndSettle();
    final after = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Continuer'),
    );
    expect(after.enabled, isFalse);
  });

  testWidgets('le retour depuis le récapitulatif revient aux créneaux', (
    tester,
  ) async {
    await _openStep2WithSlot(tester);
    expect(find.text('Vos informations'), findsOneWidget);

    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(find.text('Vos informations'), findsNothing);
    expect(find.text('09:00'), findsOneWidget);
  });

  testWidgets(
    'un conflit SLOT_FULL ramène aux créneaux avec un message clair',
    (tester) async {
      await _openStep2WithSlot(
        tester,
        overrides: _baseOverrides(
          bookingService: _RecordingBookingService(conflictCode: 'SLOT_FULL'),
        ),
      );
      await tester.tap(
        find.widgetWithText(FilledButton, 'Confirmer le rendez-vous'),
      );
      await tester.pumpAndSettle();

      expect(find.text('RDV confirmé'), findsNothing);
      expect(find.text('09:00'), findsOneWidget);
      expect(find.textContaining("Ce créneau vient d'être pris"), findsWidgets);
    },
  );

  testWidgets(
    'jour sans créneau : boutons ticket sur place et alerte de libération',
    (tester) async {
      final explorer = _FakeExplorerService();
      await _pumpPage(
        tester,
        overrides: _baseOverrides(
          slotService: _EmptySlotService(),
          explorer: explorer,
        ),
      );
      await tester.tap(find.text('Ouverture de compte').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Continuer'));
      await tester.pumpAndSettle();

      expect(
        find.text('Aucun créneau disponible cette semaine'),
        findsOneWidget,
      );
      expect(find.text('Prendre un ticket sur place'), findsOneWidget);

      await tester.ensureVisible(
        find.text('Me prévenir si un créneau se libère'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Me prévenir si un créneau se libère'));
      await tester.pumpAndSettle();
      expect(explorer.subscribeCalls, 1);
    },
  );

  testWidgets('grille sépare Matin et Après-midi', (tester) async {
    await _pumpPage(
      tester,
      overrides: _baseOverrides(slotService: _MorningAfternoonSlotService()),
    );
    await tester.tap(find.text('Ouverture de compte').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Continuer'));
    await tester.pumpAndSettle();

    expect(find.text('Matin'), findsOneWidget);
    expect(find.text('Après-midi'), findsOneWidget);
    // Onglet Matin actif par défaut, onglet Après-midi affiche ses horaires.
    expect(find.text('09:30'), findsOneWidget);
    expect(find.text('14:00'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('rdv-period-afternoon')));
    await tester.pumpAndSettle();
    expect(find.text('14:00'), findsOneWidget);
    expect(find.text('09:30'), findsNothing);
  });

  testWidgets('ouverture directe à l\'étape 2 avec initialSlot', (
    tester,
  ) async {
    final start = DateTime.now().add(const Duration(hours: 4));
    final slot = Slot(
      id: 'slot-direct',
      agencyId: 'hor-1',
      serviceId: 'sv-direct',
      startAt: start.toIso8601String(),
      durationMinutes: 30,
      capacity: 2,
      status: SlotStatus.open,
      remaining: 1,
      available: true,
    );
    await _pumpPage(
      tester,
      page: NewBookingPage(
        organizationId: 'org-horizon',
        agencyId: 'hor-1',
        serviceId: 'sv-direct',
        initialSlot: slot,
        initialService: const AgencyService(
          id: 'sv-direct',
          name: 'Service direct',
          waitingCount: 0,
          avgDurationMinutes: 25,
          requirements: 'Carte d identite',
        ),
      ),
    );

    expect(find.text('2/4'), findsOneWidget);
    expect(find.text('09:00'), findsWidgets);
    // Le créneau `initialSlot` est présélectionné même s'il ne fait pas partie
    // des horaires de la démo : le bouton Continuer est actif.
    final btn = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Continuer'),
    );
    expect(btn.enabled, isTrue);
  });

  testWidgets(
    'sans organisation rattachée, propose le choix d\'une institution',
    (tester) async {
      const noOrgUser = User(
        id: 'u-no-org',
        name: 'Visiteur',
        email: 'v@example.com',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: _baseOverrides(user: noOrgUser),
          child: const MaterialApp(
            locale: Locale('fr'),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: appSupportedLocales,
            home: Scaffold(body: NewBookingPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nouvelle réservation'), findsWidgets);
      expect(
        find.text('Sélectionnez une institution pour commencer'),
        findsOneWidget,
      );
      expect(find.text('Banque Horizon'), findsOneWidget);
    },
  );
}

class _RichOrgRepository implements OrganizationRepository {
  const _RichOrgRepository();
  static final _base = MockOrganizationRepository(latency: Duration.zero);

  @override
  Future<List<Organization>> fetchOrganizations() => _base.fetchOrganizations();

  @override
  Future<List<Agency>> fetchAgencies(String organizationId) =>
      _base.fetchAgencies(organizationId);

  @override
  Future<List<AgencyService>> fetchServices({
    required String organizationId,
    required String agencyId,
  }) async {
    final list = await _base.fetchServices(
      organizationId: organizationId,
      agencyId: agencyId,
    );
    return [
      for (final s in list)
        AgencyService(
          id: s.id,
          name: s.name,
          waitingCount: s.waitingCount,
          description: s.description,
          estimatedWaitMinutes: s.estimatedWaitMinutes,
          avgDurationMinutes: 20,
          requirements: s.name.contains('Ouverture')
              ? "Pièce d'identité"
              : s.requirements,
        ),
    ];
  }
}
