/// Service de réservations — interface du lot B (RDV & créneaux).
///
/// Le client distant (ApiBookingService) et le mock (MockBookingService)
/// implémentent cette interface ; l'UI ne dépend que d'elle.
library;

import 'package:tonde/features/rdv/domain/entities/booking.dart';

abstract class BookingService {
  /// Mes réservations pour une organisation, du plus récent au plus ancien.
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
  Future<void> cancel(
    String organizationId,
    String bookingId, {
    String? reason,
  });

  /// Tous mes RDV, toutes organisations confondues (route `/bookings/mine`).
  /// « Mes RDV » n'exige pas que le profil soit rattaché à une organisation.
  Future<List<Booking>> myBookingsEverywhere();

  /// Réservation complète (Parcours A étape 3) : coordonnées préremplies et
  /// éditables, notes optionnelles et clé d'idempotence `client_action_id`.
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
  });

  /// Reprogrammation légère : même institution, agence et service — seul le
  /// créneau change (`POST .../bookings/{id}/reschedule`).
  Future<Booking> reschedule({
    required String organizationId,
    required String bookingId,
    required String newSlotId,
    String? reason,
  });

  /// Transformer un RDV confirmé du jour en ticket de file réel (`convert-ticket`).
  Future<BookingConversion> convertToTicket({
    required String organizationId,
    required String bookingId,
  });
}

/// Résultat de la conversion d'un RDV en ticket réel de la file d'attente.
final class BookingConversion {
  const BookingConversion({
    required this.booking,
    this.ticketId,
    this.ticketNumber,
    this.qrToken,
  });

  final Booking booking;
  final String? ticketId;
  final String? ticketNumber;
  final String? qrToken;
}

/// Lance quand la réservation est refusée (créneau complet ou conflit).
class BookingConflictException implements Exception {
  const BookingConflictException(this.message, {this.code});
  final String message;

  /// Code métier du serveur (`SLOT_FULL`, `BOOKING_ALREADY_ACTIVE`…).
  final String? code;

  @override
  String toString() => 'BookingConflictException: $message';
}
