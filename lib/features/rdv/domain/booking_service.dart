/// Service de réservations — interface du lot B (RDV & créneaux).
///
/// Le client distant (ApiBookingService) et le mock (MockBookingService)
/// implémentent cette interface ; l'UI ne dépend que d'elle.
library;

import 'package:tonde/features/rdv/domain/entities/booking.dart';

abstract class BookingService {
  /// Mes réservations, du plus récent au plus ancien.
  Future<List<Booking>> myBookings(String organizationId);

  /// Réserver un créneau.
  ///
  /// Lève [BookingConflictException] si le créneau est complet ou si le
  /// visiteur a déjà un rendez-vous actif pour le service.
  Future<Booking> book({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required String slotId,
    String? visitorLabel,
  });

  /// Annuler une réservation (libère la place du créneau).
  Future<void> cancel(String organizationId, String bookingId, {String? reason});
}

/// Lance quand la réservation est refusée (créneau complet ou conflit).
class BookingConflictException implements Exception {
  const BookingConflictException(this.message);
  final String message;

  @override
  String toString() => 'BookingConflictException: $message';
}
