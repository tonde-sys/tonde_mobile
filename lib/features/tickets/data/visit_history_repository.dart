import 'package:tonde/core/network/api_client.dart';
import 'package:tonde/core/offline/local_cache.dart';
import 'package:tonde/features/tickets/data/api_ticket_service.dart';
import 'package:tonde/features/tickets/data/ticket_codec.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';

/// « Mes passages » : le journal des tickets terminés, local d'abord.
///
/// Même principe que le ticket actif : l'écran lit le téléphone, jamais le
/// réseau. Le journal se remplit de deux côtés :
///  * **sur le téléphone**, à l'instant où un ticket quitte l'état actif
///    (clôture constatée, annulation) — c'est le chemin qui marche sans
///    réseau et avec la démo ;
///  * **depuis le serveur** (`GET /tickets/history`), qui fait foi sur le
///    statut final et les horodatages, et apporte les tickets pris sur un
///    autre téléphone.
///
/// La fusion ne perd jamais une donnée connue : un nom d'agence que la page
/// serveur ne porte pas est repris de la copie locale.
final class VisitHistoryRepository {
  VisitHistoryRepository({required LocalCache cache, ApiClient? client})
    : _cache = cache,
      _client = client;

  static const String key = 'ticket.history';

  /// Nombre de passages gardés sur le téléphone.
  static const int capacity = 50;

  final LocalCache _cache;

  /// Client du backend ; null en démo (le journal local suffit alors).
  final ApiClient? _client;

  /// Passages enregistrés sur le téléphone, du plus récent au plus ancien.
  Future<List<Ticket>> cached() async => _decode(await _cache.read(key));

  /// Relit la première page du serveur, la fusionne au journal local et
  /// l'enregistre. Sans client ou sans réseau, rend le journal local : cette
  /// méthode ne lève jamais.
  Future<List<Ticket>> refresh() async {
    final local = await cached();
    final client = _client;
    if (client == null) {
      return local;
    }
    final List<Ticket> remote;
    try {
      final payload = await client.get(
        '/tickets/history',
        query: <String, dynamic>{'page': 1},
      );
      final items = payload['items'];
      remote = items is List
          ? items.map(ticketFromBackend).whereType<Ticket>().toList()
          : const <Ticket>[];
    } on Object {
      return local;
    }
    final merged = mergeVisits(local: local, remote: remote);
    await _write(_cache, merged);
    return merged;
  }

  /// Ajoute (ou met à jour) un passage terminé dans le journal local.
  ///
  /// Un ticket qui n'est pas encore clos côté téléphone — le serveur a dit
  /// « plus de ticket actif » avant que le flux n'annonce la fin — est classé
  /// comme le fait l'accueil : arrivé au guichet, il a été servi ; sinon il a
  /// été annulé. Le serveur corrigera à la prochaine relecture.
  static Future<void> record(LocalCache cache, Ticket ticket) async {
    if (ticket.pendingSync) {
      return;
    }
    final closed = ticket.isClosed
        ? ticket
        : ticket.copyWith(
            status:
                ticket.status == TicketStatus.serving ||
                    ticket.status == TicketStatus.done
                ? TicketStatus.done
                : TicketStatus.cancelled,
          );
    final current = _decode(await cache.read(key));
    final merged = mergeVisits(local: current, remote: <Ticket>[closed]);
    await _write(cache, merged);
  }

  static Future<void> _write(LocalCache cache, List<Ticket> visits) =>
      cache.write(key, visits.map(ticketToJson).toList(growable: false));

  static List<Ticket> _decode(Object? document) {
    if (document is! List) {
      return const <Ticket>[];
    }
    return document.map(ticketFromJson).whereType<Ticket>().toList();
  }
}

/// Fusionne le journal local et une liste venue d'ailleurs (serveur, ou un
/// passage qu'on vient d'enregistrer).
///
/// * Un ticket encore actif côté serveur n'est pas un passage : il est écarté,
///   et sa copie locale aussi (elle était provisoire).
/// * Pour un même ticket, la nouvelle valeur fait foi, mais ne vide jamais un
///   champ que la copie locale connaissait (noms, horodatages).
/// * Tri du plus récent au plus ancien, plafonné à
///   [VisitHistoryRepository.capacity].
List<Ticket> mergeVisits({
  required List<Ticket> local,
  required List<Ticket> remote,
}) {
  final byKey = <String, Ticket>{
    for (final visit in local) _identity(visit): visit,
  };
  for (final incoming in remote) {
    final identity = _identity(incoming);
    if (!incoming.isClosed) {
      byKey.remove(identity);
      continue;
    }
    final known = byKey[identity];
    byKey[identity] = known == null ? incoming : _fill(incoming, known);
  }
  final visits = byKey.values.where((visit) => visit.isClosed).toList()
    ..sort((a, b) => _when(b).compareTo(_when(a)));
  return visits.length > VisitHistoryRepository.capacity
      ? visits.sublist(0, VisitHistoryRepository.capacity)
      : visits;
}

String _identity(Ticket ticket) =>
    ticket.id ?? '${ticket.number}@${ticket.issuedAt?.toIso8601String()}';

DateTime _when(Ticket ticket) =>
    ticket.doneAt ??
    ticket.issuedAt ??
    DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

Ticket _fill(Ticket fresh, Ticket known) {
  return fresh.copyWith(
    organizationName: fresh.organizationName.isEmpty
        ? known.organizationName
        : null,
    agencyName: fresh.agencyName.isEmpty ? known.agencyName : null,
    serviceId: fresh.serviceId ?? known.serviceId,
    serviceName: fresh.serviceName ?? known.serviceName,
    issuedAt: fresh.issuedAt ?? known.issuedAt,
    counterLabel: fresh.counterLabel ?? known.counterLabel,
    calledAt: fresh.calledAt ?? known.calledAt,
    servedAt: fresh.servedAt ?? known.servedAt,
    doneAt: fresh.doneAt ?? known.doneAt,
  );
}
