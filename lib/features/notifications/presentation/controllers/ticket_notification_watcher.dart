import 'dart:async';

import 'package:tonde/features/notifications/domain/entities/tonde_notification.dart';
import 'package:tonde/features/notifications/domain/notification_service.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Message prêt à composer, une fois la langue connue.
typedef _Message = ({String title, String body});

/// Décide **quand** notifier, à partir du ticket et du flux de la file.
///
/// Cette classe ne connaît ni Flutter ni le système de notifications : elle
/// reçoit des instantanés et rend des [TondeNotification]. C'est ce qui permet
/// de la tester sans téléphone, et de brancher plus tard un vrai service push
/// sans réécrire la règle métier.
///
/// Deux sorties, une seule entrée dans le tiroir du téléphone :
///  * les **étapes** (confirmé, paliers de progression, tour proche, prochain,
///    appelé, rappel, au guichet, changement de guichet, absent, réactivé,
///    terminé, annulé) alertent et rejoignent l'historique de l'application ;
///  * entre deux étapes, le **suivi en direct** ([LiveTicketNotification])
///    met à jour la même notification en silence : personnes devant, attente,
///    guichet. Le tiroir dit toujours l'état exact du ticket.
///
/// Chaque étape n'est émise qu'une fois par ticket et par « cycle » ([_sent]) :
/// le flux temps réel répète la même position plusieurs fois, et l'usager ne
/// doit pas recevoir dix fois le même message. Un retour en file (après une
/// absence, ou une remise en file par l'agence) ouvre un nouveau cycle : le
/// client qui revient doit être prévenu de nouveau quand son tour approche et
/// quand il est rappelé.
final class TicketNotificationWatcher {
  TicketNotificationWatcher({
    required NotificationService service,
    required Future<AppLocalizations> Function() localizations,
    required void Function(TondeNotification notification) onDelivered,
    this.reminderDelay = const Duration(seconds: 90),
    this.progressMilestones = const <int>[10, 5],
    this.approachingThreshold = 3,
    this.confirmationWindow = const Duration(minutes: 15),
    bool Function()? isEnabled,
    DateTime Function()? clock,
  }) : _service = service,
       _localizations = localizations,
       _onDelivered = onDelivered,
       _isEnabled = isEnabled ?? (() => true),
       _clock = clock ?? DateTime.now;

  final NotificationService _service;
  final Future<AppLocalizations> Function() _localizations;
  final void Function(TondeNotification notification) _onDelivered;
  final bool Function() _isEnabled;
  final DateTime Function() _clock;

  /// Délai après l'appel avant de relancer l'usager qui ne s'est pas présenté.
  final Duration reminderDelay;

  /// Paliers « encore N personnes », du plus grand au plus petit.
  final List<int> progressMilestones;

  /// Seuil « votre tour approche ».
  final int approachingThreshold;

  /// Âge maximal d'un ticket pour annoncer sa confirmation.
  ///
  /// Au redémarrage de l'application, le veilleur repart d'une mémoire vide :
  /// sans ce garde-fou, un ticket pris le matin serait « confirmé » de nouveau
  /// à chaque ouverture.
  final Duration confirmationWindow;

  String? _ticketNumber;
  String? _ticketId;
  bool _closed = false;
  final Set<String> _sent = <String>{};
  QueueStatus? _lastStatus;
  String? _lastCounter;
  int _cycle = 0;

  /// Plus grand nombre de personnes vu devant le client : base de la barre
  /// d'avancement du suivi en direct.
  int _maxAhead = 0;

  /// Dernier état publié dans le tiroir, pour ne republier qu'un changement.
  String? _lastLiveSignature;
  Timer? _reminder;

  /// Envois en série : une étape et le suivi qui la suit ne doivent jamais
  /// s'afficher dans le désordre (le suivi écraserait l'alerte).
  Future<void> _queue = Future<void>.value();

  /// Nouveau ticket courant (ou `null` quand il n'y en a plus).
  void onTicket(Ticket? ticket) {
    if (ticket == null) {
      final number = _ticketNumber;
      final id = _ticketId;
      final closed = _closed;
      _reset();
      // Ticket retiré par l'usager (annulation, déconnexion) : sa notification
      // de suivi n'a plus rien à dire. Un ticket clos, lui, garde son dernier
      // message (« passage terminé », « annulé ») jusqu'à ce qu'on l'écarte.
      if (number != null && !closed) {
        _enqueue(
          () => _service.clearTicket(ticketNumber: number, ticketId: id),
        );
      }
      return;
    }

    if (ticket.number != _ticketNumber) {
      _reset();
      _ticketNumber = ticket.number;
      _ticketId = ticket.id;
      if (!ticket.pendingSync && !ticket.isClosed && _isFresh(ticket)) {
        _emit(
          TondeNotificationKind.ticketConfirmed,
          compose: (l10n) => (
            title: l10n.notifTicketConfirmedTitle(ticket.number),
            body: l10n.notifTicketConfirmedBody(
              ticket.serviceName ?? '',
              ticket.agencyName,
            ),
          ),
        );
      }
    }
    // L'identifiant serveur arrive avec la synchronisation d'un ticket pris
    // hors ligne : à partir de là, la notification porte l'étiquette des push.
    _ticketId = ticket.id ?? _ticketId;

    // La fin de prise en charge ne vient pas du flux : elle est décidée par le
    // contrôleur de ticket, qui enregistre le statut reçu du serveur.
    if (ticket.isClosed && !_closed) {
      _closed = true;
      _reminder?.cancel();
      if (ticket.status == TicketStatus.cancelled) {
        _emit(
          TondeNotificationKind.cancelled,
          important: true,
          compose: (l10n) => (
            title: l10n.notifCancelledTitle,
            body: l10n.notifCancelledBody(ticket.number),
          ),
        );
      } else {
        _emit(
          TondeNotificationKind.served,
          compose: (l10n) => (
            title: l10n.notifServedTitle,
            body: l10n.notifServedBody,
          ),
        );
      }
    }
  }

  /// Nouvelle photo de la file.
  void onSnapshot(QueueSnapshot snapshot) {
    if (_ticketNumber == null ||
        snapshot.ticketNumber != _ticketNumber ||
        _closed) {
      // Un flux d'un ancien ticket peut survivre quelques instants : on
      // l'ignore plutôt que de notifier sur une file qui n'est plus la sienne.
      // Un ticket clos a dit son dernier mot.
      return;
    }

    final previous = _lastStatus;
    final previousCounter = _lastCounter;
    _lastStatus = snapshot.status;
    _lastCounter = snapshot.counterLabel ?? previousCounter;
    final counter = snapshot.counterLabel;
    var emitted = false;

    // Sortie de l'absence : le ticket est revenu en file, que ce soit depuis
    // le téléphone ou depuis le guichet. C'est un nouveau passage — l'appel
    // qui suit doit sonner comme le premier. Le retour en file n'est pas
    // toujours vu (application en arrière-plan, appel immédiat au guichet) :
    // on ne peut donc pas compter sur l'état « en attente » pour l'annoncer.
    final leftAbsence =
        previous == QueueStatus.absent && snapshot.status != QueueStatus.absent;
    if (leftAbsence) {
      _startCycle();
    }

    switch (snapshot.status) {
      case QueueStatus.absent:
        _reminder?.cancel();
        emitted |= _emit(
          TondeNotificationKind.absent,
          important: true,
          // Chaque absence compte : la deuxième n'est pas un doublon de la
          // première, elle rapproche du plafond.
          step: snapshot.missedCount == null
              ? null
              : 'm${snapshot.missedCount}',
          compose: (l10n) => (
            title: l10n.notifAbsentTitle,
            body: l10n.notifAbsentBody(snapshot.ticketNumber),
          ),
        );

      case QueueStatus.called:
        final counterMoved =
            previous == QueueStatus.called &&
            _counterChanged(previousCounter, counter);
        if (counterMoved) {
          // Même appel, autre guichet : c'est la porte qui change, le client
          // doit le savoir aussi fort que l'appel lui-même.
          emitted |= _emit(
            TondeNotificationKind.counterChanged,
            urgent: true,
            step: counter,
            compose: (l10n) => (
              title: l10n.notifCounterChangedTitle,
              body: l10n.notifCounterChangedBody(snapshot.ticketNumber, counter!),
            ),
          );
          _scheduleReminder(counter);
        } else if (_emit(
          TondeNotificationKind.called,
          urgent: true,
          compose: (l10n) => (
            title: l10n.notifCalledTitle,
            body: l10n.notifCalledBody(
              snapshot.ticketNumber,
              counter ?? l10n.notifCounterFallback,
            ),
          ),
        )) {
          emitted = true;
          _scheduleReminder(counter);
        }

      case QueueStatus.inService:
        // Le client est au guichet : plus rien à relancer.
        _reminder?.cancel();
        if (previous == QueueStatus.inService &&
            _counterChanged(previousCounter, counter)) {
          emitted |= _emit(
            TondeNotificationKind.counterChanged,
            important: true,
            step: counter,
            compose: (l10n) => (
              title: l10n.notifCounterChangedTitle,
              body: l10n.notifCounterChangedBody(snapshot.ticketNumber, counter!),
            ),
          );
        } else {
          emitted |= _emit(
            TondeNotificationKind.inService,
            compose: (l10n) => (
              title: l10n.stateAtCounterTitle,
              body: counter == null
                  ? l10n.stateAtCounterBodyNoCounter
                  : l10n.stateAtCounterBody(counter),
            ),
          );
        }

      case QueueStatus.done:
        // Service rendu (ou ticket annulé) : la file ne l'attend plus. Laisser
        // tourner un rappel « présentez-vous » harcèlerait un client déjà parti.
        // Le message de fin vient du ticket (voir [onTicket]).
        _reminder?.cancel();
        return;

      case QueueStatus.waiting:
        if (previous != null && previous != QueueStatus.waiting) {
          // Retour en file : nouveau cycle, les étapes peuvent se rejouer.
          if (!leftAbsence) {
            _startCycle();
          }
          emitted |= _emit(
            TondeNotificationKind.resumed,
            compose: (l10n) => (
              title: l10n.notifResumedTitle,
              body: l10n.notifResumedBody(snapshot.ticketNumber),
            ),
          );
        }
        emitted |= _emitProgress(snapshot);
    }

    _publishLive(snapshot, alreadyShown: emitted);
  }

  /// Nouveau passage dans la file : appel, tour proche… peuvent se rejouer.
  void _startCycle() {
    _reminder?.cancel();
    _cycle++;
    _maxAhead = 0;
  }

  bool _emitProgress(QueueSnapshot snapshot) {
    final ahead = snapshot.peopleAhead;
    if (ahead > _maxAhead) {
      _maxAhead = ahead;
    }
    // Position 0 : file dégradée, rang inconnu. Ne rien annoncer plutôt que
    // de dire « vous êtes le prochain » à quelqu'un qui ne l'est pas.
    if (snapshot.position <= 0) {
      return false;
    }
    if (snapshot.position == 1) {
      return _emit(
        TondeNotificationKind.nextInLine,
        important: true,
        compose: (l10n) => (
          title: l10n.notifNextTitle,
          body: l10n.notifNextBody(snapshot.ticketNumber),
        ),
      );
    }
    if (ahead <= approachingThreshold) {
      return _emit(
        TondeNotificationKind.turnApproaching,
        important: true,
        compose: (l10n) => (
          title: l10n.notifApproachingTitle,
          body: l10n.notifApproachingBody(ahead),
        ),
      );
    }
    // Le plus petit palier franchi : passer de 12 à 4 personnes d'un coup
    // n'annonce pas « encore 10 » après coup.
    int? milestone;
    for (final value in progressMilestones) {
      if (ahead <= value) {
        milestone = milestone == null || value < milestone ? value : milestone;
      }
    }
    if (milestone == null) {
      return false;
    }
    final minutes = snapshot.estimatedMinutes;
    return _emit(
      TondeNotificationKind.queueProgress,
      step: '$milestone',
      compose: (l10n) => (
        title: l10n.notifProgressTitle(ahead),
        body: minutes == null
            ? l10n.notifProgressBodyNoEta(ahead)
            : l10n.notifProgressBody(minutes),
      ),
    );
  }

  /// Suivi en direct : la même notification, mise à jour sans bruit.
  ///
  /// [alreadyShown] : une étape vient d'être affichée pour cet instantané.
  /// Son texte reste à l'écran ; on mémorise seulement l'état pour ne pas
  /// l'écraser à l'instantané suivant s'il est identique.
  void _publishLive(QueueSnapshot snapshot, {required bool alreadyShown}) {
    final signature = [
      snapshot.status.name,
      snapshot.position,
      snapshot.estimatedMinutes,
      snapshot.counterLabel,
    ].join('|');
    if (signature == _lastLiveSignature) {
      return;
    }
    _lastLiveSignature = signature;
    if (alreadyShown || !_isEnabled()) {
      return;
    }
    final number = _ticketNumber ?? '';
    final id = _ticketId;
    final ahead = snapshot.peopleAhead;
    final status = snapshot.status;
    final position = snapshot.position;
    final counter = snapshot.counterLabel;
    final minutes = snapshot.estimatedMinutes;
    final maxAhead = _maxAhead;
    _enqueue(() async {
      final l10n = await _localizations();
      final _Message message = switch (status) {
        QueueStatus.waiting when position == 1 => (
          title: l10n.stateNext,
          body: l10n.notifNextBody(number),
        ),
        QueueStatus.waiting when position <= 0 => (
          title: l10n.trackingStatusWaiting,
          body: l10n.liveTicketLine(number, l10n.trackingEtaUnavailable),
        ),
        QueueStatus.waiting => (
          title: l10n.liveAheadTitle(ahead),
          body: l10n.liveTicketLine(
            number,
            minutes == null ? l10n.trackingEtaUnavailable : l10n.liveEta(minutes),
          ),
        ),
        QueueStatus.called => (
          title: l10n.trackingCalledBanner,
          body: l10n.liveTicketLine(
            number,
            counter ?? l10n.trackingCalledBannerBody,
          ),
        ),
        QueueStatus.inService => (
          title: l10n.stateAtCounterTitle,
          body: l10n.liveTicketLine(
            number,
            counter ?? l10n.stateAtCounterBodyNoCounter,
          ),
        ),
        QueueStatus.absent => (
          title: l10n.notifAbsentTitle,
          body: l10n.liveTicketLine(number, l10n.stateAbsentBody),
        ),
        QueueStatus.done => (
          title: l10n.notifServedTitle,
          body: l10n.liveTicketLine(number, l10n.stateDoneBody),
        ),
      };
      await _service.showLive(
        LiveTicketNotification(
          ticketNumber: number,
          ticketId: id,
          title: message.title,
          body: message.body,
          progress: _progress(status, ahead, maxAhead, position),
        ),
      );
    });
  }

  /// Avancement de 0 à 100, ou `null` quand il n'a pas de sens.
  static int? _progress(
    QueueStatus status,
    int ahead,
    int maxAhead,
    int position,
  ) {
    if (status == QueueStatus.called || status == QueueStatus.inService) {
      return 100;
    }
    if (status != QueueStatus.waiting || position <= 0 || maxAhead <= 0) {
      return null;
    }
    // Calculé sur le chemin parcouru depuis la plus longue file vue : la
    // barre avance avec le client, sans prétendre connaître la file entière.
    return (((maxAhead - ahead) / (maxAhead + 1)) * 100).round().clamp(0, 100);
  }

  static bool _counterChanged(String? before, String? after) =>
      before != null &&
      before.isNotEmpty &&
      after != null &&
      after.isNotEmpty &&
      before != after;

  bool _isFresh(Ticket ticket) {
    final issuedAt = ticket.issuedAt;
    if (issuedAt == null) {
      return true;
    }
    return _clock().difference(issuedAt).abs() <= confirmationWindow;
  }

  void _scheduleReminder(String? counterLabel) {
    _reminder?.cancel();
    final cycle = _cycle;
    _reminder = Timer(reminderDelay, () {
      if (_lastStatus != QueueStatus.called || _cycle != cycle) {
        return;
      }
      _emit(
        TondeNotificationKind.presentationReminder,
        urgent: true,
        compose: (l10n) => (
          title: l10n.notifReminderTitle,
          body: l10n.notifReminderBody(
            counterLabel ?? l10n.notifCounterFallback,
          ),
        ),
      );
    });
  }

  /// Émet une étape si elle ne l'a pas déjà été. Retourne `true` si elle part.
  bool _emit(
    TondeNotificationKind kind, {
    bool urgent = false,
    bool important = false,
    String? step,
    required _Message Function(AppLocalizations l10n) compose,
  }) {
    // Les étapes d'un cycle (appel, tour proche…) se rejouent après un retour
    // en file ; la confirmation et la fin de passage, jamais.
    final scoped = switch (kind) {
      TondeNotificationKind.ticketConfirmed ||
      TondeNotificationKind.served ||
      TondeNotificationKind.cancelled => null,
      _ =>
        _cycle == 0
            ? step
            : step == null
            ? '$_cycle'
            : '$_cycle:$step',
    };
    final key = scoped == null ? kind.name : '${kind.name}:$scoped';
    if (_sent.contains(key) || !_isEnabled()) {
      return false;
    }
    // Marquée tout de suite : la composition du message est asynchrone, et
    // deux instantanés rapprochés ne doivent pas produire deux envois.
    _sent.add(key);
    // Le ticket est figé ici : si un autre ticket arrive avant l'envoi, la
    // notification doit rester celle de la file qu'elle décrit.
    final number = _ticketNumber ?? '';
    final id = _ticketId;
    // Différé : le veilleur est appelé depuis le build du pilote, et Riverpod
    // interdit de modifier un provider pendant qu'un autre se construit
    // (l'historique est mis à jour à l'envoi).
    _enqueue(() async {
      final l10n = await _localizations();
      final message = compose(l10n);
      final notification = TondeNotification(
        kind: kind,
        title: message.title,
        body: message.body,
        ticketNumber: number,
        ticketId: id,
        sentAt: _clock(),
        urgent: urgent,
        important: important,
        step: scoped,
      );
      _onDelivered(notification);
      await _service.show(notification);
    });
    return true;
  }

  void _enqueue(Future<void> Function() task) {
    _queue = _queue.then((_) => task()).catchError((Object _) {
      // Une notification manquée ne doit jamais bloquer les suivantes : le
      // suivi à l'écran reste la source de vérité.
    });
  }

  void _reset() {
    _reminder?.cancel();
    _reminder = null;
    _sent.clear();
    _ticketNumber = null;
    _ticketId = null;
    _closed = false;
    _lastStatus = null;
    _lastCounter = null;
    _cycle = 0;
    _maxAhead = 0;
    _lastLiveSignature = null;
  }

  void dispose() {
    _reminder?.cancel();
    _reminder = null;
  }
}
