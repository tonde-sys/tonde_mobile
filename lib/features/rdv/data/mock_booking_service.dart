/// Service fictif de réservations — lot B (RDV & créneaux).
///
/// Simule le backend pour la démo et les captures d'écran (goldens).
library;

import 'dart:math';

import 'package:tonde/features/rdv/domain/booking_service.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';

final class MockBookingService implements BookingService {
  MockBookingService({
    this.latency = const Duration(milliseconds: 500),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Duration latency;
  final Random _random = Random();

  /// Horloge injectable : les captures et les tests figent la date.
  final DateTime Function() _clock;

  final List<Booking> _bookings = <Booking>[];

  Future<void> _wait() => Future<void>.delayed(latency);

  @override
  Future<List<Booking>> myBookings(String organizationId) async {
    await _wait();
    if (_bookings.where((b) => b.organizationId == organizationId).isEmpty) {
      seedDemoBookings(organizationId, 'agency-demo', 'service-demo');
    }
    return List<Booking>.of(
      _bookings.where((b) => b.organizationId == organizationId),
    );
  }

  @override
  Future<List<Booking>> myBookingsEverywhere() async {
    await _wait();
    // Cross-institutions : pas de RDV fictif injecté d'office — un compte
    // qui n'a réservé aucun créneau voit l'état vide « Mes RDV ».
    return List<Booking>.of(_bookings);
  }

  @override
  Future<Booking> book({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required String slotId,
    String? visitorLabel,
  }) {
    return bookFull(
      organizationId: organizationId,
      agencyId: agencyId,
      serviceId: serviceId,
      slotId: slotId,
      visitorLabel: visitorLabel,
    );
  }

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
    await _wait();

    if (clientActionId != null) {
      for (final b in _bookings) {
        if (b.origin == clientActionId) return b;
      }
    }

    if (_bookings.any(
      (b) =>
          b.organizationId == organizationId &&
          b.serviceId == serviceId &&
          b.status.isActive,
    )) {
      throw const BookingConflictException(
        'Vous avez déjà un rendez-vous actif pour ce service',
        code: 'BOOKING_ALREADY_ACTIVE',
      );
    }

    final now = _clock().toUtc();
    final booking = Booking(
      id: 'rdv-${_random.nextInt(900000) + 100000}',
      organizationId: organizationId,
      agencyId: agencyId,
      serviceId: serviceId,
      slotId: slotId,
      status: BookingStatus.confirmed,
      visitorLabel: customerName ?? visitorLabel,
      customerPhone: customerPhone,
      notes: notes,
      referenceCode:
          'RDV-${_random.nextInt(0xFFFFFF).toRadixString(16).toUpperCase().padLeft(6, '0')}',
      slotStartAt: _iso(now.add(const Duration(days: 2, hours: 2))),
      slotDurationMinutes: 30,
      createdAt: _iso(now),
      origin: clientActionId,
    );
    _bookings.insert(0, booking);
    return booking;
  }

  @override
  Future<void> cancel(
    String organizationId,
    String bookingId, {
    String? reason,
  }) async {
    await _wait();
    final index = _bookings.indexWhere(
      (b) => b.id == bookingId && b.organizationId == organizationId,
    );
    if (index == -1) return;
    _bookings[index] = _bookings[index].copyWithStatus(
      BookingStatus.cancelled,
      cancelledAt: _clock().toUtc().toIso8601String(),
    );
  }

  @override
  Future<Booking> reschedule({
    required String organizationId,
    required String bookingId,
    required String newSlotId,
    String? reason,
  }) async {
    await _wait();
    final index = _bookings.indexWhere((b) => b.id == bookingId);
    if (index == -1) {
      throw const BookingConflictException('Rendez-vous introuvable');
    }
    final old = _bookings[index];
    final updated = Booking(
      id: old.id,
      organizationId: old.organizationId,
      agencyId: old.agencyId,
      serviceId: old.serviceId,
      slotId: newSlotId,
      status: old.status,
      visitorLabel: old.visitorLabel,
      slotStartAt: _iso(DateTime.now().add(const Duration(days: 3, hours: 1))),
      slotDurationMinutes: old.slotDurationMinutes,
      createdAt: old.createdAt,
      referenceCode: old.referenceCode,
      organizationName: old.organizationName,
      branchName: old.branchName,
      serviceName: old.serviceName,
    );
    _bookings[index] = updated;
    return updated;
  }

  @override
  Future<BookingConversion> convertToTicket({
    required String organizationId,
    required String bookingId,
  }) async {
    await _wait();
    final index = _bookings.indexWhere((b) => b.id == bookingId);
    if (index == -1) {
      throw const BookingConflictException('Rendez-vous introuvable');
    }
    final old = _bookings[index];
    final ticketId = 'ticket-${_random.nextInt(90000) + 10000}';
    final updated = old.copyWithStatus(
      BookingStatus.completed,
      linkedTicketId: ticketId,
    );
    _bookings[index] = updated;
    return BookingConversion(
      booking: updated,
      ticketId: ticketId,
      ticketNumber: 'B-${_random.nextInt(900) + 100}',
    );
  }

  /// Prépare l'état de démonstration : un rendez-vous à venir confirmé et un
  /// rendez-vous passé complété.
  void seedDemoBookings(
    String organizationId,
    String agencyId,
    String serviceId,
  ) {
    final now = _clock();
    _bookings.add(
      Booking(
        id: 'rdv-demo-confirmed',
        organizationId: organizationId,
        agencyId: agencyId,
        serviceId: serviceId,
        slotId: 'slot-demo-1',
        status: BookingStatus.confirmed,
        visitorLabel: 'Aline Niyonsaba',
        referenceCode: 'RDV-DEMO01',
        organizationName: 'Banque Horizon',
        branchName: 'Agence Centre',
        serviceName: 'Ouverture de compte',
        slotStartAt: _iso(_weekdayAt(now, 1, 9, 30)),
        slotDurationMinutes: 30,
        createdAt: _iso(now.subtract(const Duration(days: 1))),
      ),
    );
    _bookings.add(
      Booking(
        id: 'rdv-demo-completed',
        organizationId: organizationId,
        agencyId: agencyId,
        serviceId: serviceId,
        slotId: 'slot-demo-0',
        status: BookingStatus.completed,
        visitorLabel: 'Aline Niyonsaba',
        referenceCode: 'RDV-DEMO00',
        organizationName: 'Banque Horizon',
        branchName: 'Agence Centre',
        serviceName: 'Ouverture de compte',
        slotStartAt: _iso(_weekdayAt(now, -2, 10, 0)),
        slotDurationMinutes: 30,
        createdAt: _iso(_weekdayAt(now, -3, 14, 0)),
      ),
    );
  }

  DateTime _weekdayAt(DateTime now, int offsetDays, int hour, int minute) {
    var day = DateTime(
      now.year,
      now.month,
      now.day,
    ).add(Duration(days: offsetDays));
    final step = offsetDays >= 0 ? 1 : -1;
    while (day.weekday == DateTime.saturday || day.weekday == DateTime.sunday) {
      day = day.add(Duration(days: step));
    }
    return DateTime(day.year, day.month, day.day, hour, minute);
  }

  String _iso(DateTime value) => value.toIso8601String();
}
