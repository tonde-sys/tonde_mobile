import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/features/rdv/data/api_slot_service.dart';
import 'package:tonde/features/rdv/data/mock_slot_service.dart';
import 'package:tonde/features/rdv/domain/entities/slot.dart';

void main() {
  group('slotFromBackend — mapping serveur', () {
    test('mappe tous les champs du créneau', () {
      final slot = slotFromBackend(<String, dynamic>{
        'id': 'slot-1',
        'agency_id': 'ag-1',
        'service_id': 'sv-1',
        'start_at': '2026-12-20T09:00:00Z',
        'duration_minutes': 30,
        'capacity': 2,
        'status': 'open',
        'remaining': 2,
        'available': true,
      });

      expect(slot.id, equals('slot-1'));
      expect(slot.agencyId, equals('ag-1'));
      expect(slot.serviceId, equals('sv-1'));
      expect(slot.startAt, equals('2026-12-20T09:00:00Z'));
      expect(slot.durationMinutes, equals(30));
      expect(slot.capacity, equals(2));
      expect(slot.status, equals(SlotStatus.open));
      expect(slot.remaining, equals(2));
      expect(slot.available, isTrue);
      expect(slot.isFull, isFalse);
    });

    test('un créneau plein est marqué non disponible', () {
      final slot = slotFromBackend(<String, dynamic>{
        'id': 'slot-2',
        'agency_id': 'ag-1',
        'service_id': 'sv-1',
        'start_at': '2026-12-20T10:00:00Z',
        'duration_minutes': 30,
        'capacity': 2,
        'status': 'open',
        'remaining': 0,
        'available': false,
      });

      expect(slot.remaining, equals(0));
      expect(slot.available, isFalse);
      expect(slot.isFull, isTrue);
    });

    test('un statut fermé est mappé en closed', () {
      final slot = slotFromBackend(<String, dynamic>{
        'id': 'slot-3',
        'agency_id': 'ag-1',
        'service_id': 'sv-1',
        'start_at': '2026-12-20T11:00:00Z',
        'duration_minutes': 30,
        'capacity': 2,
        'status': 'closed',
        'remaining': 0,
        'available': false,
      });

      expect(slot.status, equals(SlotStatus.closed));
      expect(slot.isFull, isTrue);
    });

    test('valeurs absentes : duration et capacité à 0, statut fermé', () {
      final slot = slotFromBackend(<String, dynamic>{
        'id': 'slot-4',
        'agency_id': 'ag-1',
        'service_id': 'sv-1',
        'status': null,
      });

      expect(slot.durationMinutes, equals(0));
      expect(slot.capacity, equals(0));
      expect(slot.status, equals(SlotStatus.closed));
      expect(slot.available, isFalse);
    });
  });

  group('MockSlotService — démo', () {
    test('génère des créneaux ouverts et un créneau complet', () async {
      final service = MockSlotService(latency: Duration.zero);
      final slots = await service.availableSlots(
        organizationId: 'org-1',
        agencyId: 'ag-1',
        serviceId: 'sv-1',
        date: DateTime(2026, 12, 20),
      );

      expect(slots, hasLength(3));
      expect(slots[0].available, isTrue);
      expect(slots[0].remaining, equals(2));
      expect(slots[0].durationMinutes, equals(30));
      expect(slots[0].capacity, equals(2));
      // Le dernier créneau est complet : non réservable.
      expect(slots.last.available, isFalse);
      expect(slots.last.remaining, equals(0));
      expect(slots.last.isFull, isTrue);
    });

    test('les créneaux sont horaires fixes (09/10/11h)', () async {
      final service = MockSlotService(latency: Duration.zero);
      final slots = await service.availableSlots(
        organizationId: 'org-1',
        agencyId: 'ag-1',
        serviceId: 'sv-1',
        date: DateTime(2026, 12, 20, 0, 0),
      );

      expect(slots[0].startAt, startsWith('2026-12-20T09:'));
      expect(slots[1].startAt, startsWith('2026-12-20T10:'));
      expect(slots[2].startAt, startsWith('2026-12-20T11:'));
    });
  });
}
