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
  bool get isActive =>
      this == BookingStatus.pending || this == BookingStatus.confirmed;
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
    this.referenceCode,
    this.organizationName,
    this.branchName,
    this.serviceName,
    this.branchAddress,
    this.branchCity,
    this.branchLatitude,
    this.branchLongitude,
    this.slotEndAt,
    this.requirements,
    this.notes,
    this.customerPhone,
    this.linkedTicketId,
    this.origin,
  });

  final String id;
  final String organizationId;
  final String agencyId;
  final String serviceId;
  final String slotId;

  /// Statut de la réservation.
  final BookingStatus status;

  /// Libellé du visiteur (nom affiché sur le RDV).
  final String? visitorLabel;

  /// Début du créneau (ISO 8601 avec offset).
  final String? slotStartAt;

  /// Durée du créneau en minutes.
  final int? slotDurationMinutes;

  /// Heure du rappel (ISO 8601), si envoyé.
  final String? reminderSentAt;

  /// Heure d'annulation (ISO 8601), si annulé.
  final String? cancelledAt;

  /// Date de création (ISO 8601).
  final String? createdAt;

  /// Code de référence court affiché en QR et à l'accueil (`RDV-XXXXXXXX`).
  final String? referenceCode;

  final String? organizationName;
  final String? branchName;
  final String? serviceName;
  final String? branchAddress;
  final String? branchCity;
  final double? branchLatitude;
  final double? branchLongitude;
  final String? slotEndAt;
  final String? requirements;
  final String? notes;
  final String? customerPhone;

  /// Renseigné après transformation du RDV en ticket de file réel.
  final String? linkedTicketId;

  /// `self_service` ou `staff_created`.
  final String? origin;

  /// Rendez-vous encore à venir (créneau non écoulé).
  bool get isUpcoming =>
      status.isActive &&
      slotStartAt != null &&
      DateTime.tryParse(slotStartAt!) != null &&
      DateTime.tryParse(slotStartAt!)!.isAfter(DateTime.now());

  /// Le rendez-vous tombe aujourd'hui (jour local de l'appareil).
  bool get isToday {
    final start = slotStartAt == null
        ? null
        : DateTime.tryParse(slotStartAt!)?.toLocal();
    if (start == null) return false;
    final now = DateTime.now();
    return start.year == now.year &&
        start.month == now.month &&
        start.day == now.day;
  }

  /// Léger : reprogrammable tant qu'il est actif et à venir.
  bool get canReschedule => status.isActive && isUpcoming;

  /// Transformation en ticket possible uniquement pour un RDV confirmé et non déjà converti.
  bool get canConvertToTicket =>
      status == BookingStatus.confirmed &&
      (linkedTicketId == null || linkedTicketId!.isEmpty);

  /// Code ou texte encodé dans le QR présenté à l'accueil.
  String get qrPayload => 'TONDE-RDV:${referenceCode ?? id}';

  Booking copyWithStatus(
    BookingStatus next, {
    String? cancelledAt,
    String? linkedTicketId,
    String? slotId,
    String? slotStartAt,
  }) {
    return Booking(
      id: id,
      organizationId: organizationId,
      agencyId: agencyId,
      serviceId: serviceId,
      slotId: slotId ?? this.slotId,
      status: next,
      visitorLabel: visitorLabel,
      slotStartAt: slotStartAt ?? this.slotStartAt,
      slotDurationMinutes: slotDurationMinutes,
      reminderSentAt: reminderSentAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      createdAt: createdAt,
      referenceCode: referenceCode,
      organizationName: organizationName,
      branchName: branchName,
      serviceName: serviceName,
      branchAddress: branchAddress,
      branchCity: branchCity,
      branchLatitude: branchLatitude,
      branchLongitude: branchLongitude,
      slotEndAt: slotEndAt,
      requirements: requirements,
      notes: notes,
      customerPhone: customerPhone,
      linkedTicketId: linkedTicketId ?? this.linkedTicketId,
      origin: origin,
    );
  }
}
