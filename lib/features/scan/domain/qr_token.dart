/// Extrait le jeton de ticket d'un QR code scanné.
///
/// Le backend identifie un ticket par son `qr_token` (UUID aléatoire). Selon
/// le support, le QR porte le jeton seul, ou une adresse qui le contient
/// (`…/tickets/qr/<jeton>`, `?token=<jeton>`). Tout autre contenu — un lien
/// de site, une carte de visite — n'est pas un ticket TONDE : null, et
/// l'écran continue de chercher au lieu d'interroger le serveur pour rien.
String? extractQrToken(String? raw) {
  final value = raw?.trim() ?? '';
  if (value.isEmpty || value.length > 512) {
    return null;
  }
  final uuid = _uuid.firstMatch(value);
  if (uuid != null) {
    return uuid.group(0)!.toLowerCase();
  }
  final uri = Uri.tryParse(value);
  if (uri != null && uri.hasScheme) {
    final token = uri.queryParameters['token'] ?? uri.queryParameters['qr'];
    if (token != null && _plainToken.hasMatch(token)) {
      return token;
    }
    final segments = uri.pathSegments;
    final index = segments.indexOf('qr');
    if (index >= 0 && index + 1 < segments.length) {
      final candidate = segments[index + 1];
      if (_plainToken.hasMatch(candidate)) {
        return candidate;
      }
    }
    return null;
  }
  // Jeton nu, sans espace ni ponctuation exotique.
  return _plainToken.hasMatch(value) ? value : null;
}

final RegExp _uuid = RegExp(
  r'[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}',
);

final RegExp _plainToken = RegExp(r'^[A-Za-z0-9_\-]{16,128}$');
