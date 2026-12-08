import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/core/offline/local_cache.dart';
import 'package:tonde/core/offline/local_cache_provider.dart';
import 'package:tonde/features/dashboard/presentation/pages/tickets_tab.dart';
import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/organizations/domain/entities/organization.dart';
import 'package:tonde/features/tickets/data/cached_ticket_service.dart';
import 'package:tonde/features/tickets/data/ticket_codec.dart';
import 'package:tonde/features/tickets/data/ticket_service_provider.dart';
import 'package:tonde/features/tickets/data/visit_history_repository.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';

import '../../helpers/fakes.dart';

const _organization = Organization(
  id: 'org-1',
  name: 'Banque Horizon',
  type: OrganizationType.bank,
);
const _agency = Agency(
  id: 'ag-1',
  name: 'Agence Centre',
  address: "Boulevard de l'Uprona",
  waitingCount: 4,
);
const _service = AgencyService(
  id: 'ag-1-account',
  name: 'Ouverture de compte',
  waitingCount: 4,
);

Ticket _visit({
  String id = 't-1',
  String number = 'A-001',
  TicketStatus status = TicketStatus.done,
  String agencyName = 'Agence Centre',
  String? serviceName = 'Caisse',
  DateTime? issuedAt,
  DateTime? calledAt,
  DateTime? doneAt,
}) => Ticket(
  id: id,
  number: number,
  position: 0,
  estimatedMinutes: null,
  organizationId: 'org-1',
  organizationName: 'Banque Horizon',
  agencyId: 'ag-1',
  agencyName: agencyName,
  serviceName: serviceName,
  status: status,
  issuedAt: issuedAt,
  calledAt: calledAt,
  doneAt: doneAt,
);

void main() {
  group('Fusion du journal', () {
    test('le serveur fait foi sur le statut sans effacer les noms locaux', () {
      final local = [
        _visit(status: TicketStatus.cancelled, serviceName: 'Caisse'),
      ];
      final remote = [
        _visit(
          agencyName: '',
          serviceName: null,
          doneAt: DateTime.utc(2026, 12, 8, 10),
        ),
      ];

      final merged = mergeVisits(local: local, remote: remote);

      expect(merged, hasLength(1));
      expect(merged.single.status, TicketStatus.done);
      expect(merged.single.agencyName, 'Agence Centre');
      expect(merged.single.serviceName, 'Caisse');
      expect(merged.single.doneAt, DateTime.utc(2026, 12, 8, 10));
    });

    test('un ticket encore actif côté serveur n est pas un passage', () {
      final merged = mergeVisits(
        local: [_visit(status: TicketStatus.cancelled)],
        remote: [_visit(status: TicketStatus.absent)],
      );
      expect(merged, isEmpty);
    });

    test('du plus récent au plus ancien, plafonné', () {
      final remote = [
        for (var index = 0; index < VisitHistoryRepository.capacity + 5; index++)
          _visit(
            id: 't-$index',
            number: 'A-$index',
            doneAt: DateTime.utc(2026, 1, 1).add(Duration(hours: index)),
          ),
      ];

      final merged = mergeVisits(local: const [], remote: remote);

      expect(merged, hasLength(VisitHistoryRepository.capacity));
      expect(merged.first.id, 't-${VisitHistoryRepository.capacity + 4}');
      expect(
        merged.first.doneAt!.isAfter(merged.last.doneAt!),
        isTrue,
      );
    });
  });

  group('Journal local', () {
    test('un ticket qui disparaît du serveur entre dans « Mes passages »',
        () async {
      final cache = MemoryLocalCache();
      final remote = FakeTicketService();
      final service = CachedTicketService(
        remote: remote,
        cache: cache,
        isOnline: () => true,
      );
      final created = await service.createTicket(
        organization: _organization,
        agency: _agency,
        service: _service,
      );
      await service.rememberLocally(
        created.copyWith(status: TicketStatus.serving),
      );

      remote.ticket = null;
      expect(await service.activeTicket(), isNull);

      final visits = await VisitHistoryRepository(cache: cache).cached();
      expect(visits, hasLength(1));
      // Arrivé au guichet : il a été servi.
      expect(visits.single.status, TicketStatus.done);
      expect(visits.single.agencyName, _agency.name);
      expect(visits.single.serviceName, _service.name);
    });

    test('une annulation est notée « annulée », avec son heure', () async {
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

      final visits = await VisitHistoryRepository(cache: cache).cached();
      expect(visits.single.status, TicketStatus.cancelled);
      expect(visits.single.doneAt, isNotNull);
    });

    test('sans backend, refresh rend le journal local', () async {
      final cache = MemoryLocalCache();
      await VisitHistoryRepository.record(cache, _visit());
      final visits = await VisitHistoryRepository(cache: cache).refresh();
      expect(visits.single.id, 't-1');
    });
  });

  group('Onglet Tickets', () {
    Future<void> pump(WidgetTester tester, LocalCache cache) async {
      final container = ProviderContainer(
        overrides: [
          localCacheProvider.overrideWithValue(cache),
          ticketServiceProvider.overrideWithValue(FakeTicketService()),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('fr'),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: appSupportedLocales,
            home: const Scaffold(body: TicketsTab()),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('les passages s affichent, avec l attente réelle et la moyenne',
        (tester) async {
      final cache = MemoryLocalCache();
      final issued = DateTime(2026, 12, 8, 9);
      await cache.write(VisitHistoryRepository.key, [
        ticketToJson(
          _visit(
            id: 't-2',
            number: 'B-014',
            issuedAt: issued,
            calledAt: issued.add(const Duration(minutes: 30)),
            doneAt: issued.add(const Duration(minutes: 40)),
          ),
        ),
        ticketToJson(
          _visit(
            id: 't-1',
            number: 'B-002',
            issuedAt: issued.subtract(const Duration(days: 1)),
            calledAt: issued
                .subtract(const Duration(days: 1))
                .add(const Duration(minutes: 10)),
            doneAt: issued
                .subtract(const Duration(days: 1))
                .add(const Duration(minutes: 15)),
          ),
        ),
        ticketToJson(
          _visit(
            id: 't-0',
            number: 'C-100',
            status: TicketStatus.cancelled,
            issuedAt: issued.subtract(const Duration(days: 2)),
          ),
        ),
      ]);

      await pump(tester, cache);

      expect(find.text('Mes passages'), findsOneWidget);
      expect(find.text('B-014 · Caisse'), findsOneWidget);
      expect(find.text('30 min d\'attente'), findsOneWidget);
      expect(find.text('10 min d\'attente'), findsOneWidget);
      expect(find.text('Annulé'), findsOneWidget);
      // (30 + 10) / 2 : seuls les passages servis et datés comptent.
      expect(find.text('Attente moyenne : 20 min'), findsOneWidget);
    });

    testWidgets('sans passage, l onglet reste une invitation', (tester) async {
      await pump(tester, MemoryLocalCache());
      expect(find.text('Mes passages'), findsNothing);
      expect(find.text('Prendre un ticket'), findsOneWidget);
    });
  });
}
