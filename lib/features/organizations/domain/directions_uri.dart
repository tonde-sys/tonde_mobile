/// Construit l'URL Google Maps d'itinéraire pour une agence (coordonnées en
/// priorité, sinon adresse textuelle). Null si aucune information exploitable.
Uri? directionsUriFor({
  double? latitude,
  double? longitude,
  String? address,
  String? city,
}) {
  if (latitude != null && longitude != null) {
    return Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude',
    );
  }
  final parts = [
    if (address != null && address.trim().isNotEmpty) address.trim(),
    if (city != null && city.trim().isNotEmpty) city.trim(),
  ];
  if (parts.isEmpty) return null;
  return Uri.parse(
    'https://www.google.com/maps/dir/?api=1&destination=${Uri.encodeComponent(parts.join(', '))}',
  );
}
