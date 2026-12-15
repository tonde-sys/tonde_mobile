/// Créneau (slot) de rendez-vous — lot B (RDV & créneaux).
///
/// Un [Slot] est une plage de temps réservable pour un service, dans une
/// agence, un jour donné, avec une capacité (nombre de places) et un état
/// (ouvert / fermé). Le client visiteur le consulte avec la place restante
/// ([remaining]) et sa disponibilité ([available]).
library;

/// État d'un créneau.
enum SlotStatus {
  open,
  closed;

  /// Valeur serveur correspondante.
  String get serverValue => this == SlotStatus.open ? 'open' : 'closed';

  static SlotStatus fromServerValue(String? value) {
    return switch (value) {
      'open' => SlotStatus.open,
      'closed' => SlotStatus.closed,
      _ => SlotStatus.closed,
    };
  }
}

/// Un créneau proposé par le backend, vu par le visiteur.
final class Slot {
  const Slot({
    required this.id,
    required this.agencyId,
    required this.serviceId,
    required this.startAt,
    required this.durationMinutes,
    required this.capacity,
    required this.status,
    required this.remaining,
    required this.available,
  });

  final String id;
  final String agencyId;
  final String serviceId;

  /// Début du créneau (ISO 8601).
  final String startAt;

  /// Durée du créneau en minutes.
  final int durationMinutes;

  /// Capacité totale (nombre de places).
  final int capacity;

  /// État du créneau (ouvert / fermé).
  final SlotStatus status;

  /// Places encore disponibles (0 si plein ou fermé).
  final int remaining;

  /// Réservable (ouvert et place libre).
  final bool available;

  /// Le créneau est plein (ou fermé) : on ne peut plus le réserver.
  bool get isFull => !available;
}
