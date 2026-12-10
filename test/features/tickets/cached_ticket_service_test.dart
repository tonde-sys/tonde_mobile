import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/core/errors/app_exception.dart';
import 'package:tonde/core/offline/local_cache.dart';
import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/organizations/domain/entities/organization.dart';
import 'package:tonde/features/tickets/data/cached_ticket_service.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/ticket_service.dart';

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

/// Service distant qui échoue systématiquement avec l'erreur fournie.
final class _FailingTicketService implements TicketService {
  _FailingTicketService(this.error);

  final Object error;

  @override
  Future<Ticket> createTicket({
    required Organization organization,
    required Agency agency,
    required AgencyService service,
    String? clientActionId,
  }) async => throw error;

  @override
  Future<Ticket?> activeTicket() async => null;

  @override
  Future<Ticket?> lastClosedTicket() async => null;

  @override
  Future<void> saveStatus(Ticket ticket) async {}

  @override
  Future<void> cancelTicket() async {}

  @override
  Future<Ticket> resumeTicket(Ticket ticket) async => throw error;
}

final class _CommitThenTimeoutTicketService implements TicketService {
  final List<String?> actionIds = <String?>[];
  bool _firstAttempt = true;
  Ticket? _created;

  @override
  Future<Ticket> createTicket({
    required Organization organization,
    required Agency agency,
    required AgencyService service,
    String? clientActionId,
  }) async {
    actionIds.add(clientActionId);
    _created ??= Ticket(
      id: 'ticket-server-1',
      number: 'T-1042',
      position: 4,
      estimatedMinutes: 3,
      organizationId: organization.id,
      organizationName: organization.name,
      agencyId: agency.id,
      agencyName: agency.name,
      serviceId: service.id,
      serviceName: service.name,
    );
    if (_firstAttempt) {
      _firstAttempt = false;
      throw const RequestTimeoutException();
    }
    return _created!;
  }

  @override
  Future<Ticket?> activeTicket() async => _created;

  @override
  Future<Ticket?> lastClosedTicket() async => null;

  @override
  Future<void> saveStatus(Ticket ticket) async {}

  @override
  Future<void> cancelTicket() async {}

  @override
  Future<Ticket> resumeTicket(Ticket ticket) async => ticket;
}

CachedTicketService _serviceOn(LocalCache cache, Object error) =>
    CachedTicketService(
      remote: _FailingTicketService(error),
      cache: cache,
      isOnline: () => true,
    );

Future<Ticket> _take(CachedTicketService service) => service.createTicket(
  organization: _organization,
  agency: _agency,
  service: _service,
);

void main() {
  group('CachedTicketService — refus métier contre panne réseau', () {
    test('une panne réseau met la prise de ticket en attente', () async {
      final service = _serviceOn(MemoryLocalCache(), const NetworkException());

      final ticket = await _take(service);

      expect(ticket.pendingSync, isTrue);
      // Numéro local : il ne doit jamais être confondu avec un numéro serveur.
      expect(ticket.number, startsWith('L-'));
      expect(await service.pendingCount(), 1);
    });

    test('un délai dépassé est traité comme une panne réseau', () async {
      final service = _serviceOn(
        MemoryLocalCache(),
        const RequestTimeoutException(),
      );

      final ticket = await _take(service);

      expect(ticket.pendingSync, isTrue);
      expect(await service.pendingCount(), 1);
    });

    test(
      'rejoue après un timeout avec la même clé, sans créer un second ticket',
      () async {
        final cache = MemoryLocalCache();
        final remote = _CommitThenTimeoutTicketService();
        final service = CachedTicketService(
          remote: remote,
          cache: cache,
          isOnline: () => true,
          actionIdGenerator: () => 'mobile-action-123',
        );

        final pending = await _take(service);
        expect(pending.pendingSync, isTrue);
        expect(await service.pendingCount(), 1);

        final synced = await service.syncPending();

        expect(synced?.id, 'ticket-server-1');
        expect(remote.actionIds, ['mobile-action-123', 'mobile-action-123']);
        expect(await service.pendingCount(), 0);
      },
    );

    test(
      'une agence fermée remonte au lieu de fabriquer un ticket fantôme',
      () async {
        final service = _serviceOn(
          MemoryLocalCache(),
          const ApiException(statusCode: 400, code: 'BRANCH_CLOSED'),
        );

        await expectLater(
          _take(service),
          throwsA(
            isA<ApiException>().having((e) => e.code, 'code', 'BRANCH_CLOSED'),
          ),
        );

        // Rien ne doit rester : ni action en attente, ni ticket local.
        expect(await service.pendingCount(), 0);
        expect(await service.activeTicket(), isNull);
      },
    );

    test('une panne serveur (500) remonte aussi', () async {
      final service = _serviceOn(
        MemoryLocalCache(),
        const ApiException(statusCode: 500, code: 'SERVER_ERROR'),
      );

      await expectLater(_take(service), throwsA(isA<ApiException>()));
      expect(await service.pendingCount(), 0);
    });

    test(
      'la reprise abandonne une action que le serveur refuse définitivement',
      () async {
        final cache = MemoryLocalCache();

        // 1. Prise hors ligne : l'action part en attente.
        final offline = _serviceOn(cache, const NetworkException());
        await _take(offline);
        expect(await offline.pendingCount(), 1);

        // 2. Le réseau revient, mais l'agence a fermé entre-temps.
        final online = _serviceOn(
          cache,
          const ApiException(statusCode: 400, code: 'BRANCH_CLOSED'),
        );
        expect(await online.syncPending(), isNull);

        // L'action est abandonnée et le ticket local disparaît : sans cela le
        // client garderait à vie un ticket qui n'existe pas côté serveur.
        expect(await online.pendingCount(), 0);
        expect(await online.activeTicket(), isNull);
      },
    );

    test('la reprise garde l\'action quand le réseau manque encore', () async {
      final cache = MemoryLocalCache();

      final offline = _serviceOn(cache, const NetworkException());
      await _take(offline);

      final stillOffline = _serviceOn(cache, const NetworkException());
      expect(await stillOffline.syncPending(), isNull);

      expect(await stillOffline.pendingCount(), 1);
      expect((await stillOffline.activeTicket())?.pendingSync, isTrue);
    });
  });
}
