import 'package:tonde/core/errors/app_exception.dart';
import 'package:tonde/core/logging/app_logger.dart';
import 'package:tonde/core/offline/local_cache.dart';
import 'package:tonde/features/organizations/data/repositories/organization_codec.dart';
import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/organizations/domain/entities/organization.dart';
import 'package:tonde/features/tickets/data/ticket_codec.dart';
import 'package:tonde/features/tickets/data/visit_history_repository.dart';
import 'package:tonde/features/tickets/domain/entities/last_visit.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';
import 'package:tonde/features/tickets/domain/ticket_service.dart';

/// Vrai quand l'échec vient du transport : le serveur n'a pas répondu.
///
/// C'est la **seule** situation où une prise de ticket peut être mise en
/// attente. Un refus métier (agence fermée, service désactivé, quota atteint)
/// est une réponse du serveur : la rejouer plus tard donnerait exactement le
/// même refus, et la transformer en « ticket hors ligne » fabriquait un ticket
/// fantôme qui ne se synchronisait jamais. L'écran doit dire « agence fermée »,
/// pas « enregistré hors ligne ».
bool _isTransportFailure(Object error) =>
    error is NetworkException ||
    error is RequestTimeoutException ||
    error is SecureConnectionException;

/// Service de tickets qui survit à la perte du réseau.
///
/// Principe : le téléphone garde en permanence une copie complète du ticket
/// actif — établissement, service, numéro, QR, dernière position connue — et
/// l'écran s'affiche **depuis cette copie**, sans attendre le réseau
/// ([cachedActiveTicket]). Le serveur reste l'arbitre des transitions (appel,
/// absence, clôture) : sa réponse remplace la copie dès qu'elle arrive
/// ([activeTicket]), mais un champ qu'il omet ne vient jamais effacer une
/// valeur locale connue. Une prise de ticket hors ligne est mise en attente
/// puis rejouée au retour de la connexion. Aucun de ces chemins ne produit
/// d'écran d'erreur réseau pour une action critique.
final class CachedTicketService implements TicketService {
  CachedTicketService({
    required TicketService remote,
    required LocalCache cache,
    required bool Function() isOnline,
  }) : _remote = remote,
       _cache = cache,
       _isOnline = isOnline;

  static const String activeKey = 'ticket.active';

  /// Dernier établissement / agence / service utilisé — voir [LastVisit].
  ///
  /// Contrairement à l'avis de clôture, il n'expire pas et survit à la
  /// clôture du ticket : c'est justement après qu'il sert.
  static const String lastVisitKey = 'ticket.last_visit';

  /// Lit le dernier passage enregistré, sans réseau.
  static Future<LastVisit?> readLastVisit(LocalCache cache) async =>
      LastVisit.fromJson(await cache.read(lastVisitKey));
  static const String pendingKey = 'ticket.pending';

  /// Ticket dont l'activité vient de se terminer côté serveur.
  ///
  /// Écrit au moment précis où `GET /tickets/active` passe de « un ticket » à
  /// « aucun ticket » : c'est le seul instant où l'application sait encore
  /// quel ticket a disparu, et donc le seul où elle peut l'expliquer au client.
  static const String lastClosedKey = 'ticket.last_closed';

  final TicketService _remote;
  final LocalCache _cache;
  final bool Function() _isOnline;

  /// Ticket actif tel qu'enregistré sur le téléphone, sans réseau.
  ///
  /// C'est la lecture du premier affichage : quelques millisecondes de disque,
  /// jamais d'attente réseau. [activeTicket] se charge ensuite de confirmer.
  Future<Ticket?> cachedActiveTicket() => _readActive();

  /// Enregistre localement l'état reçu en direct (position, ETA, guichet…).
  ///
  /// Sans appel réseau : le flux temps réel vient déjà du serveur. Le but est
  /// que la réouverture de l'application, même hors ligne, montre la dernière
  /// position connue et non celle du moment de la prise de ticket.
  Future<void> rememberLocally(Ticket ticket) => _writeActive(ticket);

  @override
  Future<Ticket?> activeTicket() async {
    if (_isOnline()) {
      try {
        final remote = await _remote.activeTicket();
        if (remote != null) {
          final ticket = _withLocalDetails(remote, await _readActive());
          await _writeActive(ticket);
          return ticket;
        }
        // Le serveur dit « aucun ticket » : seul un ticket encore en attente
        // de synchronisation garde sa valeur locale, tout autre ticket
        // confirmé est périmé (servi, annulé ou expiré).
        final cached = await _readActive();
        if (cached != null && cached.pendingSync) {
          return cached;
        }
        if (cached != null) {
          // On le garde de côté avant de l'effacer : l'accueil doit pouvoir
          // dire au client ce qui est arrivé à son ticket au lieu de lui
          // présenter la carte « aucun ticket actif » comme à un nouveau
          // venu. Le statut mémorisé permet de choisir les mots justes
          // (passage terminé / ticket expiré).
          await _cache.write(lastClosedKey, <String, Object?>{
            'ticket': ticketToJson(cached),
            'closed_at': DateTime.now().toUtc().toIso8601String(),
          });
          // Et il entre dans « Mes passages », sur le téléphone, tout de
          // suite : le journal ne dépend pas d'un aller-retour serveur.
          await VisitHistoryRepository.record(_cache, cached);
        }
        await _cache.write(activeKey, null);
        return null;
      } on Object {
        // Réseau tombé pendant l'appel : on retombe sur le cache.
      }
    }
    return _readActive();
  }

  @override
  Future<Ticket> createTicket({
    required Organization organization,
    required Agency agency,
    required AgencyService service,
  }) async {
    if (_isOnline()) {
      try {
        final created = await _remote.createTicket(
          organization: organization,
          agency: agency,
          service: service,
        );
        // Le client vient de choisir l'établissement, l'agence et le service :
        // ces noms sont déjà sur le téléphone. Ils comblent tout champ que la
        // réponse du serveur n'aurait pas renseigné.
        final ticket = _withChoice(created, organization, agency, service);
        await _writeActive(ticket);
        return ticket;
      } on TicketAlreadyActiveException {
        // Invariant métier, pas une panne réseau : il doit remonter tel quel.
        rethrow;
      } on Object catch (error) {
        // Seul un échec de transport justifie le mode hors ligne. Tout le reste
        // est une réponse du serveur : elle doit atteindre l'écran.
        if (!_isTransportFailure(error)) {
          rethrow;
        }
      }
    }

    final existing = await _readActive();
    if (existing != null && !existing.isClosed) {
      throw TicketAlreadyActiveException(existing);
    }
    final pending = Ticket(
      number: 'L-${DateTime.now().millisecondsSinceEpoch % 100000}',
      position: service.waitingCount + 1,
      // Estimation locale, identique à celle du mock (une minute par
      // personne devant) : elle sera remplacée par la valeur du serveur.
      estimatedMinutes: service.waitingCount,
      organizationId: organization.id,
      organizationName: organization.name,
      agencyId: agency.id,
      agencyName: agency.name,
      serviceId: service.id,
      serviceName: service.name,
      pendingSync: true,
      issuedAt: DateTime.now(),
    );
    await _writeActive(pending);
    await _cache.write(pendingKey, <String, Object?>{
      'ticket': ticketToJson(pending),
      'organization': organizationToJson(organization),
      'agency': agencyToJson(agency),
      'service': agencyServiceToJson(service),
    });
    return pending;
  }

  @override
  Future<Ticket> claimPaperTicket(String qrToken) async {
    if (!_isOnline()) {
      // Le serveur seul décide qu'un papier change de main : pas de
      // rattachement « en attente », qui pourrait être refusé plus tard.
      throw const NetworkException();
    }
    final existing = await _readActive();
    if (existing != null && existing.pendingSync) {
      // Un ticket pris hors ligne attend sa synchronisation : le serveur ne
      // le connaît pas encore, il accepterait le papier et laisserait deux
      // tickets au client.
      throw TicketAlreadyActiveException(existing);
    }
    final claimed = await _remote.claimPaperTicket(qrToken);
    final ticket = claimed.copyWith(issuedOnPaper: true);
    await _writeActive(ticket);
    return ticket;
  }

  /// Rejoue la prise de ticket mise en attente.
  ///
  /// Retourne le ticket confirmé par le serveur, ou null s'il n'y avait rien
  /// à synchroniser ou si le réseau est toujours absent. Ne lève jamais :
  /// un échec doit laisser l'action en attente, pas casser l'écran.
  Future<Ticket?> syncPending() async {
    if (!_isOnline()) {
      return null;
    }
    final document = await _cache.read(pendingKey);
    if (document is! Map) {
      return null;
    }
    final organization = organizationFromJson(document['organization']);
    final agency = agencyFromJson(document['agency']);
    if (organization == null || agency == null) {
      // Charge utile inexploitable : on la retire pour ne pas boucler.
      await _cache.write(pendingKey, null);
      return null;
    }
    // Une action mise en attente par une version antérieure ne porte pas de
    // service : on rejoue alors sur la file globale de l'agence plutôt que de
    // laisser le client bloqué sur un ticket jamais confirmé.
    final service =
        agencyServiceFromJson(document['service']) ??
        AgencyService(
          id: '${agency.id}-default',
          name: '',
          waitingCount: agency.waitingCount,
        );
    try {
      final ticket = await _remote.createTicket(
        organization: organization,
        agency: agency,
        service: service,
      );
      await _writeActive(ticket);
      await _cache.write(pendingKey, null);
      return ticket;
    } on TicketAlreadyActiveException catch (error) {
      // Un ticket existe déjà côté serveur : c'est lui qui fait foi.
      await _writeActive(error.existingTicket);
      await _cache.write(pendingKey, null);
      return error.existingTicket;
    } on Object catch (error) {
      if (_isTransportFailure(error)) {
        // Toujours hors ligne en pratique : on garde l'action pour la suite.
        return null;
      }
      // Le serveur a refusé pour de bon — agence fermée entre-temps, service
      // désactivé, quota atteint. Rejouer donnerait le même refus : on
      // abandonne l'action et on retire le ticket local, sinon le client
      // garde indéfiniment un ticket « non synchronisé » qui n'existe pas.
      AppLogger.debug(
        'syncPending abandonnée : ${error.runtimeType}'
        '${error is ApiException ? ' code=${error.code} status=${error.statusCode}' : ''}',
      );
      await _cache.write(pendingKey, null);
      final cached = await _readActive();
      if (cached != null && cached.pendingSync) {
        await _writeActive(null);
      }
      return null;
    }
  }

  /// Nombre d'actions en attente de synchronisation (0 ou 1 : l'invariant
  /// produit n'autorise qu'un seul ticket actif).
  Future<int> pendingCount() async {
    final document = await _cache.read(pendingKey);
    return document == null ? 0 : 1;
  }

  /// Enregistre l'état courant du ticket dans le cache.
  ///
  /// Le serveur fait foi, mais le cache doit s'accorder avec lui : si le
  /// serveur croit encore que le client attend alors que l'écran affiche déjà
  /// « Terminé », il refusera le ticket suivant. Inversement, un client absent
  /// dont le cache dirait « en attente » ne verrait jamais son bouton de
  /// reprise au redémarrage.
  ///
  /// L'écriture distante reste facultative : elle est un no-op sur le client
  /// HTTP — le mobile ne fait pas avancer la machine à états — mais elle
  /// permet à un service de démonstration de rester cohérent avec son cache.
  @override
  Future<void> saveStatus(Ticket ticket) async {
    if (_isOnline()) {
      try {
        await _remote.saveStatus(ticket);
      } on Object {
        // Le prochain rafraîchissement serveur corrigera l'écart.
      }
    }
    await _writeActive(ticket);
  }

  /// Annule le ticket actif.
  ///
  /// Le cache est vidé dans tous les cas : un ticket annulé ne doit jamais
  /// réapparaître au prochain démarrage, même si le serveur n'a pas pu être
  /// joint. L'échec réseau est donc volontairement avalé.
  ///
  /// L'avis de clôture est effacé aussi : le client a annulé lui-même, il n'a
  /// pas à lire un message lui apprenant la disparition de son ticket.
  @override
  Future<void> cancelTicket() async {
    if (_isOnline()) {
      try {
        await _remote.cancelTicket();
      } on Object {
        // Le serveur reconciliera à la prochaine ouverture de session.
      }
    }
    final cancelled = await _readActive();
    if (cancelled != null && !cancelled.pendingSync) {
      await VisitHistoryRepository.record(
        _cache,
        cancelled.copyWith(
          status: TicketStatus.cancelled,
          doneAt: DateTime.now(),
        ),
      );
    }
    await _cache.write(activeKey, null);
    await _cache.write(pendingKey, null);
    await _cache.write(lastClosedKey, null);
  }

  /// Demande le retour en file d'un ticket absent.
  ///
  /// Pas de repli hors ligne, contrairement à la prise de ticket : reprendre sa
  /// place exige que le serveur réinsère le ticket dans la file Redis. Sans
  /// réseau, il n'y a pas de place à reprendre — et prétendre le contraire
  /// laisserait le client attendre un rappel qui n'arrivera jamais.
  @override
  Future<Ticket> resumeTicket(Ticket ticket) async {
    final resumed = await _remote.resumeTicket(ticket);
    await _writeActive(resumed);
    return resumed;
  }

  /// Durée pendant laquelle l'avis de clôture reste affichable.
  ///
  /// Passé ce délai le message n'aide plus : « reprenez un ticket » collé à un
  /// ticket de la semaine dernière se lit comme un défaut de l'application.
  static const Duration lastClosedTtl = Duration(hours: 24);

  @override
  Future<Ticket?> lastClosedTicket() async {
    final document = await _cache.read(lastClosedKey);
    if (document is! Map) {
      return null;
    }
    final ticket = ticketFromJson(document['ticket']);
    if (ticket == null) {
      return null;
    }
    final closedAt = DateTime.tryParse('${document['closed_at']}');
    if (closedAt == null || DateTime.now().toUtc().difference(closedAt) > lastClosedTtl) {
      await _cache.write(lastClosedKey, null);
      return null;
    }
    return ticket;
  }

  Future<Ticket?> _readActive() async =>
      ticketFromJson(await _cache.read(activeKey));

  /// Complète la réponse du serveur avec ce que le téléphone sait déjà.
  ///
  /// Le serveur fait foi sur ce qu'il envoie (statut, position, QR…), mais un
  /// champ vide dans sa réponse n'efface pas une valeur locale : le nom de
  /// l'établissement ou du service, l'heure de prise, le guichet connu. Seul
  /// le même ticket est fusionné — un ticket différent (pris depuis un autre
  /// appareil) remplace la copie locale tel quel.
  static Ticket _withLocalDetails(Ticket remote, Ticket? local) {
    if (local == null ||
        local.number != remote.number ||
        (local.id != null && remote.id != null && local.id != remote.id)) {
      return remote;
    }
    return remote.copyWith(
      organizationName: remote.organizationName.isEmpty
          ? local.organizationName
          : null,
      agencyName: remote.agencyName.isEmpty ? local.agencyName : null,
      serviceId: remote.serviceId ?? local.serviceId,
      serviceName: remote.serviceName ?? local.serviceName,
      issuedAt: remote.issuedAt ?? local.issuedAt,
      qrToken: remote.qrToken ?? local.qrToken,
      counterLabel: remote.counterLabel ?? local.counterLabel,
      totalInQueue: remote.totalInQueue ?? local.totalInQueue,
      calledAt: remote.calledAt ?? local.calledAt,
      servedAt: remote.servedAt ?? local.servedAt,
      doneAt: remote.doneAt ?? local.doneAt,
      // Droit de reprise reçu en direct (`ticket_absent`) : un serveur qui ne
      // le renvoie pas encore ne doit pas l'effacer tant que l'absence dure.
      recoveryAllowed:
          remote.recoveryAllowed ??
          (remote.status == local.status ? local.recoveryAllowed : null),
      missedLimit: remote.missedLimit > 0 ? null : local.missedLimit,
    );
  }

  /// Complète un ticket fraîchement créé avec le choix fait sur le téléphone.
  static Ticket _withChoice(
    Ticket created,
    Organization organization,
    Agency agency,
    AgencyService service,
  ) {
    return created.copyWith(
      organizationName: created.organizationName.isEmpty
          ? organization.name
          : null,
      agencyName: created.agencyName.isEmpty ? agency.name : null,
      serviceId: created.serviceId ?? service.id,
      serviceName:
          created.serviceName ?? (service.name.isEmpty ? null : service.name),
      issuedAt: created.issuedAt ?? DateTime.now(),
    );
  }

  /// Écrit le ticket courant, et efface l'avis de clôture.
  ///
  /// Un ticket vivant rend caduc le message « votre ticket n'est plus actif » :
  /// le client en a repris un, ou le précédent est revenu en file. La remise à
  /// zéro est donc faite ici plutôt qu'à chaque appel, pour qu'aucun chemin
  /// (création, reprise, synchronisation) ne puisse l'oublier.
  Future<void> _writeActive(Ticket? ticket) async {
    if (ticket != null) {
      await _cache.write(lastClosedKey, null);
      await _rememberVisit(ticket);
    }
    await _cache.write(activeKey, ticket == null ? null : ticketToJson(ticket));
  }

  /// Retient l'établissement, l'agence et le service du ticket.
  ///
  /// Un ticket sans identifiants (cache très ancien) ne remplace pas un
  /// passage connu.
  Future<void> _rememberVisit(Ticket ticket) async {
    if (ticket.organizationId.isEmpty ||
        ticket.agencyId.isEmpty ||
        ticket.agencyName.isEmpty) {
      return;
    }
    final visit = LastVisit(
      organizationId: ticket.organizationId,
      organizationName: ticket.organizationName,
      agencyId: ticket.agencyId,
      agencyName: ticket.agencyName,
      serviceId: ticket.serviceId,
      serviceName: ticket.serviceName,
    );
    if (await readLastVisit(_cache) == visit) {
      return;
    }
    await _cache.write(lastVisitKey, visit.toJson());
  }
}
