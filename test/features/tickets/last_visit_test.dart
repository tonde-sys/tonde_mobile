import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/core/offline/local_cache.dart';
import 'package:tonde/core/offline/local_cache_provider.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/features/auth/domain/user.dart';
import 'package:tonde/features/dashboard/presentation/pages/home_tab.dart';
import 'package:tonde/features/organizations/data/repositories/mock_organization_repository.dart';
import 'package:tonde/features/organizations/data/repositories/organization_repository_provider.dart';
import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/organizations/domain/entities/organization.dart';
import 'package:tonde/features/tickets/data/cached_ticket_service.dart';
import 'package:tonde/features/tickets/data/ticket_service_provider.dart';
import 'package:tonde/features/tickets/domain/entities/last_visit.dart';
import 'package:tonde/features/tickets/presentation/pages/ticket_page.dart';
import 'package:tonde/features/tracking/data/queue_tracking_service_provider.dart';

import '../../helpers/fakes.dart';

const _organization = Organization(
  id: 'org-horizon',
  name: 'Banque Horizon',
  type: OrganizationType.bank,
);

const _agency = Agency(
  id: 'hor-1',
  name: 'Agence Bujumbura Centre',
  address: "Boulevard de l'Uprona",
  waitingCount: 3,
);

const _service = AgencyService(
  id: 'hor-1-account',
  name: 'Ouverture de compte',
  waitingCount: 3,
);

const _visit = LastVisit(
  organizationId: 'org-horizon',
  organizationName: 'Banque Horizon',
  agencyId: 'hor-1',
  agencyName: 'Agence Bujumbura Centre',
  serviceId: 'hor-1-account',
  serviceName: 'Ouverture de compte',
);

const _user = User(id: 'u-1', name: 'Test', email: 'test@example.com');

void main() {
  group('LastVisit — enregistrement local', () {
    test('prendre un ticket retient etablissement, agence et service', () async {
      final cache = MemoryLocalCache();
      final service = CachedTicketService(
        remote: FakeTicketService(),
        cache: cache,
        isOnline: () => true,
      );

      await service.createTicket(
        organization: _organization,
        agency: _agency,
        service: _service,
      );

      expect(await CachedTicketService.readLastVisit(cache), _visit);
    });

    test('le raccourci survit a l annulation du ticket', () async {
      final cache = MemoryLocalCache();
      final service = CachedTicketService(
        remote: FakeTicketService(),
        cache: cache,
        isOnline: () => true,
      );
      await service.createTicket(
        organization: _organization,
        agency: _agency,
        service: _service,
      );

      await service.cancelTicket();

      expect(await service.cachedActiveTicket(), isNull);
      expect(await CachedTicketService.readLastVisit(cache), _visit);
    });

    test('un document incomplet est ignore', () {
      expect(LastVisit.fromJson(null), isNull);
      expect(LastVisit.fromJson(const {'organization_id': 'org-1'}), isNull);
      expect(LastVisit.fromJson(_visit.toJson()), _visit);
    });
  });

  group('Accueil — « Comme la derniere fois »', () {
    Future<ProviderContainer> pumpHome(
      WidgetTester tester, {
      LastVisit? visit,
    }) async {
      final cache = MemoryLocalCache();
      if (visit != null) {
        await cache.write(CachedTicketService.lastVisitKey, visit.toJson());
      }
      final container = ProviderContainer(
        overrides: [
          localCacheProvider.overrideWithValue(cache),
          organizationRepositoryProvider.overrideWithValue(
            MockOrganizationRepository(latency: Duration.zero),
          ),
          authServiceProvider.overrideWithValue(
            FakeAuthService(current: _user),
          ),
          ticketServiceProvider.overrideWithValue(FakeTicketService()),
          queueTrackingServiceProvider.overrideWithValue(
            StaticQueueTrackingService(),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TondeApp(),
        ),
      );
      await tester.pumpAndSettle();
      return container;
    }

    Finder inHome(Finder matching) =>
        find.descendant(of: find.byType(HomeTab), matching: matching);

    testWidgets('sans passage connu, pas de raccourci', (tester) async {
      await pumpHome(tester);

      expect(inHome(find.text('Same as last time')), findsNothing);
    });

    testWidgets('le dernier service mene a la prise de ticket en 1 toucher', (
      tester,
    ) async {
      await pumpHome(tester, visit: _visit);

      expect(inHome(find.text('Same as last time')), findsOneWidget);
      expect(inHome(find.text('Ouverture de compte')), findsOneWidget);
      expect(
        inHome(find.text('Banque Horizon · Agence Bujumbura Centre')),
        findsOneWidget,
      );

      await tester.ensureVisible(inHome(find.text('Same as last time')));
      await tester.pumpAndSettle();
      await tester.tap(inHome(find.text('Same as last time')));
      await tester.pumpAndSettle();

      // La confirmation du bon service est ouverte : il ne reste qu'à
      // confirmer.
      final page = tester.widget<TicketPage>(find.byType(TicketPage));
      expect(page.organizationId, 'org-horizon');
      expect(page.agencyId, 'hor-1');
      expect(page.serviceId, 'hor-1-account');
      expect(find.text('Take a ticket'), findsWidgets);
    });
  });
}
