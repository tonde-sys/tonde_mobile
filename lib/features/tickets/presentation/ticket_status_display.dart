import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Traduit le statut persistant du ticket vers le statut d'affichage.
///
/// Les deux énumérations ne couvrent pas la même chose : [QueueStatus] décrit
/// ce que le flux temps réel vient de dire, avec les quatre états que l'écran
/// sait peindre ; [TicketStatus] suit la machine à états complète du serveur,
/// y compris les états transitoires. Un ticket transféré ou incomplet reste,
/// pour le client, un ticket qui attend son rappel.
QueueStatus queueStatusOf(TicketStatus status) => switch (status) {
  TicketStatus.waiting ||
  TicketStatus.transferred ||
  TicketStatus.incomplete => QueueStatus.waiting,
  TicketStatus.called => QueueStatus.called,
  TicketStatus.serving => QueueStatus.inService,
  TicketStatus.absent => QueueStatus.absent,
  TicketStatus.done || TicketStatus.cancelled => QueueStatus.done,
};

/// Libellé traduit d'un statut de file.
///
/// Vit ici et non dans le badge : le widget d'écran d'accueil écrit le même
/// texte dans un `RemoteViews`, sans widget Flutter. Deux tables de
/// correspondance donneraient tôt ou tard deux formulations pour le même état.
String queueStatusLabelOf(AppLocalizations l10n, QueueStatus status) =>
    switch (status) {
      QueueStatus.waiting => l10n.trackingStatusWaiting,
      QueueStatus.called => l10n.trackingStatusCalled,
      QueueStatus.inService => l10n.trackingStatusInService,
      QueueStatus.absent => l10n.trackingStatusAbsent,
      QueueStatus.done => l10n.trackingStatusDone,
    };

/// Statut à afficher pour [ticket], le flux temps réel primant sur
/// l'enregistrement local — sauf pour un ticket clos.
///
/// Un ticket clos fait foi même si un dernier message de file arrive encore :
/// sinon un ticket déjà servi se réafficherait « En attente ». Toutes les
/// surfaces (carte d'accueil, pass, notifications) passent par ici, pour
/// qu'aucune ne dise autre chose que les autres.
QueueStatus effectiveQueueStatusOf(Ticket ticket, QueueSnapshot? snapshot) {
  if (ticket.isClosed) {
    return QueueStatus.done;
  }
  final live = snapshot?.status;
  // Reprise acceptée par le serveur : le ticket dit déjà « en attente »
  // pendant que le flux répète encore l'absence d'avant. Le geste du client
  // est plus récent que l'écho — c'est lui qu'on affiche.
  if (live == QueueStatus.absent && ticket.status == TicketStatus.waiting) {
    return QueueStatus.waiting;
  }
  return live ?? queueStatusOf(ticket.status);
}

/// Vrai quand le client attend et que personne n'est devant lui.
///
/// La position 0 veut dire « inconnue » (file dégradée) : elle ne fait pas de
/// lui le prochain, et l'annoncer serait la pire erreur possible.
bool isNextInLine(QueueStatus status, int position) =>
    status == QueueStatus.waiting && position == 1;

/// Titre au-dessus du ticket sur l'accueil : l'état exact, en une phrase.
///
/// « Vous êtes dans la file » ne vaut que pour un ticket qui attend : un
/// client appelé, au guichet ou absent doit lire *ce qui lui arrive*.
String activeTicketHeadlineOf(
  AppLocalizations l10n,
  QueueStatus status, {
  required int position,
}) => switch (status) {
  QueueStatus.waiting when isNextInLine(status, position) => l10n.stateNext,
  QueueStatus.waiting => l10n.heroTitleActive,
  QueueStatus.called => l10n.trackingCalledBanner,
  QueueStatus.inService => l10n.stateAtCounterTitle,
  QueueStatus.absent => l10n.notifAbsentTitle,
  QueueStatus.done => l10n.notifServedTitle,
};

/// Valeur courte de la ligne « État » quand le ticket n'attend plus.
///
/// `null` pour un ticket en attente : ses mesures (personnes devant, attente)
/// disent déjà tout.
String? ticketStateValueOf(
  AppLocalizations l10n,
  QueueStatus status, {
  TicketStatus? closedAs,
}) => switch (status) {
  QueueStatus.waiting => null,
  QueueStatus.called => l10n.stateCalledValue,
  QueueStatus.inService => l10n.stateAtCounterValue,
  QueueStatus.absent => l10n.trackingStatusAbsent,
  QueueStatus.done =>
    closedAs == TicketStatus.cancelled
        ? l10n.historyCancelled
        : l10n.ticketServed,
};

/// Phrase d'explication sous l'état, quand elle apprend quelque chose.
String? ticketStateDetailOf(
  AppLocalizations l10n,
  QueueStatus status, {
  String? counter,
  TicketStatus? closedAs,
}) {
  final desk = counter == null || counter.isEmpty ? null : counter;
  switch (status) {
    case QueueStatus.waiting:
      return null;
    case QueueStatus.called:
      return desk == null
          ? l10n.trackingCalledBannerBody
          : l10n.stateCalledBody(desk);
    case QueueStatus.inService:
      return desk == null
          ? l10n.stateAtCounterBodyNoCounter
          : l10n.stateAtCounterBody(desk);
    case QueueStatus.absent:
      return l10n.stateAbsentBody;
    case QueueStatus.done:
      return closedAs == TicketStatus.cancelled
          ? l10n.stateCancelledBody
          : l10n.stateDoneBody;
  }
}
