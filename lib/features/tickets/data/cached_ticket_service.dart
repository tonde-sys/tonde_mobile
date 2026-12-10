import 'dart:math';

import 'package:tonde/core/errors/app_exception.dart';
import 'package:tonde/core/logging/app_logger.dart';
import 'package:tonde/core/offline/local_cache.dart';
import 'package:tonde/features/organizations/data/repositories/organization_codec.dart';
import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/organizations/domain/entities/organization.dart';
import 'package:tonde/features/tickets/data/ticket_codec.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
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
/// Principe : le réseau est la source de vérité quand il répond, le cache
/// prend le relais sinon, et une prise de ticket hors ligne est mise en
/// attente puis rejouée au retour de la connexion. Aucun de ces chemins ne
/// produit d'écran d'erreur réseau pour une action critique.
final class CachedTicketService implements TicketService {
  CachedTicketService({
    required TicketService remote,
    required LocalCache cache,
    required bool Function() isOnline,
    String Function()? actionIdGenerator,
  }) : _remote = remote,
       _cache = cache,
       _isOnline = isOnline,
       _actionIdGenerator = actionIdGenerator ?? _newClientActionId;

  static const String activeKey = 'ticket.active';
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
  final String Function() _actionIdGenerator;

  static String _newClientActionId() {
    final random = Random.secure();
    final entropy = List<String>.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      growable: false,
    ).join();
    return 'mob-$entropy';
  }

  @override
  Future<Ticket?> activeTicket() async {
    if (_isOnline()) {
      try {
        final ticket = await _remote.activeTicket();
        if (ticket != null) {
          await _writeActive(ticket);
          return ticket;
        }
        // Le serveur dit « aucun ticket » : seul un ticket encore en attente
        // de synchronisation garde sa valeur locale, tout autre ticket
        // confirmé est périmé (servi, annulé ou expiré).
        final cached = await _readActive() ?? await _readPendingTicket();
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
        }
        await _cache.write(activeKey, null);
        return null;
      } on Object {
        // Réseau tombé pendant l'appel : on retombe sur le cache.
      }
    }
    return await _readActive() ?? await _readPendingTicket();
  }

  @override
  Future<Ticket> createTicket({
    required Organization organization,
    required Agency agency,
    required AgencyService service,
    String? clientActionId,
  }) async {
    final actionId = clientActionId ?? _actionIdGenerator();
    final pending = Ticket(
      number: 'L-${DateTime.now().millisecondsSinceEpoch % 100000}',
      position: service.waitingCount + 1,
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
    final previous = await _readActive();
    if (!_isOnline() && previous != null && !previous.isClosed) {
      throw TicketAlreadyActiveException(previous);
    }

    // Persist the intent before sending it: a process shutdown after the server
    // commits but before the response arrives must replay the same action ID.
    await _writePending(
      ticket: pending,
      organization: organization,
      agency: agency,
      service: service,
      clientActionId: actionId,
    );
    await _writeActive(pending);

    if (_isOnline()) {
      try {
        final ticket = await _remote.createTicket(
          organization: organization,
          agency: agency,
          service: service,
          clientActionId: actionId,
        );
        await _writeActive(ticket);
        await _cache.write(pendingKey, null);
        return ticket;
      } on TicketAlreadyActiveException catch (error) {
        // Invariant métier, pas une panne réseau : il doit remonter tel quel.
        await _writeActive(error.existingTicket);
        await _cache.write(pendingKey, null);
        rethrow;
      } on Object catch (error) {
        // Seul un échec de transport justifie le mode hors ligne. Tout le reste
        // est une réponse du serveur : elle doit atteindre l'écran.
        if (_isTransportFailure(error)) {
          return pending;
        }
        await _cache.write(pendingKey, null);
        await _writeActive(previous);
        rethrow;
      }
    }

    return pending;
  }

  Future<void> _writePending({
    required Ticket ticket,
    required Organization organization,
    required Agency agency,
    required AgencyService service,
    required String clientActionId,
  }) async {
    await _cache.write(pendingKey, <String, Object?>{
      'client_action_id': clientActionId,
      'ticket': ticketToJson(ticket),
      'organization': organizationToJson(organization),
      'agency': agencyToJson(agency),
      'service': agencyServiceToJson(service),
    });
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
      final cached = await _readActive();
      if (cached != null && cached.pendingSync) {
        await _writeActive(null);
      }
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
    final savedActionId = document['client_action_id']?.toString();
    final clientActionId =
        savedActionId != null &&
            RegExp(r'^[A-Za-z0-9_-]{8,64}$').hasMatch(savedActionId)
        ? savedActionId
        : _actionIdGenerator();
    if (clientActionId != savedActionId) {
      await _cache.write(pendingKey, <String, Object?>{
        ...Map<String, Object?>.from(document),
        'client_action_id': clientActionId,
      });
    }
    try {
      final ticket = await _remote.createTicket(
        organization: organization,
        agency: agency,
        service: service,
        clientActionId: clientActionId,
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
    if (closedAt == null ||
        DateTime.now().toUtc().difference(closedAt) > lastClosedTtl) {
      await _cache.write(lastClosedKey, null);
      return null;
    }
    return ticket;
  }

  Future<Ticket?> _readActive() async =>
      ticketFromJson(await _cache.read(activeKey));

  Future<Ticket?> _readPendingTicket() async {
    final document = await _cache.read(pendingKey);
    return document is Map ? ticketFromJson(document['ticket']) : null;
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
    }
    await _cache.write(activeKey, ticket == null ? null : ticketToJson(ticket));
  }
}
