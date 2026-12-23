/// Service proposé par une agence (guichet thématique).
///
/// Un ticket porte toujours un service : c'est lui qui détermine la file dans
/// laquelle le client entre, donc sa position et son temps d'attente.
final class AgencyService {
  const AgencyService({
    required this.id,
    required this.name,
    required this.waitingCount,
    this.description = '',
    this.estimatedWaitMinutes,
    this.avgDurationMinutes,
    this.requirements,
    this.bookingRequiresConfirmation = false,
  });

  final String id;
  final String name;

  /// Précision affichée sous le nom (« Compte courant, carte, crédit »).
  final String description;

  /// Nombre de personnes déjà en file pour ce service.
  final int waitingCount;

  /// Temps d'attente estimé pour un nouveau ticket sur ce service, en
  /// minutes. `null` signifie capacité inconnue (le backend ne peut pas
  /// prévoir) : l'afficheur montre alors un état « en estimation ».
  final int? estimatedWaitMinutes;

  /// Durée moyenne de prestation en minutes (affichée avant de choisir l'heure).
  final int? avgDurationMinutes;

  /// Prérequis RDV (pièces à apporter, dossier, etc.).
  final String? requirements;

  /// Si vrai : la réservation passe en attente de validation staff (TTL).
  final bool bookingRequiresConfirmation;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is AgencyService &&
        other.id == id &&
        other.name == name &&
        other.description == description &&
        other.waitingCount == waitingCount &&
        other.estimatedWaitMinutes == estimatedWaitMinutes &&
        other.avgDurationMinutes == avgDurationMinutes &&
        other.requirements == requirements &&
        other.bookingRequiresConfirmation == bookingRequiresConfirmation;
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    description,
    waitingCount,
    estimatedWaitMinutes,
    avgDurationMinutes,
    requirements,
    bookingRequiresConfirmation,
  );
}
