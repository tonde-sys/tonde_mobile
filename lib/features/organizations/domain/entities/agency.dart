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
  });

  final String id;
  final String name;
  final String address;

  /// Nombre de personnes ayant déjà pris un ticket (fourni par le mock en
  /// démo ; viendra du backend réel dès que le contrat sera disponible).
  final int waitingCount;

  /// Ouverture déclarée par le serveur au moment du chargement.
  ///
  /// C'est un **instantané** : il vieillit dès que l'agence ferme, et il porte
  /// aussi les fermetures exceptionnelles que les horaires ignorent. L'écran
  /// le confronte aux horaires pour dater la réouverture — voir
  /// `agencyOpeningAt`.
  final bool isOpen;

  /// Heures d'ouverture `HH:mm` telles que saisies par l'administrateur.
  final String? opensAt;
  final String? closesAt;
}
