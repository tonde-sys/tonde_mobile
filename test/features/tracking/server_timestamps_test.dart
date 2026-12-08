import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/features/tickets/data/api_ticket_service.dart';
import 'package:tonde/features/tickets/data/ticket_codec.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';

void main() {
  group('Échéance de présentation venue du serveur', () {
    test('le snapshot de reconnexion rend le compte à rebours', () {
      final snapshot = QueueSnapshot.fromJson({
        'type': 'queue_update',
        'ticket_number': 'A-001',
        'status': 'called',
        'position': 0,
        'present_before': '2026-12-08T09:03:00+00:00',
        'called_at': '2026-12-08T09:00:00+00:00',
      });

      expect(snapshot.status, QueueStatus.called);
      expect(snapshot.presentBefore, DateTime.utc(2026, 12, 8, 9, 3));
      expect(snapshot.calledAt, DateTime.utc(2026, 12, 8, 9));
    });

    test('une date sans fuseau est lue en UTC', () {
      final snapshot = QueueSnapshot.fromJson({
        'ticket_number': 'A-001',
        'status': 'called',
        'present_before': '2026-12-08T09:03:00',
      });
      expect(snapshot.presentBefore, DateTime.utc(2026, 12, 8, 9, 3));
    });

    test('un queue_update sans échéance garde celle connue', () {
      final first = QueueSnapshot.fromJson({
        'ticket_number': 'A-001',
        'status': 'called',
        'present_before': '2026-12-08T09:03:00Z',
      });
      final next = QueueSnapshot.fromJson({
        'ticket_number': 'A-001',
        'position': 0,
      }, previous: first);
      expect(next.presentBefore, DateTime.utc(2026, 12, 8, 9, 3));
    });

    test('hors appel, aucune échéance', () {
      final snapshot = QueueSnapshot.fromJson({
        'ticket_number': 'A-001',
        'status': 'serving',
        'present_before': '2026-12-08T09:03:00Z',
      });
      expect(snapshot.presentBefore, isNull);
    });
  });

  group('Horodatages du passage', () {
    test('le ticket serveur les porte, et le cache les garde', () {
      final ticket = ticketFromBackend({
        'id': 't-1',
        'number': 'A-001',
        'status': 'done',
        'position': 0,
        'created_at': '2026-12-08T09:00:00+00:00',
        'called_at': '2026-12-08T09:23:00+00:00',
        'served_at': '2026-12-08T09:24:00+00:00',
        'done_at': '2026-12-08T09:30:00+00:00',
      })!;

      expect(ticket.waitDuration, const Duration(minutes: 23));
      expect(ticket.counterDuration, const Duration(minutes: 6));

      final reread = ticketFromJson(ticketToJson(ticket))!;
      expect(reread, ticket);
      expect(reread.counterDuration, const Duration(minutes: 6));
    });

    test('une borne manquante ou incohérente : pas de durée', () {
      final issued = DateTime.utc(2026, 12, 8, 9);
      final ticket = Ticket(
        number: 'A-001',
        position: 0,
        estimatedMinutes: null,
        organizationId: 'o',
        organizationName: 'O',
        agencyId: 'a',
        agencyName: 'A',
        status: TicketStatus.done,
        issuedAt: issued,
        servedAt: issued.add(const Duration(minutes: 5)),
        doneAt: issued,
      );
      expect(ticket.waitDuration, isNull);
      expect(ticket.counterDuration, isNull);
    });
  });
}
