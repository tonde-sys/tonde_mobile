import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/core/connectivity/connectivity_provider.dart';
import 'package:tonde/core/offline/local_cache_provider.dart';
import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/organizations/domain/entities/organization.dart';
import 'package:tonde/features/tickets/data/cached_ticket_service.dart';
import 'package:tonde/features/tickets/data/ticket_service_provider.dart';
import 'package:tonde/features/tickets/domain/entities/last_visit.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';
import 'package:tonde/features/tickets/domain/ticket_service.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';
import 'package:tonde/features/tracking/presentation/controllers/queue_tracking_controller.dart';

/// Ticket actif de l'utilisateur (null si aucun).
final activeTicketProvider = AsyncNotifierProvider<TicketNotifier, Ticket?>(
  TicketNotifier.new,
);

/// Ticket qui vient de cesser d'être actif, pour expliquer sa disparition.
///
/// `GET /tickets/active` ne distingue pas « aucun ticket » de « votre ticket
/// vient d'être clôturé » : dans les deux cas il répond `null`. Sans cette
/// relecture, un client dont le ticket expire pendant qu'il attend retombe sur
/// la carte « aucun ticket actif », comme s'il n'avait jamais rien pris — et
/// croit à une perte de son ticket.
///
/// La valeur est lue dans le cache local, donc elle survit à un redémarrage
/// de l'application. Elle est effacée dès qu'un ticket redevient actif ou que
/// le client annule lui-même le sien.
/// Dernier établissement / agence / service utilisé, lu sur le téléphone.
///
/// Relu quand le ticket actif change de numéro : un nouveau ticket met le
/// raccourci « Comme la dernière fois » à jour sans redémarrage.
final lastVisitProvider = FutureProvider<LastVisit?>((ref) async {
  ref.watch(activeTicketProvider.select((ticket) => ticket.value?.number));
  return CachedTicketService.readLastVisit(ref.watch(localCacheProvider));
});

final lastClosedTicketProvider = FutureProvider<Ticket?>((ref) async {
  final active = ref.watch(activeTicketProvider);
  // Tant qu'un ticket est actif, il n'y a rien à expliquer.
  if (active.value != null) {
    return null;
  }
  // Premier chargement : on ne sait pas encore, et afficher l'avis maintenant
  // le ferait clignoter à chaque ouverture de l'application.
  if (active.isLoading && !active.hasValue) {
    return null;
  }
  return ref.watch(ticketServiceProvider).lastClosedTicket();
});

/// Règle métier : **un seul ticket en attente à la fois**.
///
/// Un ticket clos (`done`, `cancelled`) ne compte plus : le client peut en
/// reprendre un immédiatement. Un ticket absent, lui, reste actif le temps de
/// sa fenêtre de reprise — c'est ce qui permet au client de revenir en file
/// sans perdre son rang.
///
/// **Local d'abord, comme une messagerie.** Le premier affichage sert la copie
/// enregistrée sur le téléphone, sans attendre le réseau : l'accueil, le pass
/// et le détail du ticket apparaissent en quelques millisecondes, connexion ou
/// pas. Le serveur est interrogé juste après, en arrière-plan ; sa réponse
/// remplace la copie seulement si elle diffère, et seulement si rien de plus
/// récent (action du client, statut reçu en direct) n'est arrivé entre-temps.
class TicketNotifier extends AsyncNotifier<Ticket?> {
  /// Numéro de version de l'état. Toute écriture le fait avancer : une réponse
  /// serveur partie avant une action du client ne peut plus l'écraser.
  int _generation = 0;

  /// Flux de file déjà écouté, pour ne pas s'y abonner deux fois.
  QueueTrackingKey? _watched;

  /// Dernière copie enregistrée localement, pour n'écrire que les changements.
  Ticket? _remembered;

  /// Dernier nouveau numéro annoncé par le flux (transfert), déjà relu.
  String? _renumberedTo;

  /// Reprise acceptée par le serveur, pas encore confirmée par le flux.
  ///
  /// Entre la réponse de `POST /return` et le premier message du flux qui
  /// dit « en attente », le flux répète son dernier état connu — « absent ».
  /// Sans ce garde-fou, le ticket repasserait absent sous les yeux du client
  /// qui vient de reprendre sa place.
  bool _returnPending = false;

  @override
  Future<Ticket?> build() async {
    final generation = ++_generation;
    _watched = null;
    _remembered = null;
    _renumberedTo = null;
    _returnPending = false;

    // Dès que le réseau revient, on rejoue la prise de ticket mise en attente
    // hors ligne. L'écoute vit et se coupe avec le provider.
    ref.listen(isOnlineProvider, (previous, next) {
      if (next && previous != true) {
        unawaited(syncPending());
      }
    });

    final service = ref.watch(ticketServiceProvider);
    if (service is CachedTicketService) {
      final local = await service.cachedActiveTicket();
      _watchStatus(local);
      // Confirmation serveur après le premier affichage, jamais avant.
      unawaited(_revalidate(service, generation));
      return local;
    }

    // Service sans copie locale (démo, tests) : la réponse fait foi.
    final ticket = await service.activeTicket();
    _watchStatus(ticket);
    return ticket;
  }

  /// Relit le ticket au serveur après l'affichage local.
  ///
  /// Ne lève jamais : sans réseau, la copie locale reste affichée telle quelle.
  Future<void> _revalidate(CachedTicketService service, int generation) async {
    try {
      // Laisse d'abord la valeur locale s'installer : la réponse serveur ne
      // doit pas être écrasée par la fin de `build`.
      await future;
    } on Object {
      // Lecture locale en échec : le serveur peut encore répondre.
    }
    final Ticket? fresh;
    try {
      fresh = await _loadFromServer(service);
    } on Object {
      return;
    }
    if (!ref.mounted || generation != _generation) {
      return;
    }
    _publish(fresh);
  }

  /// Ticket confirmé par le serveur, avec la reprise d'une action hors ligne.
  Future<Ticket?> _loadFromServer(CachedTicketService service) async {
    final ticket = await service.activeTicket();
    // Une action laissée en attente lors d'une session hors ligne doit aussi
    // être rejouée au démarrage si le réseau est déjà revenu : sans cela, elle
    // resterait bloquée jusqu'à la prochaine coupure.
    if (ticket != null && ticket.pendingSync && ref.read(isOnlineProvider)) {
      final synced = await service.syncPending();
      if (synced != null) {
        return synced;
      }
      // La reprise a pu abandonner une action définitivement refusée par le
      // serveur. On relit alors l'état réel : sans cela, l'écran continuerait
      // d'afficher un ticket « en attente de synchronisation » qui n'existe pas.
      if (await service.pendingCount() == 0) {
        return service.activeTicket();
      }
    }
    return ticket;
  }

  /// Publie un ticket s'il diffère de celui affiché.
  ///
  /// L'égalité par valeur de [Ticket] évite de reconstruire tout l'écran quand
  /// le serveur confirme exactement ce que le téléphone montrait déjà — le cas
  /// le plus courant.
  void _publish(Ticket? ticket) {
    if (state.hasValue && state.value == ticket) {
      return;
    }
    state = AsyncData(ticket);
    _watchStatus(ticket);
  }

  /// Relit le ticket au serveur et attend sa réponse.
  ///
  /// Pour les gestes explicites — glisser pour rafraîchir, ouverture depuis une
  /// notification — où l'appelant a besoin de l'état serveur avant de décider.
  /// L'écran garde la valeur affichée pendant l'attente. Sans réseau, retourne
  /// la copie locale.
  Future<Ticket?> refreshFromServer() async {
    final generation = ++_generation;
    final service = ref.read(ticketServiceProvider);
    final Ticket? fresh;
    try {
      fresh = service is CachedTicketService
          ? await _loadFromServer(service)
          : await service.activeTicket();
    } on Object {
      return state.value;
    }
    if (ref.mounted && generation == _generation) {
      _publish(fresh);
    }
    return fresh;
  }

  /// Suit l'état du ticket dans la file et l'enregistre.
  ///
  /// Le statut n'est pas décoratif : c'est lui qui décide du bouton de la
  /// carte d'accueil (voir sa position, reprendre, reprendre un ticket) et de
  /// ce que le client peut encore faire. Il doit donc être persisté, sinon un
  /// client absent qui ferme l'application rouvre sur un ticket « en attente »
  /// et attend un rappel qui n'arrivera plus.
  void _watchStatus(Ticket? ticket) {
    // Un ticket pris hors ligne n'a pas d'identifiant serveur : il n'existe
    // qu'en local, donc aucun flux temps réel ne peut le décrire.
    //
    // Un ticket clos ne rouvre jamais : `done` et `cancelled` sont terminaux
    // dans la machine à états du serveur. Écouter sa file n'aurait donc aucun
    // sens, et un flux résiduel pourrait le faire repasser « en attente ».
    if (ticket == null ||
        ticket.pendingSync ||
        ticket.isClosed ||
        ticket.id == null) {
      return;
    }
    final key = QueueTrackingKey(ticket);
    if (key == _watched) {
      return;
    }
    _watched = key;
    ref.listen(queueTrackingProvider(key), (previous, next) {
      final snapshot = next.value?.snapshot;
      if (snapshot == null) {
        return;
      }
      final status = _statusOf(snapshot);
      // L'écoute d'un ancien ticket peut survivre à un changement de ticket :
      // on ne met à jour que celui qui est réellement courant.
      final current = state.value;
      if (current == null ||
          current.number != ticket.number ||
          current.isClosed) {
        return;
      }
      // Le serveur annonce un autre numéro pour CE ticket : il a été
      // transféré vers un autre service. Le flux ne porte ni le nouveau
      // service ni le nouveau QR ; on relit le ticket complet, une seule fois
      // par numéro annoncé, et le pass bascule sur le nouveau numéro.
      final announced = snapshot.ticketNumber;
      if (announced.isNotEmpty && announced != current.number) {
        if (_renumberedTo != announced) {
          _renumberedTo = announced;
          unawaited(refreshFromServer());
        }
        return;
      }
      if (_returnPending) {
        if (status == TicketStatus.absent) {
          // Écho de l'absence d'avant la reprise : le serveur a déjà dit oui.
          return;
        }
        _returnPending = false;
      }
      final live = _withLive(_remembered ?? current, snapshot);
      if (current.status != status) {
        unawaited(_applyStatus(status, base: live));
      } else {
        _rememberLocally(live);
      }
    });
  }

  /// Le ticket enrichi de ce que le flux vient d'annoncer.
  ///
  /// Une valeur absente du message garde la valeur connue, sauf l'ETA : un ETA
  /// nul signifie « pas de prévision fiable », jamais « inchangé ».
  static Ticket _withLive(Ticket ticket, QueueSnapshot snapshot) {
    return ticket.copyWith(
      position: snapshot.position,
      estimatedMinutes: snapshot.estimatedMinutes,
      clearEstimatedMinutes: snapshot.estimatedMinutes == null,
      counterLabel: snapshot.counterLabel,
      totalInQueue: snapshot.totalInQueue > 0 ? snapshot.totalInQueue : null,
      qrToken: snapshot.qrPayload,
      calledAt: snapshot.calledAt,
      servedAt: snapshot.servedAt,
      doneAt: snapshot.doneAt,
      recoveryExpiresAt: snapshot.recoveryExpiresAt,
      recoveryAllowed: snapshot.recoveryAllowed,
      missedCount: snapshot.missedCount,
      missedLimit: snapshot.missedLimit,
      // Le message de l'agence suit le flux ; il n'est effacé que si le
      // serveur a dit « aucun message », pas faute d'en avoir parlé.
      agencyMessage: snapshot.agencyMessage,
      clearAgencyMessage:
          snapshot.agencyMessageKnown && snapshot.agencyMessage == null,
    );
  }

  /// Enregistre l'état reçu en direct, sur le téléphone seulement.
  ///
  /// L'état Riverpod n'est pas touché : republier le ticket à chaque mouvement
  /// de file reconstruirait toute l'application pour une position que les
  /// écrans lisent déjà dans le flux. Le but est la réouverture : même hors
  /// ligne, l'application doit montrer la dernière position connue.
  void _rememberLocally(Ticket ticket) {
    if (ticket == (_remembered ?? state.value)) {
      return;
    }
    _remembered = ticket;
    final service = ref.read(ticketServiceProvider);
    if (service is CachedTicketService) {
      unawaited(
        service.rememberLocally(ticket).catchError((Object _) {
          // Disque indisponible : la session continue sur le flux.
        }),
      );
    }
  }

  /// Traduit un statut du flux vers le statut persistant.
  ///
  /// [QueueStatus.done] couvre à la fois « service rendu » et « annulé » ;
  /// [QueueSnapshot.cancelled] les départage quand le serveur l'a dit.
  TicketStatus _statusOf(QueueSnapshot snapshot) => switch (snapshot.status) {
    QueueStatus.waiting => TicketStatus.waiting,
    QueueStatus.called => TicketStatus.called,
    QueueStatus.inService => TicketStatus.serving,
    QueueStatus.absent => TicketStatus.absent,
    // Une relecture complète distingue l'annulation du service rendu : le
    // client ne doit pas lire « Merci » pour un ticket que le système a
    // annulé.
    QueueStatus.done =>
      snapshot.cancelled ? TicketStatus.cancelled : TicketStatus.done,
  };

  Future<void> takeTicket({
    required Organization organization,
    required Agency agency,
    required AgencyService service,
  }) async {
    final current = state.value;
    // Un ticket encore actif bloque la prise ; un ticket clos non.
    if (current != null && !current.isClosed) {
      return;
    }
    _generation++;
    state = const AsyncLoading();
    try {
      final created = await ref
          .read(ticketServiceProvider)
          .createTicket(
            organization: organization,
            agency: agency,
            service: service,
          );
      state = AsyncData(created);
      _watchStatus(created);
    } on TicketAlreadyActiveException catch (error) {
      // Le serveur détient encore un ticket : ce n'est pas une panne, c'est
      // l'invariant métier. On affiche ce ticket au lieu d'un écran d'erreur
      // réseau, sinon le client croit à une coupure et ne comprend pas.
      state = AsyncData(error.existingTicket);
      _watchStatus(error.existingTicket);
    } on Object catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  /// Enregistre le nouvel état du ticket courant.
  ///
  /// L'état est publié immédiatement : l'écran ne doit pas attendre une écriture
  /// disque pour réagir à un appel. La persistance, elle, est un confort — un
  /// échec ne bloque jamais le client, et le prochain rafraîchissement serveur
  /// fera foi.
  Future<void> _applyStatus(TicketStatus status, {Ticket? base}) async {
    final current = state.value;
    if (current == null || current.status == status) {
      return;
    }
    _generation++;
    final updated = (base ?? current).copyWith(status: status);
    _remembered = updated;
    state = AsyncData(updated);
    try {
      await ref.read(ticketServiceProvider).saveStatus(updated);
    } on Object {
      // Voir plus haut : l'état en mémoire suffit pour la session en cours.
    }
  }

  /// Demande le retour en file du ticket absent courant.
  ///
  /// L'erreur éventuelle remonte volontairement : l'écran doit distinguer une
  /// fenêtre de reprise écoulée d'un plafond d'absences atteint, et un message
  /// générique priverait le client de la seule information utile — ce qu'il
  /// lui reste à faire.
  Future<void> resumeTicket() async {
    final current = state.value;
    if (current == null || !current.canResume) {
      return;
    }
    _generation++;
    final resumed = await ref.read(ticketServiceProvider).resumeTicket(current);
    if (!ref.mounted) {
      return;
    }
    _remembered = null;
    _returnPending = resumed.status != TicketStatus.absent;
    state = AsyncData(resumed);
  }

  /// Rattache au compte le ticket papier scanné, qui devient le ticket actif.
  ///
  /// L'état courant n'est pas mis en chargement : l'accueil garde son
  /// affichage pendant l'appel, et l'écran de scan montre sa propre attente.
  /// Les refus du serveur remontent tels quels — ticket déjà suivi, papier
  /// non rattachable — pour que l'écran dise quoi faire.
  Future<Ticket> claimPaperTicket(String qrToken) async {
    final claimed = await ref
        .read(ticketServiceProvider)
        .claimPaperTicket(qrToken);
    if (ref.mounted) {
      _generation++;
      _remembered = null;
      state = AsyncData(claimed);
      _watchStatus(claimed);
    }
    return claimed;
  }

  /// Annule le ticket actif : la place est rendue à la file et l'accueil
  /// repasse à l'état « aucun ticket ».
  Future<void> cancelTicket() async {
    if (state.value == null) {
      return;
    }
    _generation++;
    _remembered = null;
    state = const AsyncLoading();
    state = await AsyncValue.guard<Ticket?>(() async {
      await ref.read(ticketServiceProvider).cancelTicket();
      return null;
    });
  }

  /// Rejoue l'action mise en attente hors ligne, sans jamais lever d'erreur.
  Future<void> syncPending() async {
    final service = ref.read(ticketServiceProvider);
    if (service is! CachedTicketService) {
      return;
    }
    final synced = await service.syncPending();
    if (!ref.mounted) {
      return;
    }
    if (synced != null) {
      _generation++;
      _publish(synced);
      return;
    }
    // Action abandonnée parce que le serveur l'a refusée définitivement : le
    // ticket local n'a plus de raison d'être affiché.
    if (state.value?.pendingSync == true && await service.pendingCount() == 0) {
      final refreshed = await service.activeTicket();
      if (ref.mounted) {
        state = AsyncData(refreshed);
      }
    }
  }
}
