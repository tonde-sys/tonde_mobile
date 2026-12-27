/// Agence (point de service) d'une organisation.
final class Agency {
  const Agency({
    required this.id,
    required this.name,
    required this.address,
    required this.waitingCount,
    this.isOpen = true,
    this.opensAt,
    this.closesAt,
    this.latitude,
    this.longitude,
    this.city,
    this.operatingHours,
    this.description,
    this.logoUrl,
  });

  final String id;
  final String name;
  final String address;

  /// Nombre de personnes ayant déjà pris un ticket (fourni par le mock en
  /// démo ; viendra du backend réel dès que le contrat sera disponible).
  final int waitingCount;

  /// Ouverture déclarée par le serveur au moment du chargement.
  final bool isOpen;

  /// Heures d'ouverture `HH:mm` telles que saisies par l'administrateur.
  final String? opensAt;
  final String? closesAt;

  /// Coordonnées GPS de l'agence (proximité réelle et bouton Itinéraire).
  final double? latitude;
  final double? longitude;
  final String? city;

  /// Horaires par jour (`monday`…`sunday` → `{"open": "08:00", "close": "16:30"}`).
  /// Null ou vide quand l'agence utilise uniquement [opensAt]/[closesAt].
  final Map<String, dynamic>? operatingHours;

  final String? description;
  final String? logoUrl;

  bool get hasCoordinates => latitude != null && longitude != null;
}
