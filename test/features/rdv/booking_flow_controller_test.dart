import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/features/auth/domain/user.dart';
import 'package:tonde/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tonde/features/organizations/data/repositories/mock_organization_repository.dart';
import 'package:tonde/features/organizations/data/repositories/organization_repository_provider.dart';
import 'package:tonde/features/rdv/data/booking_service_provider.dart';
import 'package:tonde/features/rdv/data/slot_service_provider.dart';
import 'package:tonde/features/rdv/domain/booking_service.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/domain/entities/slot.dart';
import 'package:tonde/features/rdv/domain/slot_service.dart';
import 'package:tonde/features/rdv/presentation/controllers/booking_flow_controller.dart';

import '../../helpers/fakes.dart';

const _user = User(
  id: 'u-rdv',
  name: 'Jospin Kanani',
  email: 'jospin@example.com',
  organization: 'org-horizon',
);

/// Service de créneaux fictif : créneaux prédéfinis, appels enregistrés.
class FakeSlotService implements SlotService {
  FakeSlotService({this.slots = const <Slot>[]});

  List<Slot> slots;
  int availableSlotsCalls = 0;
  DateTime? lastDate;

  @override
  Future<List<Slot>> availableSlots({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required DateTime date,
  }) async {
    availableSlotsCalls++;
    lastDate = date;
    return slots;
  }

  @override
  Future<Set<DateTime>?> availableDates({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required DateTime month,
  }) async => const <DateTime>{};
}

/// Service de réservations fictif : enregistre les appels, peut lever un
/// conflit.
class FakeBookingService implements BookingService {
  FakeBookingService({this.conflict = false});

  final bool conflict;
  int bookCalls = 0;
  int myBookingsCalls = 0;
  String? lastSlotId;

  @override
  Future<List<Booking>> myBookings(String organizationId) async {
    myBookingsCalls++;
    return const <Booking>[];
  }

  @override
  Future<Booking> book({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required String slotId,
    String? visitorLabel,
  }) async {
    bookCalls++;
    lastSlotId = slotId;
    if (conflict) {
      throw const BookingConflictException('Créneau indisponible');
    }
    return Booking(
      id: 'rdv-1',
      organizationId: organizationId,
      agencyId: agencyId,
      serviceId: serviceId,
      slotId: slotId,
      status: BookingStatus.confirmed,
      visitorLabel: visitorLabel,
      slotStartAt: DateTime.now()
          .add(const Duration(days: 1))
          .toIso8601String(),
    );
  }

  @override
  Future<List<Booking>> myBookingsEverywhere() => myBookings('');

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
  }) async => Booking(
    id: bookingId,
    organizationId: organizationId,
    agencyId: 'ag-1',
    serviceId: 'sv-1',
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
      agencyId: 'ag-1',
      serviceId: 'sv-1',
      slotId: 'slot-1',
      status: BookingStatus.completed,
    ),
    ticketNumber: 'B-101',
  );

  @override
  Future<void> cancel(
    String organizationId,
    String bookingId, {
    String? reason,
  }) async {}
}

ProviderContainer _container({
  SlotService? slotService,
  BookingService? bookingService,
}) {
  final container = ProviderContainer(
    overrides: [
      organizationRepositoryProvider.overrideWithValue(
        MockOrganizationRepository(latency: Duration.zero),
      ),
      authServiceProvider.overrideWithValue(FakeAuthService(current: _user)),
      if (slotService != null)
        slotServiceProvider.overrideWithValue(slotService),
      if (bookingService != null)
        bookingServiceProvider.overrideWithValue(bookingService),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('BookingFlowController — découverte', () {
    test('charge les agences de l\'organisation du compte', () async {
      final container = _container();
      // Attendre l'identité avant de lire le contrôleur : l'organisation
      // vient du compte connecté.
      await container.read(authControllerProvider.future);
      final controller = container.read(bookingFlowControllerProvider.notifier);

      await controller.loadAgencies();

      final state = container.read(bookingFlowControllerProvider);
      expect(state.isLoadingAgencies, isFalse);
      expect(state.agencies, isNotEmpty);
      expect(state.error, isNull);
    });

    test('selectionner une agence charge ses services', () async {
      final container = _container();
      await container.read(authControllerProvider.future);
      final controller = container.read(bookingFlowControllerProvider.notifier);
      await controller.loadAgencies();

      final agency = container
          .read(bookingFlowControllerProvider)
          .agencies
          .first;
      await controller.selectAgency(agency);

      final state = container.read(bookingFlowControllerProvider);
      expect(state.selectedAgency?.id, equals(agency.id));
      expect(state.isLoadingServices, isFalse);
      expect(state.services, isNotEmpty);
    });

    test(
      'une nouvelle liste d\'agences invalide la sélection antérieure',
      () async {
        final container = _container();
        await container.read(authControllerProvider.future);
        final controller = container.read(
          bookingFlowControllerProvider.notifier,
        );
        await controller.loadAgencies();
        final agency = container
            .read(bookingFlowControllerProvider)
            .agencies
            .first;
        await controller.selectAgency(agency);
        expect(container.read(bookingFlowControllerProvider).hasAgency, isTrue);

        await controller.loadAgencies();

        expect(
          container.read(bookingFlowControllerProvider).selectedAgency,
          isNull,
        );
      },
    );

    test(
      'choisir un service puis une date charge les créneaux du jour',
      () async {
        final date = DateTime(2026, 12, 20);
        final slots = <Slot>[
          Slot(
            id: 's1',
            agencyId: 'ag-1',
            serviceId: 'sv-1',
            startAt: date.toIso8601String(),
            durationMinutes: 30,
            capacity: 2,
            status: SlotStatus.open,
            remaining: 2,
            available: true,
          ),
        ];
        final slotService = FakeSlotService(slots: slots);
        final container = _container(slotService: slotService);
        await container.read(authControllerProvider.future);
        final controller = container.read(
          bookingFlowControllerProvider.notifier,
        );
        await controller.loadAgencies();
        final agency = container
            .read(bookingFlowControllerProvider)
            .agencies
            .first;
        await controller.selectAgency(agency);
        final service = container
            .read(bookingFlowControllerProvider)
            .services
            .first;

        controller.selectService(service);
        await controller.selectDate(date);

        final state = container.read(bookingFlowControllerProvider);
        expect(state.selectedService?.id, equals(service.id));
        expect(state.selectedDate, equals(date));
        expect(state.slots, hasLength(1));
        expect(slotService.availableSlotsCalls, equals(1));
        expect(slotService.lastDate, equals(date));
      },
    );

    test('les créneaux sont triés par horaire croissant', () async {
      final date = DateTime(2026, 12, 20);
      Slot at(int hour) => Slot(
        id: 's-$hour',
        agencyId: 'ag-1',
        serviceId: 'sv-1',
        startAt: DateTime(
          date.year,
          date.month,
          date.day,
          hour,
        ).toIso8601String(),
        durationMinutes: 30,
        capacity: 2,
        status: SlotStatus.open,
        remaining: 2,
        available: true,
      );
      // La source renvoie la journée dans le désordre : c'est le contrôleur
      // qui garantit la lecture chronologique.
      final slotService = FakeSlotService(slots: [at(11), at(9), at(10)]);
      final container = _container(slotService: slotService);
      await container.read(authControllerProvider.future);
      final controller = container.read(bookingFlowControllerProvider.notifier);
      await controller.loadAgencies();
      final agency = container
          .read(bookingFlowControllerProvider)
          .agencies
          .first;
      await controller.selectAgency(agency);
      final service = container
          .read(bookingFlowControllerProvider)
          .services
          .first;
      controller.selectService(service);

      await controller.selectDate(date);

      final ids = container
          .read(bookingFlowControllerProvider)
          .slots
          .map((s) => s.id)
          .toList();
      expect(ids, equals(['s-9', 's-10', 's-11']));
    });

    test('choisir un service réinitialise la date et les créneaux', () async {
      final container = _container();
      await container.read(authControllerProvider.future);
      final controller = container.read(bookingFlowControllerProvider.notifier);
      await controller.loadAgencies();
      final agency = container
          .read(bookingFlowControllerProvider)
          .agencies
          .first;
      await controller.selectAgency(agency);
      final service = container
          .read(bookingFlowControllerProvider)
          .services
          .first;

      controller.selectService(service);

      final state = container.read(bookingFlowControllerProvider);
      expect(state.selectedDate, isNull);
      expect(state.slots, isEmpty);
      expect(state.selectedSlot, isNull);
    });

    test('selectSlot retient le créneau sans réserver', () async {
      final date = DateTime(2026, 12, 20);
      final slot = Slot(
        id: 's1',
        agencyId: 'ag-1',
        serviceId: 'sv-1',
        startAt: date.toIso8601String(),
        durationMinutes: 30,
        capacity: 2,
        status: SlotStatus.open,
        remaining: 2,
        available: true,
      );
      final container = _container(slotService: FakeSlotService(slots: [slot]));
      await container.read(authControllerProvider.future);
      final controller = container.read(bookingFlowControllerProvider.notifier);
      await controller.loadAgencies();
      final agency = container
          .read(bookingFlowControllerProvider)
          .agencies
          .first;
      await controller.selectAgency(agency);
      final service = container
          .read(bookingFlowControllerProvider)
          .services
          .first;
      controller.selectService(service);
      await controller.selectDate(date);

      controller.selectSlot(slot);

      expect(
        container.read(bookingFlowControllerProvider).selectedSlot?.id,
        equals('s1'),
      );
    });
  });

  group('BookingFlowController — réservation', () {
    test('réserve le créneau et rafraîchit les rendez-vous', () async {
      final date = DateTime(2026, 12, 20);
      final slot = Slot(
        id: 's1',
        agencyId: 'ag-1',
        serviceId: 'sv-1',
        startAt: date.toIso8601String(),
        durationMinutes: 30,
        capacity: 2,
        status: SlotStatus.open,
        remaining: 2,
        available: true,
      );
      final slotService = FakeSlotService(slots: <Slot>[slot]);
      final bookingService = FakeBookingService();
      final container = _container(
        slotService: slotService,
        bookingService: bookingService,
      );
      await container.read(authControllerProvider.future);
      final controller = container.read(bookingFlowControllerProvider.notifier);
      await controller.loadAgencies();
      final agency = container
          .read(bookingFlowControllerProvider)
          .agencies
          .first;
      await controller.selectAgency(agency);
      final service = container
          .read(bookingFlowControllerProvider)
          .services
          .first;
      controller.selectService(service);
      await controller.selectDate(date);

      final booking = await controller.book(slot);

      expect(booking.id, equals('rdv-1'));
      expect(bookingService.bookCalls, equals(1));
      expect(bookingService.lastSlotId, equals('s1'));
      // Le rafraîchissement de l'onglet Rendez-vous a été déclenché.
      // (unawaited : on laisse le futur asynchrone se dérouler.)
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bookingService.myBookingsCalls > 0, isTrue);
      // Le flux est réinitialisé : service et créneaux effacés.
      final state = container.read(bookingFlowControllerProvider);
      expect(state.selectedService, isNull);
      expect(state.slots, isEmpty);
      expect(state.isBooking, isFalse);
    });

    test('un conflit de réservation est relancé et l\'état reset', () async {
      final date = DateTime(2026, 12, 20);
      final slot = Slot(
        id: 's1',
        agencyId: 'ag-1',
        serviceId: 'sv-1',
        startAt: date.toIso8601String(),
        durationMinutes: 30,
        capacity: 2,
        status: SlotStatus.open,
        remaining: 2,
        available: true,
      );
      final slotService = FakeSlotService(slots: <Slot>[slot]);
      final bookingService = FakeBookingService(conflict: true);
      final container = _container(
        slotService: slotService,
        bookingService: bookingService,
      );
      await container.read(authControllerProvider.future);
      final controller = container.read(bookingFlowControllerProvider.notifier);
      await controller.loadAgencies();
      final agency = container
          .read(bookingFlowControllerProvider)
          .agencies
          .first;
      await controller.selectAgency(agency);
      final service = container
          .read(bookingFlowControllerProvider)
          .services
          .first;
      controller.selectService(service);
      await controller.selectDate(date);

      await expectLater(
        controller.book(slot),
        throwsA(isA<BookingConflictException>()),
      );

      final state = container.read(bookingFlowControllerProvider);
      expect(state.isBooking, isFalse);
    });

    test('sans organisation, la réservation est refusée', () async {
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(FakeAuthService()),
          organizationRepositoryProvider.overrideWithValue(
            MockOrganizationRepository(latency: Duration.zero),
          ),
          slotServiceProvider.overrideWithValue(FakeSlotService()),
          bookingServiceProvider.overrideWithValue(FakeBookingService()),
        ],
      );
      addTearDown(container.dispose);
      final controller = container.read(bookingFlowControllerProvider.notifier);

      final slot = Slot(
        id: 's1',
        agencyId: 'ag-1',
        serviceId: 'sv-1',
        startAt: DateTime.now().toIso8601String(),
        durationMinutes: 30,
        capacity: 2,
        status: SlotStatus.open,
        remaining: 2,
        available: true,
      );
      await expectLater(
        controller.book(slot),
        throwsA(isA<BookingConflictException>()),
      );
    });
  });
}
