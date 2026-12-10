import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/core/connectivity/connectivity_provider.dart';
import 'package:tonde/core/offline/local_cache.dart';
import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/organizations/domain/entities/organization.dart';
import 'package:tonde/features/tickets/data/cached_ticket_service.dart';
import 'package:tonde/features/tickets/data/ticket_codec.dart';
import 'package:tonde/features/tickets/data/ticket_service_provider.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';
import 'package:tonde/features/tickets/presentation/controllers/ticket_controller.dart';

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
  waitingCount: 3,
);

const _service = AgencyService(
  id: 'ag-1-account',
  name: 'Ouverture de compte',
  waitingCount: 3,
);

/// Copie locale complète, telle qu'écrite au moment de la prise de ticket.
final _local = Ticket(
  number: 'T-0042',
  position: 5,
  estimatedMinutes: 10,
  organizationId: 'org-1',
  organizationName: 'Banque Horizon',
  agencyId: 'ag-1',
  agencyName: 'Agence Centre',
  serviceId: 'ag-1-account',
  serviceName: 'Ouverture de compte',
  issuedAt: DateTime.utc(2026, 12, 6, 8, 30),
);

/// Serveur qui répond quand le test le décide, avec des champs parfois vides.
final class _GatedRemote extends FakeTicketService {
  _GatedRemote();

  Completer<Ticket?> gate = Completer<Ticket?>();
  int activeCalls = 0;

  /// Réponse de création, pour simuler un serveur qui omet les noms.
  Ticket? createdResponse;

  @override
  Future<Ticket?> activeTicket() {
    activeCalls++;
    return gate.future;
  }

  @override
  Future<Ticket> createTicket({
    required Organization organization,
    required Agency agency,
    required AgencyService service,
  }) async => createdResponse!;
}

Future<MemoryLocalCache> _cacheWith(Ticket ticket) async {
  final cache = MemoryLocalCache();
  await cache.write(CachedTicketService.activeKey, ticketToJson(ticket));
  return cache;
}

void main() {
  group('CachedTicketService — le local comble les trous du serveur', () {
    test("un nom omis par le serveur n'efface pas le nom local", () async {
      final remote = _GatedRemote()
        ..gate.complete(
          const Ticket(
            number: 'T-0042',
            position: 2,
            estimatedMinutes: 4,
            organizationId: 'org-1',
            organizationName: '',
            agencyId: 'ag-1',
            agencyName: '',
            status: TicketStatus.waiting,
          ),
        );
      final service = CachedTicketService(
        remote: remote,
        cache: await _cacheWith(_local),
        isOnline: () => true,
      );

      final merged = await service.activeTicket();

      // Le serveur fait foi sur ce qu'il envoie…
      expect(merged!.position, 2);
      expect(merged.estimatedMinutes, 4);
      // … mais ne vide pas ce que le téléphone sait déjà.
      expect(merged.organizationName, 'Banque Horizon');
      expect(merged.agencyName, 'Agence Centre');
      expect(merged.serviceName, 'Ouverture de compte');
      expect(merged.issuedAt, _local.issuedAt);
      // Et la fusion est bien enregistrée pour la prochaine ouverture.
      expect(
        (await service.cachedActiveTicket())!.organizationName,
        'Banque Horizon',
      );
    });

    test('un autre ticket (autre appareil) remplace la copie telle quelle', () async {
      final remote = _GatedRemote()
        ..gate.complete(
          const Ticket(
            number: 'T-0099',
            position: 1,
            estimatedMinutes: 2,
            organizationId: 'org-2',
            organizationName: '',
            agencyId: 'ag-9',
            agencyName: '',
          ),
        );
      final service = CachedTicketService(
        remote: remote,
        cache: await _cacheWith(_local),
        isOnline: () => true,
      );

      final ticket = await service.activeTicket();

      expect(ticket!.number, 'T-0099');
      expect(ticket.organizationName, isEmpty);
      expect(ticket.serviceName, isNull);
    });

    test('un ticket cree garde les noms choisis sur le telephone', () async {
      final remote = _GatedRemote()
        ..createdResponse = const Ticket(
          id: 't-1',
          number: 'T-0100',
          position: 4,
          estimatedMinutes: 3,
          organizationId: 'org-1',
          organizationName: '',
          agencyId: 'ag-1',
          agencyName: '',
        );
      final service = CachedTicketService(
        remote: remote,
        cache: MemoryLocalCache(),
        isOnline: () => true,
      );

      final created = await service.createTicket(
        organization: _organization,
        agency: _agency,
        service: _service,
      );

      expect(created.organizationName, 'Banque Horizon');
      expect(created.agencyName, 'Agence Centre');
      expect(created.serviceName, 'Ouverture de compte');
      expect(created.issuedAt, isNotNull);
    });
  });

  group('TicketNotifier — affichage local immediat', () {
    ProviderContainer containerFor(CachedTicketService service) {
      final container = ProviderContainer(
        overrides: [
          ticketServiceProvider.overrideWithValue(service),
          connectivityProvider.overrideWith(
            (ref) => Stream<List<ConnectivityResult>>.value(const [
              ConnectivityResult.wifi,
            ]),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(activeTicketProvider, (_, _) {});
      return container;
    }

    test("le ticket local s'affiche sans attendre le serveur", () async {
      final remote = _GatedRemote();
      final container = containerFor(
        CachedTicketService(
          remote: remote,
          cache: await _cacheWith(_local),
          isOnline: () => true,
        ),
      );

      // Le serveur n'a pas encore répondu — et pourtant le ticket est là.
      final first = await container
          .read(activeTicketProvider.future)
          .timeout(const Duration(milliseconds: 100));
      expect(first, _local);
      await pumpEventQueue();
      expect(remote.activeCalls, 1);

      // La réponse serveur arrive : elle remplace la copie, sans en perdre
      // les noms.
      remote.gate.complete(
        const Ticket(
          number: 'T-0042',
          position: 1,
          estimatedMinutes: 1,
          organizationId: 'org-1',
          organizationName: '',
          agencyId: 'ag-1',
          agencyName: '',
          status: TicketStatus.waiting,
        ),
      );
      await pumpEventQueue();

      final confirmed = container.read(activeTicketProvider).value!;
      expect(confirmed.position, 1);
      expect(confirmed.organizationName, 'Banque Horizon');
      expect(confirmed.serviceName, 'Ouverture de compte');
    });

    test('sans reseau, la copie locale reste affichee', () async {
      final remote = _GatedRemote();
      final container = containerFor(
        CachedTicketService(
          remote: remote,
          cache: await _cacheWith(_local),
          isOnline: () => false,
        ),
      );

      expect(await container.read(activeTicketProvider.future), _local);
      await pumpEventQueue();
      // Hors ligne : aucune tentative réseau, et rien n'a bougé.
      expect(remote.activeCalls, 0);
      expect(container.read(activeTicketProvider).value, _local);
    });

    test('le serveur qui ne connait plus le ticket le retire', () async {
      final remote = _GatedRemote()..gate.complete(null);
      final container = containerFor(
        CachedTicketService(
          remote: remote,
          cache: await _cacheWith(_local),
          isOnline: () => true,
        ),
      );

      expect(await container.read(activeTicketProvider.future), _local);
      await pumpEventQueue();
      expect(container.read(activeTicketProvider).value, isNull);
    });
  });
}
