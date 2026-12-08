import 'package:tonde/features/tickets/domain/entities/agency_message.dart';

/// Statut d'un ticket dans la file d'attente, tel que rapporté par le backend.
///
/// Le mobile n'arbitre jamais ce statut : il affiche ce que le serveur envoie.
enum QueueStatus {
  /// Le ticket attend son tour.
  waiting,

  /// Le numéro vient d'être appelé au guichet.
  called,

  /// Le client est en cours de prise en charge.
  inService,

  /// Le client ne s'est pas présenté.
  absent,

  /// Le service est terminé ou le ticket annulé.
  ///
  /// Distinct de [inService] : le guichet a fini, le client n'est plus attendu.
  /// Sans cet état, un ticket clôturé retombait sur [waiting] — l'écran
  /// affichait « En attente » pour un service déjà rendu, et la surveillance de
  /// fin de prise en charge ne se déclenchait jamais, laissant le client bloqué
  /// sur un ticket qui ne comptait plus.
  done;

  /// Convertit la valeur brute du flux en statut connu.
  ///
  /// Le contrat est désormais figé (statuts en minuscules du backend), mais les
  /// graphies historiques restent tolérées ; toute valeur inconnue retombe sur
  /// [QueueStatus.waiting] plutôt que de faire échouer l'affichage.
  static QueueStatus fromWire(Object? raw) {
    return switch (raw?.toString().toLowerCase()) {
      'called' || 'calling' || 'now_calling' => QueueStatus.called,
      'serving' || 'in_service' || 'in_progress' => QueueStatus.inService,
      'absent' || 'no_show' || 'missed' => QueueStatus.absent,
      'done' || 'completed' || 'cancelled' || 'canceled' || 'expired' =>
        QueueStatus.done,
      // TRANSFERRED et INCOMPLETE sont encore ACTIFS côté serveur : le client
      // sera rappelé, il reste donc « en attente » pour lui.
      _ => QueueStatus.waiting,
    };
  }
}

/// Guichet momentanément en pause, avec son heure de reprise annoncée.
final class CounterPauseInfo {
  const CounterPauseInfo({required this.name, this.pausedUntil});

  final String name;
  final DateTime? pausedUntil;

  static CounterPauseInfo? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['name']?.toString();
    if (name == null || name.isEmpty) return null;
    final until = raw['paused_until']?.toString();
    return CounterPauseInfo(
      name: name,
      pausedUntil: until == null || until.isEmpty ? null : DateTime.tryParse(until),
    );
  }
}

/// Photo instantanée de la position du client dans la file.
///
/// Chaque message du flux WebSocket (ou chaque réponse du polling de secours)
/// produit un [QueueSnapshot] complet : le mobile remplace l'état précédent au
/// lieu de le recomposer, ce qui évite toute dérive entre deux sources.
final class QueueSnapshot {
  const QueueSnapshot({
    required this.ticketNumber,
    required this.position,
    required this.estimatedMinutes,
    required this.status,
    required this.updatedAt,
    this.calledNumber,
    this.counterLabel,
    this.qrPayload,
    this.etaVersion,
    this.etaCalculatedAt,
    this.pausedCounters = const [],
    this.totalInQueue = 0,
    this.presentBefore,
    this.absentWarning = false,
    this.calledAt,
    this.servedAt,
    this.doneAt,
    this.recoveryExpiresAt,
    this.recoveryAllowed,
    this.missedCount,
    this.missedLimit,
    this.cancelled = false,
    this.agencyMessage,
    this.agencyMessageKnown = false,
  });

  /// Lit un message du flux.
  ///
  /// [previous] porte l'état déjà affiché. Il n'est pas décoratif : les messages
  /// `queue_update` poussés en direct ne transportent PAS le statut (seul le
  /// snapshot de connexion le fait). Sans lui, chaque mise à jour de position
  /// ramènerait un ticket « appelé » à « en attente », et le client verrait son
  /// écran régresser à chaque mouvement de file.
  factory QueueSnapshot.fromJson(
    Map<String, dynamic> json, {
    DateTime? now,
    QueueSnapshot? previous,
  }) {
    final rawPosition = _asInt(
      json['position'] ?? json['rank'] ?? json['place'],
    );
    final called = json['current_called_number'] ?? json['called_number'];
    final counter = json['counter_name'] ?? json['counter'] ?? json['desk'];
    final qr = json['qr_payload'] ?? json['qr'];
    final hasStatus = json['status'] != null;
    final etaVersion = _asInt(json['eta_version']);
    // Le serveur date son estimation. C'est cette heure-là — et non l'heure de
    // réception sur le téléphone — qui sert de point de départ au compte à
    // rebours : un message reçu avec plusieurs secondes de retard ne doit pas
    // annoncer une attente plus longue qu'elle ne l'est.
    final rawCalculatedAt = json['eta_calculated_at']?.toString();
    final etaCalculatedAt = (rawCalculatedAt == null || rawCalculatedAt.isEmpty)
        ? null
        : DateTime.tryParse(rawCalculatedAt);
    final incomingEta = _asInt(
      json['estimated_wait_minutes'] ??
          json['estimated_minutes'] ??
          json['eta_minutes'],
    );
    final status = hasStatus
        ? QueueStatus.fromWire(json['status'])
        : (previous?.status ?? QueueStatus.waiting);
    // L'échéance de présentation n'existe que pendant l'appel. Le serveur la
    // donne dans le snapshot de (re)connexion (`present_before`) — c'est ce
    // qui rend le compte à rebours à un téléphone redémarré pendant l'appel —
    // et les événements `your_turn` / `absent_warning` la recalent. Un
    // `queue_update` qui ne la porte pas garde celle déjà connue tant que le
    // ticket reste appelé ; tout autre statut l'efface.
    final stillCalled = status == QueueStatus.called;
    final serverDeadline = _asDate(json['present_before']);
    // Fenêtre et droit de reprise : seulement pendant l'absence. Ils viennent
    // de `ticket_absent` en direct ou du snapshot de reconnexion ; un message
    // partiel garde les valeurs connues tant que le ticket reste absent.
    final stillAbsent = status == QueueStatus.absent;
    final rawAllowed = json['recovery_allowed'];
    return QueueSnapshot(
      ticketNumber: (json['ticket_number'] ?? json['number'] ?? '').toString(),
      // La position 0 est une information, pas une absence : le backend la
      // renvoie pour un ticket appelé ou servi, et pour une file Redis
      // indisponible. La forcer à 1 annoncerait « vous êtes le prochain » à un
      // client déjà au guichet.
      position: rawPosition == null || rawPosition < 0 ? 1 : rawPosition,
      // Un ETA `null` envoyé par le backend AWTE signifie « pas de prévision
      // fiable ». On ne le remplace PAR une ancienne valeur que pour les
      // serveurs historiques qui n'envoient pas encore `eta_version` : sinon le
      // client afficherait indéfiniment une estimation périmée.
      estimatedMinutes: incomingEta ??
          (etaVersion == null ? previous?.estimatedMinutes : null),
      status: status,
      updatedAt: now ?? DateTime.now(),
      calledNumber: called?.toString() ?? previous?.calledNumber,
      counterLabel: counter?.toString() ?? previous?.counterLabel,
      qrPayload: qr?.toString() ?? previous?.qrPayload,
      etaVersion: etaVersion ?? previous?.etaVersion,
      etaCalculatedAt: etaCalculatedAt,
      pausedCounters: json.containsKey('paused_counters')
          ? _parsePausedCounters(json['paused_counters'])
          : (previous?.pausedCounters ?? const []),
      // Longueur de la file, pour situer la position : « 4e sur 12 » se lit
      // mieux que « 4e ». Absente de certains messages, d'où le repli sur la
      // valeur déjà connue plutôt que sur zéro — un zéro ferait disparaître la
      // progression à chaque mise à jour partielle.
      totalInQueue: _asInt(json['total_in_queue']) ?? previous?.totalInQueue ?? 0,
      presentBefore: stillCalled
          ? (serverDeadline ?? previous?.presentBefore)
          : null,
      absentWarning: stillCalled && (previous?.absentWarning ?? false),
      calledAt: _asDate(json['called_at']) ?? previous?.calledAt,
      servedAt: _asDate(json['served_at']) ?? previous?.servedAt,
      doneAt: _asDate(json['done_at']) ?? previous?.doneAt,
      recoveryExpiresAt: stillAbsent
          ? (_asDate(json['recovery_expires_at']) ??
                previous?.recoveryExpiresAt)
          : null,
      recoveryAllowed: stillAbsent
          ? (rawAllowed is bool ? rawAllowed : previous?.recoveryAllowed)
          : null,
      missedCount: _asInt(json['missed_count']) ?? previous?.missedCount,
      missedLimit: _asInt(json['missed_limit']) ?? previous?.missedLimit,
      cancelled: hasStatus
          ? _isCancelledWire(json['status'])
          : (previous?.cancelled ?? false),
      // Le snapshot de connexion et le polling portent toujours la clé
      // `agency_message` (null = aucun message). Un `queue_update` partiel ne
      // la porte pas : le message connu reste affiché.
      agencyMessage: json.containsKey('agency_message')
          ? AgencyMessage.fromJson(json['agency_message'])
          : previous?.agencyMessage,
      agencyMessageKnown:
          json.containsKey('agency_message') ||
          (previous?.agencyMessageKnown ?? false),
    );
  }

  /// Statuts serveur qui ferment le ticket SANS service rendu.
  static bool _isCancelledWire(Object? raw) => switch (raw
      ?.toString()
      .toLowerCase()) {
    'cancelled' || 'canceled' || 'expired' => true,
    _ => false,
  };

  final String ticketNumber;

  /// Rang du client dans la file, à partir de 1.
  final int position;

  /// Temps d'attente estimé, calculé par le serveur.
  ///
  /// Null quand aucune capacité fiable ne permet de calculer une prévision :
  /// l'écran affiche alors « Estimation en cours », jamais « 0 min ».
  final int? estimatedMinutes;

  /// Version du contrat ETA du serveur. Null sur un serveur historique.
  final int? etaVersion;

  /// Instant auquel le serveur a calculé [estimatedMinutes].
  ///
  /// Sert de point de départ au compte à rebours. Les serveurs historiques ne
  /// l'envoient pas : le mobile retombe alors sur l'heure de réception.
  final DateTime? etaCalculatedAt;

  /// Début de la fenêtre d'attente estimée, pour le compte à rebours.
  DateTime get etaStart => etaCalculatedAt ?? updatedAt;

  /// Guichets en pause de l'agence, avec leur heure de reprise si elle est connue.
  final List<CounterPauseInfo> pausedCounters;

  final QueueStatus status;

  final DateTime updatedAt;

  /// Numéro actuellement appelé au guichet, si le backend le fournit.
  final String? calledNumber;

  /// Libellé du guichet, par exemple « Guichet 3 ».
  final String? counterLabel;

  /// Nombre de tickets encore en attente dans la file, ce ticket compris.
  ///
  /// Zéro quand le serveur ne le dit pas (file dégradée, message partiel) :
  /// ce qui en dépend est alors masqué plutôt qu'inventé.
  final int totalInQueue;

  /// Charge utile du QR code, signée par le backend.
  final String? qrPayload;

  /// Heure limite pour se présenter au guichet, une fois appelé.
  ///
  /// Calculée à la réception de `your_turn` (`timeout_seconds`) puis affinée
  /// par `absent_warning` (`seconds_left`). Null hors de l'état « appelé », et
  /// aussi après un redémarrage de l'application : le snapshot de connexion ne
  /// transporte pas l'échéance, et le mobile n'en invente pas.
  final DateTime? presentBefore;

  /// Vrai quand le serveur a prévenu que le passage en « absent » est proche.
  final bool absentWarning;

  /// Horodatages du cycle de vie, quand le serveur les transmet (snapshot de
  /// connexion, `ticket_done`) ou que le téléphone a vu l'événement en direct.
  final DateTime? calledAt;
  final DateTime? servedAt;
  final DateTime? doneAt;

  /// Fin de la fenêtre de reprise d'un ticket absent (serveur).
  final DateTime? recoveryExpiresAt;

  /// Le serveur autorise-t-il le retour en file ? Null s'il ne le dit pas.
  final bool? recoveryAllowed;

  /// Absences enregistrées, et plafond du serveur, quand ils sont transmis.
  final int? missedCount;
  final int? missedLimit;

  /// Vrai quand [QueueStatus.done] veut dire « annulé », pas « servi ».
  ///
  /// [QueueStatus] regroupe les deux fins ; sans cette nuance, un ticket
  /// annulé par le système (fenêtre de reprise écoulée, agence fermée)
  /// s'afficherait « Merci, passage terminé ».
  final bool cancelled;

  /// Message de l'agence à la salle d'attente, s'il y en a un.
  final AgencyMessage? agencyMessage;

  /// Vrai dès que le serveur s'est prononcé sur le message de l'agence, même
  /// pour dire « aucun ». Tant qu'il ne l'a pas fait (serveur ancien, premier
  /// message partiel), le message gardé en cache n'est pas effacé.
  final bool agencyMessageKnown;

  /// Nombre de personnes devant le client.
  int get peopleAhead => position > 1 ? position - 1 : 0;

  /// Vrai quand la file n'attend plus rien du client.
  bool get isTerminal =>
      status == QueueStatus.inService ||
      status == QueueStatus.absent ||
      status == QueueStatus.done;

  QueueSnapshot copyWith({
    int? position,
    int? estimatedMinutes,
    bool clearEstimatedMinutes = false,
    QueueStatus? status,
    DateTime? updatedAt,
    String? calledNumber,
    String? counterLabel,
    String? qrPayload,
    int? etaVersion,
    DateTime? etaCalculatedAt,
    List<CounterPauseInfo>? pausedCounters,
    int? totalInQueue,
    DateTime? presentBefore,
    bool clearPresentBefore = false,
    bool? absentWarning,
    DateTime? calledAt,
    DateTime? servedAt,
    DateTime? doneAt,
    DateTime? recoveryExpiresAt,
    bool? recoveryAllowed,
    int? missedCount,
    int? missedLimit,
    bool? cancelled,
    AgencyMessage? agencyMessage,
    bool clearAgencyMessage = false,
  }) {
    // La fenêtre de reprise n'a de sens que pendant l'absence : tout autre
    // statut l'efface, comme l'échéance d'appel hors de l'appel.
    final absent = (status ?? this.status) == QueueStatus.absent;
    return QueueSnapshot(
      ticketNumber: ticketNumber,
      position: position ?? this.position,
      estimatedMinutes: clearEstimatedMinutes
          ? null
          : (estimatedMinutes ?? this.estimatedMinutes),
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
      calledNumber: calledNumber ?? this.calledNumber,
      counterLabel: counterLabel ?? this.counterLabel,
      qrPayload: qrPayload ?? this.qrPayload,
      etaVersion: etaVersion ?? this.etaVersion,
      etaCalculatedAt: etaCalculatedAt ?? this.etaCalculatedAt,
      pausedCounters: pausedCounters ?? this.pausedCounters,
      totalInQueue: totalInQueue ?? this.totalInQueue,
      presentBefore: clearPresentBefore
          ? null
          : (presentBefore ?? this.presentBefore),
      absentWarning: absentWarning ?? this.absentWarning,
      calledAt: calledAt ?? this.calledAt,
      servedAt: servedAt ?? this.servedAt,
      doneAt: doneAt ?? this.doneAt,
      recoveryExpiresAt: absent
          ? (recoveryExpiresAt ?? this.recoveryExpiresAt)
          : null,
      recoveryAllowed: absent
          ? (recoveryAllowed ?? this.recoveryAllowed)
          : null,
      missedCount: missedCount ?? this.missedCount,
      missedLimit: missedLimit ?? this.missedLimit,
      cancelled: cancelled ?? this.cancelled,
      agencyMessage: clearAgencyMessage
          ? null
          : (agencyMessage ?? this.agencyMessage),
      agencyMessageKnown:
          agencyMessageKnown ||
          clearAgencyMessage ||
          agencyMessage != null,
    );
  }

  static DateTime? _asDate(Object? value) => parseServerDate(value);

  static int? _asInt(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.round();
    }
    return int.tryParse(value?.toString() ?? '');
  }

  static List<CounterPauseInfo> _parsePausedCounters(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .map(CounterPauseInfo.fromJson)
        .whereType<CounterPauseInfo>()
        .toList(growable: false);
  }
}

/// Date ISO du serveur, ou null. Une date sans décalage est lue en UTC :
/// c'est la convention du backend.
DateTime? parseServerDate(Object? value) {
  final raw = value?.toString();
  if (raw == null || raw.isEmpty) {
    return null;
  }
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) {
    return null;
  }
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
          parsed.microsecond,
        );
}
