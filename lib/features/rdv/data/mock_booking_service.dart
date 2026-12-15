/// Service fictif de réservations — lot B (RDV & créneaux).
///
/// Simule le backend pour la démo et les captures d'écran (goldens). Génère
/// des rendez-vous réalistes : un prochain à confirmer, un passé complété, un
/// annulé. La réservation d'un créneau consomme la place et bloque un second
/// rendez-vous actif pour le même service, comme le serveur.
library;

import 'dart:math';

import 'package:tonde/features/rdv/domain/booking_service.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';

final class MockBookingService implements BookingService {
  MockBookingService({this.latency = const Duration(milliseconds: 500)});

  final Duration latency;
  final Random _random = Random();

  final List<Booking> _bookings = <Booking>[];

  Future<void> _wait() => Future<void>.delayed(latency);

  @override
  Future<List<Booking>> myBookings(String organizationId) async {
    await _wait();
    // Première lecture pour cette organisation : on plante un état de démo
    // réaliste (un rendez-vous à venir confirmé, un passé complété) pour que
    // l'onglet ne s'affiche jamais vide en capture d'écran.
    if (_bookings.where((b) => b.organizationId == organizationId).isEmpty) {
      seedDemoBookings(organizationId, 'agency-demo', 'service-demo');
    }
    return List<Booking>.of(
      _bookings.where((b) => b.organizationId == organizationId),
    );
  }

  @override
  Future<Booking> book({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required String slotId,
    String? visitorLabel,
  }) async {
    await _wait();

    // Un rendez-vous actif pour le même service bloque la réservation.
    if (_bookings.any((b) =>
        b.organizationId == organizationId &&
        b.serviceId == serviceId &&
        b.status.isActive)) {
      throw const BookingConflictException(
        'Vous avez déjà un rendez-vous actif pour ce service',
      );
    }

    final now = DateTime.now().toUtc();
    final booking = Booking(
      id: 'rdv-${_random.nextInt(900000) + 100000}',
      organizationId: organizationId,
      agencyId: agencyId,
      serviceId: serviceId,
      slotId: slotId,
      status: BookingStatus.confirmed,
      visitorLabel: visitorLabel,
      slotStartAt: _iso(now.add(const Duration(days: 2, hours: 2))),
      slotDurationMinutes: 30,
      createdAt: _iso(now),
    );
    _bookings.insert(0, booking);
    return booking;
  }

  @override
  Future<void> cancel(String organizationId, String bookingId, {String? reason}) async {
    await _wait();
    final index = _bookings.indexWhere(
      (b) => b.id == bookingId && b.organizationId == organizationId,
    );
    if (index == -1) return;
    final old = _bookings[index];
    _bookings[index] = Booking(
      id: old.id,
      organizationId: old.organizationId,
      agencyId: old.agencyId,
      serviceId: old.serviceId,
      slotId: old.slotId,
      status: BookingStatus.cancelled,
      visitorLabel: old.visitorLabel,
      slotStartAt: old.slotStartAt,
      slotDurationMinutes: old.slotDurationMinutes,
      reminderSentAt: old.reminderSentAt,
      cancelledAt: DateTime.now().toUtc().toIso8601String(),
      createdAt: old.createdAt,
    );
  }

  /// Prépare l'état de démonstration : un rendez-vous à venir confirmé et un
  /// rendez-vous passé complété. Appelée par la configuration de démo.
  void seedDemoBookings(String organizationId, String agencyId, String serviceId) {
    final now = DateTime.now().toUtc();
    _bookings.add(Booking(
      id: 'rdv-demo-confirmed',
      organizationId: organizationId,
      agencyId: agencyId,
      serviceId: serviceId,
      slotId: 'slot-demo-1',
      status: BookingStatus.confirmed,
      visitorLabel: 'Client',
      slotStartAt: _iso(now.add(const Duration(days: 1, hours: 3))),
      slotDurationMinutes: 30,
      createdAt: _iso(now.subtract(const Duration(days: 1))),
    ));
    _bookings.add(Booking(
      id: 'rdv-demo-completed',
      organizationId: organizationId,
      agencyId: agencyId,
      serviceId: serviceId,
      slotId: 'slot-demo-0',
      status: BookingStatus.completed,
      visitorLabel: 'Client',
      slotStartAt: _iso(now.subtract(const Duration(days: 2))),
      slotDurationMinutes: 30,
      createdAt: _iso(now.subtract(const Duration(days: 3))),
    ));
  }

  String _iso(DateTime value) => value.toIso8601String();
}
