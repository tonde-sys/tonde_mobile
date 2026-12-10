/// Dernier établissement, agence et service où le client a pris un ticket.
///
/// Sert au raccourci « Comme la dernière fois » de l'accueil : la plupart des
/// gens retournent au même guichet (leur banque, leur centre de santé). Avec
/// lui, reprendre un ticket coûte deux touchers au lieu de cinq.
///
/// Donnée purement locale, écrite à chaque ticket enregistré sur le téléphone.
final class LastVisit {
  const LastVisit({
    required this.organizationId,
    required this.organizationName,
    required this.agencyId,
    required this.agencyName,
    this.serviceId,
    this.serviceName,
  });

  final String organizationId;
  final String organizationName;
  final String agencyId;
  final String agencyName;

  /// Service choisi. Nul pour un ticket ancien sans service : le raccourci
  /// mène alors à la liste des services de l'agence.
  final String? serviceId;
  final String? serviceName;

  Map<String, Object?> toJson() => <String, Object?>{
    'organization_id': organizationId,
    'organization_name': organizationName,
    'agency_id': agencyId,
    'agency_name': agencyName,
    'service_id': serviceId,
    'service_name': serviceName,
  };

  /// Lit un document enregistré ; null s'il est absent ou incomplet.
  static LastVisit? fromJson(Object? json) {
    if (json is! Map) {
      return null;
    }
    String? text(String key) {
      final value = json[key];
      return value is String && value.isNotEmpty ? value : null;
    }

    final organizationId = text('organization_id');
    final agencyId = text('agency_id');
    final agencyName = text('agency_name');
    if (organizationId == null || agencyId == null || agencyName == null) {
      return null;
    }
    return LastVisit(
      organizationId: organizationId,
      organizationName: text('organization_name') ?? '',
      agencyId: agencyId,
      agencyName: agencyName,
      serviceId: text('service_id'),
      serviceName: text('service_name'),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LastVisit &&
      other.organizationId == organizationId &&
      other.organizationName == organizationName &&
      other.agencyId == agencyId &&
      other.agencyName == agencyName &&
      other.serviceId == serviceId &&
      other.serviceName == serviceName;

  @override
  int get hashCode => Object.hash(
    organizationId,
    organizationName,
    agencyId,
    agencyName,
    serviceId,
    serviceName,
  );
}
