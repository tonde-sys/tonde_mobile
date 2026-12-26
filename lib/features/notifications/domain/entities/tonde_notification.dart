/// Étapes de la vie d'un ticket qui méritent une notification.
///
/// La liste suit le document produit : les quatre premières étapes sont le
/// socle du MVP, les suivantes sont déjà modélisées parce que le flux temps
/// réel les expose (absence, reprise, fin de service).
enum TondeNotificationKind {
  /// Le ticket vient d'être créé et enregistré.
  ticketConfirmed,

  /// Il reste une dizaine de personnes devant le client.
  queueProgress,

  /// Le tour du client approche (environ trois personnes).
  turnApproaching,

  /// Le numéro est appelé au guichet.
  called,

  /// Rappel : le numéro est toujours appelé, le client ne s'est pas présenté.
  presentationReminder,

  /// L'agent a déclaré le client absent.
  absent,

  /// Le ticket a été réactivé après une absence.
  resumed,

  /// La prise en charge est terminée.
  served,

  /// Plus personne devant le client : il sera appelé au prochain tour.
  nextInLine,

  /// Le client est pris en charge au guichet.
  inService,

  /// Le guichet où se présenter a changé (réaffectation par l'agence).
  counterChanged,

  /// Le ticket a été annulé ou a expiré sans être servi.
  cancelled,

  /// Événement de rendez-vous (confirmé, rappel, reprogrammé, annulé…).
  bookingUpdate,

  /// Un créneau s'est libéré pour une alerte « Me prévenir » à laquelle le
  /// visiteur s'était abonné.
  slotAvailable,
}

/// Poids d'une notification pour l'utilisateur, donc son canal Android.
///
/// Trois niveaux, pas deux : « vous êtes le prochain » mérite une bannière et
/// un son, mais pas la sonnerie d'appel — sinon le client croit être appelé
/// et se présente trop tôt, ou finit par ignorer la vraie sonnerie.
enum TondeNotificationLevel {
  /// Suivi silencieux : progression, confirmation, fin de passage.
  info,

  /// Bannière et son court du système : tour proche, absence, annulation.
  alert,

  /// Sonnerie d'appel : le numéro est appelé au guichet.
  urgent,
}

/// Notification destinée à l'usager, prête à être affichée.
///
/// L'objet est volontairement indépendant du système d'affichage : le même
/// message alimente la bannière du téléphone et l'historique dans
/// l'application, ce qui garantit qu'ils ne divergent jamais.
final class TondeNotification {
  const TondeNotification({
    required this.kind,
    required this.title,
    required this.body,
    required this.ticketNumber,
    required this.sentAt,
    this.urgent = false,
    this.important = false,
    this.read = false,
    this.step,
    this.ticketId,
    this.serverId,
  });

  final TondeNotificationKind kind;
  final String title;
  final String body;

  /// Ticket concerné : sert à ne jamais mélanger deux files dans l'historique.
  final String ticketNumber;

  final DateTime sentAt;

  /// Vrai pour l'appel au guichet et le rappel : ces messages doivent
  /// interrompre l'utilisateur, les autres peuvent attendre.
  final bool urgent;

  /// Vrai pour les étapes qui méritent une bannière sans être un appel
  /// (tour proche, prochain, absence, changement de guichet, annulation).
  final bool important;

  /// Niveau effectif : l'urgence l'emporte sur l'importance.
  TondeNotificationLevel get level => urgent
      ? TondeNotificationLevel.urgent
      : important
      ? TondeNotificationLevel.alert
      : TondeNotificationLevel.info;

  /// Précision d'unicité pour une étape qui peut revenir sur un même ticket
  /// (palier de progression, nouveau guichet, nouvel appel après une reprise).
  final String? step;

  /// Identifiant serveur du ticket, quand il est connu.
  ///
  /// Sert d'étiquette à la notification système, la même que celle des push
  /// du backend (`ticket-<id>`) : une alerte locale et un push du même ticket
  /// se remplacent au lieu de s'empiler.
  final String? ticketId;

  /// Identifiant de la ligne `notifications` du serveur (pour la fusion avec
  /// la boîte de réception serveur sans doublon).
  final String? serverId;

  /// Vrai une fois que l'usager a ouvert la notification dans l'application.
  ///
  /// Une alerte non lue se distingue visuellement et compte dans la pastille ;
  /// une alerte lue reste consultable mais ne réclame plus l'attention.
  final bool read;

  TondeNotification copyWith({bool? read}) {
    return TondeNotification(
      kind: kind,
      title: title,
      body: body,
      ticketNumber: ticketNumber,
      sentAt: sentAt,
      urgent: urgent,
      important: important,
      read: read ?? this.read,
      step: step,
      ticketId: ticketId,
      serverId: serverId,
    );
  }

  /// Clé d'unicité : une même étape ne se répète pas pour un même ticket, et
  /// une ligne serveur est identifiée par son propre id.
  String get dedupKey => serverId != null
      ? 'server:$serverId'
      : (step == null
            ? '${kind.name}:$ticketNumber'
            : '${kind.name}:$ticketNumber:$step');
}

/// Suivi en direct d'un ticket, affiché dans le tiroir du téléphone.
///
/// Une seule notification par ticket, mise à jour en place à chaque
/// mouvement de la file (position, attente, guichet), sans son ni vibration.
/// Les étapes importantes, elles, passent par [TondeNotification] et
/// remplacent ce suivi le temps d'alerter.
final class LiveTicketNotification {
  const LiveTicketNotification({
    required this.ticketNumber,
    required this.title,
    required this.body,
    this.ticketId,
    this.progress,
  });

  final String ticketNumber;
  final String? ticketId;
  final String title;
  final String body;

  /// Avancement dans la file, de 0 à 100, ou `null` pour masquer la barre.
  final int? progress;

  @override
  bool operator ==(Object other) =>
      other is LiveTicketNotification &&
      other.ticketNumber == ticketNumber &&
      other.ticketId == ticketId &&
      other.title == title &&
      other.body == body &&
      other.progress == progress;

  @override
  int get hashCode =>
      Object.hash(ticketNumber, ticketId, title, body, progress);
}
