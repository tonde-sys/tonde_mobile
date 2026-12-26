/// Créneau (slot) de rendez-vous — lot B (RDV & créneaux).
///
/// Un [Slot] est une plage de temps réservable pour un service, dans une
/// agence, un jour donné, avec une capacité (nombre de places) et un état
/// (ouvert / fermé). Le client visiteur le consulte avec la place restante
/// ([remaining]) et sa disponibilité ([available]).
library;

/// État d'un créneau vu par le visiteur.
enum SlotStatus {
  open,
  closed;

  /// Valeur serveur correspondante.
  String get serverValue => this == SlotStatus.open ? 'open' : 'closed';

  /// Le contrat unifié expose `available` / `booked` / `closed` / `occupied`
  /// (et `open` dans les versions antérieures) : toutes les valeurs de créneau
  /// publié ouvert sont réservables sauf si `available` vaut faux (complet).
  static SlotStatus fromServerValue(String? value) {
    return switch (value) {
      'open' || 'available' || 'booked' => SlotStatus.open,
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
    this.date,
    this.startTime,
    this.endTime,
    this.serviceName,
    this.branchName,
    this.timezone,
    this.resourceId,
  });

  final String id;
  final String agencyId;
  final String serviceId;

  /// Début du créneau (ISO 8601, avec offset du fuseau de l'agence).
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

  /// Date locale `YYYY-MM-DD` (facultatif, lu du backend quand présent).
  final String? date;

  /// Heures locales `HH:mm` (facultatives).
  final String? startTime;
  final String? endTime;
  final String? serviceName;
  final String? branchName;
  final String? timezone;

  /// Ressource assignée (T1 — peut être `null` : non assigné).
  final String? resourceId;

  /// Le créneau est plein (ou fermé) : on ne peut plus le réserver.
  bool get isFull => !available;

  DateTime? get startDateTime => DateTime.tryParse(startAt);

  /// Vrai pour la tranche « Matin » (avant 12 h heure locale).
  bool get isMorning {
    final dt = startDateTime?.toLocal();
    return dt != null && dt.hour < 12;
  }
}
