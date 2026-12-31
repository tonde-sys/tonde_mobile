import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/features/auth/domain/user.dart';
import 'package:tonde/features/dashboard/presentation/controllers/dashboard_tab_provider.dart';
import 'package:tonde/features/dashboard/presentation/pages/rendezvous_tab.dart';
import 'package:tonde/features/organizations/data/repositories/mock_organization_repository.dart';
import 'package:tonde/features/organizations/data/repositories/organization_repository_provider.dart';
import 'package:tonde/features/rdv/data/booking_service_provider.dart';
import 'package:tonde/features/rdv/data/location_service.dart';
import 'package:tonde/features/rdv/data/mock_slot_service.dart';
import 'package:tonde/features/rdv/data/slot_explorer_service_provider.dart';
import 'package:tonde/features/rdv/data/slot_service_provider.dart';
import 'package:tonde/features/rdv/domain/booking_service.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/domain/entities/slot_explorer_item.dart';
import 'package:tonde/features/rdv/domain/slot_explorer_service.dart';
import 'package:tonde/features/rdv/presentation/pages/new_booking_page.dart';
import 'package:tonde/features/rdv/presentation/pages/service_slot_selector_page.dart';
import 'package:tonde/features/rdv/presentation/widgets/slots_explorer_view.dart';
import 'package:tonde/features/tickets/data/ticket_service_provider.dart';
import 'package:tonde/features/tracking/data/queue_tracking_service_provider.dart';

import '../../helpers/fakes.dart';
import '../../helpers/screen.dart';

const _user = User(
  id: 'u-rdv-tab',
  name: 'Aline Niyonsaba',
  email: 'aline@example.com',
);

SlotExplorerItem _explorerItem({
  String orgId = 'org-1',
  String orgName = 'Banque Horizon',
  String serviceId = 'sv-1',
  String sector = 'bank',
  int todayCount = 2,
  int weekCount = 6,
  String badge = 'open_today',
}) {
  final tomorrow = DateTime.now().add(const Duration(days: 1));
  final dateStr =
      '${tomorrow.year}-${tomorrow.month.toString().padLeft(2, '0')}-${tomorrow.day.toString().padLeft(2, '0')}';
  return SlotExplorerItem(
    orgId: orgId,
    organizationName: orgName,
    sector: sector,
    branchId: 'br-1',
    branchName: 'Agence Centre',
    serviceId: serviceId,
    serviceName: 'Ouverture de compte',
    todayCount: todayCount,
    tomorrowCount: 2,
    weekCount: weekCount,
    badge: badge,
    badgeLabel: badge,
    latitude: -3.3614,
    longitude: 29.3599,
    nextAvailable: NextSlotInfo(
      slotId: 'sl-1',
      date: todayCount > 0
          ? '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}'
          : dateStr,
      startTime: '09:30',
      endTime: '10:00',
      startAt: '${dateStr}T09:30:00+02:00',
      remaining: 2,
    ),
  );
}

class _FakeExplorerService implements SlotExplorerService {
  _FakeExplorerService({List<SlotExplorerItem>? items})
    : _source = items ?? [_explorerItem()];

  final List<SlotExplorerItem> _source;
  String? lastQuery;
  String? lastSector;
  String? lastWindow;
  List<String>? lastOrgIds;
  int subscribeCalls = 0;

  @override
  Future<List<SlotExplorerItem>> explore({
    String? query,
    String? sector,
    String window = 'all',
    List<String>? organizationIds,
    bool onlyPublished = false,
  }) async {
    lastQuery = query;
    lastSector = sector;
    lastWindow = window;
    lastOrgIds = organizationIds;
    return _source.where((it) {
      if (organizationIds != null &&
          organizationIds.isNotEmpty &&
          !organizationIds.contains(it.orgId)) {
        return false;
      }
      if (query != null &&
          query.isNotEmpty &&
          !it.organizationName.contains(query)) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<SlotAlert> subscribeAlert({
    required String organizationId,
    required String serviceId,
    String? branchId,
    DateTime? targetDate,
  }) async {
    subscribeCalls++;
    return SlotAlert(
      id: 'al-1',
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

class _FakeLocationService implements LocationService {
  _FakeLocationService(this.point);
  final GeoPoint? point;

  @override
  Future<GeoPoint?> currentPosition() async => point;
}

class _FakeBookingService implements BookingService {
  _FakeBookingService(this.initial);

  List<Booking> initial;
  int cancelCalls = 0;
  int convertCalls = 0;
  String? lastCancelOrgId;

  @override
  Future<List<Booking>> myBookings(String organizationId) async => initial;

  @override
  Future<List<Booking>> myBookingsEverywhere() async => List.of(initial);

  @override
  Future<Booking> book({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required String slotId,
    String? visitorLabel,
  }) => throw UnimplementedError();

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
  }) => throw UnimplementedError();

  @override
  Future<void> cancel(
    String organizationId,
    String bookingId, {
    String? reason,
  }) async {
    cancelCalls++;
    lastCancelOrgId = organizationId;
    initial = [
      for (final b in initial)
        b.id == bookingId ? b.copyWithStatus(BookingStatus.cancelled) : b,
    ];
  }

  @override
  Future<Booking> reschedule({
    required String organizationId,
    required String bookingId,
    required String newSlotId,
    String? reason,
  }) async => initial.firstWhere((b) => b.id == bookingId);

  @override
  Future<BookingConversion> convertToTicket({
    required String organizationId,
    required String bookingId,
  }) async {
    convertCalls++;
    final old = initial.firstWhere((b) => b.id == bookingId);
    final updated = old.copyWithStatus(
      BookingStatus.completed,
      linkedTicketId: 'tkt-777',
    );
    initial = [for (final b in initial) b.id == old.id ? updated : b];
    return BookingConversion(
      booking: updated,
      ticketId: 'tkt-777',
      ticketNumber: 'B-808',
      qrToken: 'qr-ticket-808',
    );
  }
}

List<Override> _overrides({
  BookingService? bookings,
  SlotExplorerService? explorer,
  LocationService? location,
}) {
  return [
    organizationRepositoryProvider.overrideWithValue(
      MockOrganizationRepository(latency: Duration.zero),
    ),
    authServiceProvider.overrideWithValue(FakeAuthService(current: _user)),
    bookingServiceProvider.overrideWithValue(
      bookings ?? _FakeBookingService(const []),
    ),
    slotExplorerServiceProvider.overrideWithValue(
      explorer ?? _FakeExplorerService(),
    ),
    slotServiceProvider.overrideWithValue(
      MockSlotService(latency: Duration.zero),
    ),
    locationServiceProvider.overrideWithValue(
      location ?? _FakeLocationService(null),
    ),
    ticketServiceProvider.overrideWithValue(FakeTicketService()),
    queueTrackingServiceProvider.overrideWithValue(
      StaticQueueTrackingService(),
    ),
  ];
}

Future<void> _pumpTab(WidgetTester tester, {List<Override>? overrides}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides ?? _overrides(),
      child: const MaterialApp(
        locale: Locale('fr'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: appSupportedLocales,
        home: Scaffold(body: RendezvousTab()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(usePhoneSurfaceForEachTest);

  testWidgets(
    'RendezvousTab : deux modes Mes RDV / Créneaux et carte complète',
    (tester) async {
      final now = DateTime.now();
      final start = now.hour < 23
          ? DateTime(now.year, now.month, now.day, 23, 30)
          : now.add(const Duration(minutes: 10));
      final booking = Booking(
        id: 'bk-1',
        organizationId: 'org-1',
        agencyId: 'br-1',
        serviceId: 'sv-1',
        slotId: 'sl-1',
        status: BookingStatus.confirmed,
        referenceCode: 'RDV-XYZ123',
        serviceName: 'Ouverture de compte',
        branchName: 'Agence Centre',
        organizationName: 'Banque Horizon',
        slotStartAt: start.toIso8601String(),
        slotDurationMinutes: 30,
        branchLatitude: -3.36,
        branchLongitude: 29.36,
      );

      await _pumpTab(
        tester,
        overrides: _overrides(bookings: _FakeBookingService([booking])),
      );

      expect(find.text('Mes RDV'), findsOneWidget);
      expect(find.text('Créneaux'), findsOneWidget);
      expect(find.text('Prendre un RDV'), findsOneWidget);
      expect(find.text('Ouverture de compte'), findsOneWidget);
      expect(find.text('Code RDV : RDV-XYZ123'), findsOneWidget);
      expect(find.text('Transformer en ticket à l\'arrivée'), findsOneWidget);
      if (booking.isToday) {
        expect(
          find.textContaining('Présentez-vous 10 min avant'),
          findsOneWidget,
        );
      }

      // Bascule vers Créneaux (explorateur B1).
      await tester.tap(find.text('Créneaux'));
      await tester.pumpAndSettle();
      expect(find.byType(SlotsExplorerView), findsOneWidget);
      expect(find.text('Banque Horizon'), findsOneWidget);
    },
  );

  testWidgets('Transformer en ticket affiche le vrai numéro de ticket', (
    tester,
  ) async {
    final booking = Booking(
      id: 'bk-1',
      organizationId: 'org-1',
      agencyId: 'br-1',
      serviceId: 'sv-1',
      slotId: 'sl-1',
      status: BookingStatus.confirmed,
      referenceCode: 'RDV-1',
      slotStartAt: DateTime.now()
          .add(const Duration(hours: 2))
          .toIso8601String(),
    );
    final service = _FakeBookingService([booking]);
    await _pumpTab(tester, overrides: _overrides(bookings: service));

    final btn = find.text('Transformer en ticket à l\'arrivée');
    await tester.ensureVisible(btn);
    await tester.pumpAndSettle();
    await tester.tap(btn);
    await tester.pumpAndSettle();

    expect(service.convertCalls, 1);
    expect(find.text('Ticket créé dans la file d\'attente'), findsOneWidget);
    expect(find.text('B-808'), findsOneWidget);

    await tester.tap(find.text('Voir mon ticket'));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(RendezvousTab)),
    );
    expect(container.read(dashboardTabProvider), DashboardTabNotifier.tickets);
  });

  testWidgets('Annuler une carte passe organizationId du RDV', (tester) async {
    final booking = Booking(
      id: 'bk-1',
      organizationId: 'org-autre',
      agencyId: 'br-1',
      serviceId: 'sv-1',
      slotId: 'sl-1',
      status: BookingStatus.confirmed,
      slotStartAt: DateTime.now()
          .add(const Duration(days: 2))
          .toIso8601String(),
    );
    final service = _FakeBookingService([booking]);
    await _pumpTab(tester, overrides: _overrides(bookings: service));

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Annuler').last);
    await tester.pumpAndSettle();

    expect(service.cancelCalls, 1);
    expect(service.lastCancelOrgId, 'org-autre');
  });

  testWidgets(
    'SlotsExplorerView : recherche debounce, chips, alerte et sélecteur',
    (tester) async {
      final explorer = _FakeExplorerService(
        items: [
          _explorerItem(),
          _explorerItem(
            orgId: 'org-2',
            orgName: 'Banque Autre',
            serviceId: 'sv-2',
            badge: 'full_week',
            todayCount: 0,
            weekCount: 0,
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: _overrides(explorer: explorer),
          child: const MaterialApp(
            locale: Locale('fr'),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: appSupportedLocales,
            home: Scaffold(body: SlotsExplorerView()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Mode par défaut hors fiche : cartes groupées par institution.
      expect(
        find.byKey(const ValueKey('institution-card-org-1')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('visit-org-org-1')), findsOneWidget);
      expect(find.text('Banque Horizon'), findsOneWidget);

      // Bascule sur le mode « Par service » depuis la feuille de filtres.
      await tester.tap(
        find.byKey(const ValueKey('slots-explorer-filter-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('view-mode-services')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('close-explorer-filters')));
      await tester.pumpAndSettle();

      expect(find.text('Créneaux ouverts'), findsWidgets);
      expect(find.text('Complet cette semaine'), findsOneWidget);
      expect(find.text("2 créneaux aujourd'hui"), findsOneWidget);

      // Recherche avec debounce (350 ms) : pas d'appel immédiat.
      await tester.enterText(
        find.byKey(const ValueKey('slots-explorer-search')),
        'Autre',
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(explorer.lastQuery, isNull);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(explorer.lastQuery, 'Autre');
      expect(find.text('Banque Autre'), findsOneWidget);
      expect(find.text('Banque Horizon'), findsNothing);

      // Réinitialise la recherche puis teste le filtre période Aujourd'hui.
      await tester.enterText(
        find.byKey(const ValueKey('slots-explorer-search')),
        '',
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('window-today')));
      await tester.pumpAndSettle();
      expect(explorer.lastWindow, 'today');
      await tester.tap(find.byKey(const ValueKey('window-today')));
      await tester.pumpAndSettle();
      expect(explorer.lastWindow, 'all');

      // Secteur Banque / Santé / Université (dans la feuille de filtres).
      await tester.tap(
        find.byKey(const ValueKey('slots-explorer-filter-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sector-university')));
      await tester.pumpAndSettle();
      expect(explorer.lastSector, 'university');
      await tester.tap(find.byKey(const ValueKey('close-explorer-filters')));
      await tester.pumpAndSettle();

      // Abonnement à une alerte sur la carte complète.
      await tester.ensureVisible(find.byKey(const ValueKey('alert-sv-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('alert-sv-2')));
      await tester.pumpAndSettle();
      expect(explorer.subscribeCalls, 1);
    },
  );

  testWidgets(
    'Proximité GPS réelle calcule et affiche la distance, et repli si refusée',
    (tester) async {
      final explorer = _FakeExplorerService();
      await tester.pumpWidget(
        ProviderScope(
          overrides: _overrides(
            explorer: explorer,
            location: _FakeLocationService(
              const GeoPoint(latitude: -3.3614, longitude: 29.3599),
            ),
          ),
          child: const MaterialApp(
            locale: Locale('fr'),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: appSupportedLocales,
            home: Scaffold(body: SlotsExplorerView()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> tapProximity() async {
        await tester.tap(
          find.byKey(const ValueKey('slots-explorer-filter-button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('filter-proximity')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('close-explorer-filters')));
        await tester.pumpAndSettle();
      }

      await tapProximity();
      expect(find.textContaining('0.0 km'), findsWidgets);

      // Repli gracieux quand le GPS ne renvoie rien.
      await tapProximity();

      await tester.pumpWidget(
        ProviderScope(
          overrides: _overrides(
            explorer: _FakeExplorerService(),
            location: _FakeLocationService(null),
          ),
          child: const MaterialApp(
            locale: Locale('fr'),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: appSupportedLocales,
            home: Scaffold(body: SlotsExplorerView()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('slots-explorer-filter-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('filter-proximity')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.text('Position indisponible — affichage sans distance'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Variante B2 : fixedOrganizationId restreint aux créneaux de l\'institution',
    (tester) async {
      final explorer = _FakeExplorerService(
        items: [
          _explorerItem(orgId: 'org-fix'),
          _explorerItem(
            orgId: 'org-other',
            orgName: 'Autre org',
            serviceId: 'sv-9',
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: _overrides(explorer: explorer),
          child: const MaterialApp(
            locale: Locale('fr'),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: appSupportedLocales,
            home: Scaffold(
              body: SlotsExplorerView(fixedOrganizationId: 'org-fix'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(explorer.lastOrgIds, ['org-fix']);
      expect(find.text('Autre org'), findsNothing);
      expect(find.byKey(const ValueKey('filter-my-orgs')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('open-slots-sv-1')));
      await tester.pumpAndSettle();
      expect(find.byType(ServiceSlotSelectorPage), findsOneWidget);
      expect(find.text('Choisir un créneau'), findsOneWidget);
    },
  );

  testWidgets(
    'flèche retour visible : revient à l\'accueil ou dépile la page',
    (tester) async {
      await _pumpTab(tester);
      final backButton = find.byKey(const ValueKey('rendezvous-back-button'));
      expect(backButton, findsOneWidget);
      final backSize = tester.getSize(backButton);
      expect(backSize.height, greaterThanOrEqualTo(44));

      // Contexte onglet principal (canPop == false) : sélectionne l'accueil.
      await tester.tap(backButton);
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(RendezvousTab)),
      );
      expect(container.read(dashboardTabProvider), 0);
    },
  );

  testWidgets(
    'mode Créneaux : en-tête compact sur une ligne et cartes sans double marge',
    (tester) async {
      await _pumpTab(tester);
      await tester.tap(find.text('Créneaux'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final cardFinder = find.byKey(const ValueKey('institution-card-org-1'));
      expect(cardFinder, findsOneWidget);
      final screenWidth = MediaQuery.sizeOf(
        tester.element(find.byType(RendezvousTab)),
      ).width;
      final cardRect = tester.getRect(cardFinder);
      // Marge unique de 16 px (et non 16 + 16 = 32 px comme avant).
      expect(cardRect.left, closeTo(16, 0.5));
      expect(cardRect.width, closeTo(screenWidth - 32, 0.5));

      // Le commutateur compact est sur la même ligne que le titre.
      final titleTop = tester.getTopLeft(find.text('Rendez-vous')).dy;
      final switchTop = tester.getTopLeft(find.text('Mes RDV')).dy;
      expect((titleTop - switchTop).abs(), lessThan(18));

      // Petit téléphone : pas de débordement non plus.
      tester.view.physicalSize = const Size(320, 640);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Mes RDV : bouton flottant pilule 2 s puis cercle icône seul en bas à droite',
    (tester) async {
      final booking = Booking(
        id: 'bk-fab',
        organizationId: 'org-1',
        agencyId: 'br-1',
        serviceId: 'sv-1',
        slotId: 'sl-1',
        status: BookingStatus.confirmed,
        serviceName: 'Ouverture de compte',
        slotStartAt: DateTime.now()
            .add(const Duration(hours: 3))
            .toIso8601String(),
      );
      await _pumpTab(
        tester,
        overrides: _overrides(bookings: _FakeBookingService([booking])),
      );

      final fab = find.byKey(const ValueKey('rdv-new-cta'));
      expect(fab, findsOneWidget);
      final pillWidth = tester.getSize(fab).width;
      expect(pillWidth, greaterThan(150));

      // Positionné en bas à droite (plus de gros bouton pleine largeur en haut).
      final screenSize =
          tester.view.physicalSize / tester.view.devicePixelRatio;
      final rect = tester.getRect(fab);
      expect(rect.bottom, lessThanOrEqualTo(screenSize.height - 10));
      expect(rect.right, greaterThan(screenSize.width - 30));
      expect(rect.top, greaterThan(screenSize.height * 0.5));

      // Après 2 s + animation de repli : cercle de 54 px (icône seule).
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 450));
      final circleSize = tester.getSize(fab);
      expect(circleSize.width, closeTo(54, 0.5));
      expect(circleSize.height, closeTo(54, 0.5));

      // Retour sur l'onglet Rendez-vous : le libellé se réaffiche 2 s.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(RendezvousTab)),
      );
      container
          .read(dashboardTabProvider.notifier)
          .select(DashboardTabNotifier.tickets);
      await tester.pump();
      container
          .read(dashboardTabProvider.notifier)
          .select(DashboardTabNotifier.rendezvous);
      // 1re frame : livraison de l'écoute Riverpod + rebuild avec revealToken.
      await tester.pump();
      // 2e pump : animation d'expansion du libellé jusqu'au bout.
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.getSize(fab).width, closeTo(pillWidth, 1));

      // Clic sur le bouton flottant : ouvre Nouvelle réservation.
      await tester.tap(fab);
      await tester.pumpAndSettle();
      expect(find.byType(NewBookingPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
