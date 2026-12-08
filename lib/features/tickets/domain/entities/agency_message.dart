/// Importance d'un message de l'agence, choisie par le superviseur.
enum AgencyMessageLevel {
  info,
  warning,
  urgent;

  static AgencyMessageLevel fromWire(Object? raw) =>
      switch (raw?.toString().toLowerCase()) {
        'warning' => AgencyMessageLevel.warning,
        'urgent' => AgencyMessageLevel.urgent,
        _ => AgencyMessageLevel.info,
      };
}

/// Message diffusé par l'agence à toute sa salle d'attente.
///
/// « Le guichet 2 ferme à 15 h », « coupure réseau, patientez » : ce que le
/// personnel annonçait à voix haute, et que le client parti attendre dehors
/// n'entendait pas. Un seul message à la fois par agence ; il expire de
/// lui-même (`expires_at`), et l'agence peut le retirer avant.
///
/// Sources, toutes équivalentes : l'événement `broadcast_message` en direct,
/// le champ `agency_message` du snapshot de connexion, et le même champ sur
/// `GET /tickets/{id}` et `GET /tickets/active` (polling de secours).
final class AgencyMessage {
  const AgencyMessage({
    required this.id,
    required this.text,
    required this.level,
    this.sentAt,
    this.expiresAt,
  });

  final String id;
  final String text;
  final AgencyMessageLevel level;
  final DateTime? sentAt;

  /// Fin de validité annoncée par le serveur. Le téléphone la respecte même
  /// hors ligne : un message périmé gardé en cache n'est plus affiché.
  final DateTime? expiresAt;

  bool isActiveAt(DateTime now) {
    final end = expiresAt;
    return end == null || now.isBefore(end);
  }

  /// Lit un message du serveur ; null si la charge ne porte pas de texte
  /// (message retiré : `message: null`).
  static AgencyMessage? fromJson(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final text = raw['message'];
    if (text is! String || text.trim().isEmpty) {
      return null;
    }
    final id = raw['id']?.toString();
    return AgencyMessage(
      id: id == null || id.isEmpty ? text.hashCode.toString() : id,
      text: text.trim(),
      level: AgencyMessageLevel.fromWire(raw['level']),
      sentAt: _date(raw['sent_at']),
      expiresAt: _date(raw['expires_at']),
    );
  }

  /// Forme du cache local, identique à celle du serveur pour n'avoir qu'un
  /// seul lecteur.
  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'message': text,
    'level': level.name,
    'sent_at': sentAt?.toUtc().toIso8601String(),
    'expires_at': expiresAt?.toUtc().toIso8601String(),
  };

  static DateTime? _date(Object? value) {
    final raw = value?.toString();
    if (raw == null || raw.isEmpty) {
      return null;
    }
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      return null;
    }
    // Le backend écrit ses dates en UTC ; une date sans fuseau est lue ainsi.
    final hasZone =
        raw.endsWith('Z') || RegExp(r'[+-]\d\d:?\d\d$').hasMatch(raw);
    return hasZone
        ? parsed
        : DateTime.utc(
            parsed.year,
            parsed.month,
            parsed.day,
            parsed.hour,
            parsed.minute,
            parsed.second,
            parsed.millisecond,
          );
  }

  @override
  bool operator ==(Object other) =>
      other is AgencyMessage &&
      other.id == id &&
      other.text == text &&
      other.level == level &&
      other.sentAt == sentAt &&
      other.expiresAt == expiresAt;

  @override
  int get hashCode => Object.hash(id, text, level, sentAt, expiresAt);
}
