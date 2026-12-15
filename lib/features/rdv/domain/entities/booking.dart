/// Rendez-vous (réservation) d'un visiteur à un créneau.
///
/// Entité du lot B (RDV & créneaux). Un [Booking] lie un visiteur à un
/// créneau (slot), pour un service dans une agence, avec un statut.
library;

/// Statut d'une réservation.
///
/// La machine à états est : `pending → confirmed → completed`,
/// avec `cancelled` et `absent` comme issues terminales.
enum BookingStatus {
  pending,
  confirmed,
  completed,
  cancelled,
  absent;

  /// Valeur serveur correspondante.
  String get serverValue => switch (this) {
        pending => 'pending',
        confirmed => 'confirmed',
        completed => 'completed',
        cancelled => 'cancelled',
        absent => 'absent',
      };

  static BookingStatus fromServerValue(String? value) {
    return switch (value) {
      'pending' => BookingStatus.pending,
      'confirmed' => BookingStatus.confirmed,
      'completed' => BookingStatus.completed,
      'cancelled' => BookingStatus.cancelled,
      'absent' => BookingStatus.absent,
      _ => BookingStatus.pending,
    };
  }

  /// Le rendez-vous consomme une place du créneau tant qu'il est actif.
  bool get isActive => this == BookingStatus.pending || this == BookingStatus.confirmed;
}

/// Un rendez-vous du visiteur.
final class Booking {
  const Booking({
    required this.id,
    required this.organizationId,
    required this.agencyId,
    required this.serviceId,
    required this.slotId,
    required this.status,
    this.visitorLabel,
    this.slotStartAt,
    this.slotDurationMinutes,
    this.reminderSentAt,
    this.cancelledAt,
    this.createdAt,
  });

  final String id;
  final String organizationId;
  final String agencyId;
  final String serviceId;
  final String slotId;

  /// Statut de la réservation.
  final BookingStatus status;

  /// Libélé du visiteur (nom/téléphone libre), optionnel.
  final String? visitorLabel;

  /// Début du créneau (ISO 8601).
  final String? slotStartAt;

  /// Durée du créneau en minutes.
  final int? slotDurationMinutes;

  /// Heure du rappel (ISO 8601), si envoyé.
  final String? reminderSentAt;

  /// Heure d'annulation (ISO 8601), si annulé.
  final String? cancelledAt;

  /// Date de création (ISO 8601).
  final String? createdAt;

  /// Rendez-vous encore à venir (créneau non écoulé).
  bool get isUpcoming =>
      status.isActive &&
      slotStartAt != null &&
      DateTime.tryParse(slotStartAt!) != null &&
      DateTime.tryParse(slotStartAt!)!.isAfter(DateTime.now());
}
