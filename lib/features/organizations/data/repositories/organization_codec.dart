import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/organizations/domain/entities/organization.dart';

/// Sérialisation des organisations et de leurs agences pour le cache local.

Map<String, Object?> organizationToJson(Organization organization) {
  return <String, Object?>{
    'id': organization.id,
    'name': organization.name,
    'type': organization.type.name,
    // Les canaux de support sont mis en cache comme le reste : sans eux, un
    // client hors ligne ouvrirait un centre d'aide vide alors qu'il a déjà
    // téléchargé les coordonnées de son institution.
    'supportPhone': organization.supportPhone,
    'supportWhatsapp': organization.supportWhatsapp,
    'supportEmail': organization.supportEmail,
    'supportHours': organization.supportHours,
    'logoUrl': organization.logoUrl,
    'description': organization.description,
    'city': organization.city,
  };
}

Organization? organizationFromJson(Object? document) {
  if (document is! Map) {
    return null;
  }
  final id = document['id'];
  final name = document['name'];
  if (id is! String || name is! String) {
    return null;
  }
  return Organization(
    id: id,
    name: name,
    type: _typeFromName(document['type']),
    supportPhone: _stringOrEmpty(document['supportPhone']),
    supportWhatsapp: _stringOrEmpty(document['supportWhatsapp']),
    supportEmail: _stringOrEmpty(document['supportEmail']),
    supportHours: _stringOrEmpty(document['supportHours']),
    logoUrl: _stringOrEmpty(document['logoUrl']),
    description: _stringOrEmpty(document['description']),
    city: _stringOrEmpty(document['city']),
  );
}

String _stringOrEmpty(Object? value) => value is String ? value : '';

Map<String, Object?> agencyToJson(Agency agency) {
  return <String, Object?>{
    'id': agency.id,
    'name': agency.name,
    'address': agency.address,
    'waitingCount': agency.waitingCount,
    // Horaires et état d'ouverture : sans eux, une agence relue hors ligne
    // afficherait « Ouverte » par défaut, quel que soit l'instant.
    'isOpen': agency.isOpen,
    'opensAt': agency.opensAt,
    'closesAt': agency.closesAt,
    'latitude': agency.latitude,
    'longitude': agency.longitude,
    'city': agency.city,
    'operatingHours': agency.operatingHours,
    'description': agency.description,
    'logoUrl': agency.logoUrl,
  };
}

Agency? agencyFromJson(Object? document) {
  if (document is! Map) {
    return null;
  }
  final id = document['id'];
  final name = document['name'];
  if (id is! String || name is! String) {
    return null;
  }
  final waitingCount = document['waitingCount'];
  final isOpen = document['isOpen'];
  return Agency(
    id: id,
    name: name,
    address: document['address'] is String ? document['address'] as String : '',
    waitingCount: waitingCount is int ? waitingCount : 0,
    isOpen: isOpen is bool ? isOpen : true,
    opensAt: document['opensAt'] is String
        ? document['opensAt'] as String
        : null,
    closesAt: document['closesAt'] is String
        ? document['closesAt'] as String
        : null,
    latitude: document['latitude'] is num
        ? (document['latitude'] as num).toDouble()
        : null,
    longitude: document['longitude'] is num
        ? (document['longitude'] as num).toDouble()
        : null,
    city: document['city'] is String ? document['city'] as String : null,
    operatingHours: document['operatingHours'] is Map
        ? Map<String, dynamic>.from(document['operatingHours'] as Map)
        : null,
    description: document['description'] is String
        ? document['description'] as String
        : null,
    logoUrl: document['logoUrl'] is String
        ? document['logoUrl'] as String
        : null,
  );
}

Map<String, Object?> agencyServiceToJson(AgencyService service) {
  return <String, Object?>{
    'id': service.id,
    'name': service.name,
    'description': service.description,
    'waitingCount': service.waitingCount,
    'estimatedWaitMinutes': service.estimatedWaitMinutes,
    'avgDurationMinutes': service.avgDurationMinutes,
    'requirements': service.requirements,
    'bookingRequiresConfirmation': service.bookingRequiresConfirmation,
  };
}

AgencyService? agencyServiceFromJson(Object? document) {
  if (document is! Map) {
    return null;
  }
  final id = document['id'];
  final name = document['name'];
  if (id is! String || name is! String) {
    return null;
  }
  final waitingCount = document['waitingCount'];
  final eta = document['estimatedWaitMinutes'];
  return AgencyService(
    id: id,
    name: name,
    description: document['description'] is String
        ? document['description'] as String
        : '',
    waitingCount: waitingCount is int ? waitingCount : 0,
    estimatedWaitMinutes: eta is int ? eta : null,
    avgDurationMinutes: document['avgDurationMinutes'] is int
        ? document['avgDurationMinutes'] as int
        : null,
    requirements: document['requirements'] is String
        ? document['requirements'] as String
        : null,
    bookingRequiresConfirmation:
        document['bookingRequiresConfirmation'] as bool? ?? false,
  );
}

/// Convertit une liste JSON en liste typée, en ignorant les entrées invalides.
List<T> decodeList<T>(Object? document, T? Function(Object?) decode) {
  if (document is! List) {
    return <T>[];
  }
  final decoded = <T>[];
  for (final entry in document) {
    final value = decode(entry);
    if (value != null) {
      decoded.add(value);
    }
  }
  return decoded;
}

OrganizationType _typeFromName(Object? name) {
  return OrganizationType.values.firstWhere(
    (type) => type.name == name,
    orElse: () => OrganizationType.bank,
  );
}
