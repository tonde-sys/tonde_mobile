import 'dart:async';
import 'dart:convert';

import 'package:tonde/core/config/app_config.dart';
import 'package:tonde/core/network/api_client.dart';
import 'package:tonde/features/tickets/domain/entities/agency_message.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';
import 'package:tonde/features/tracking/domain/queue_tracking_service.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Connexion socket minimale.
///
/// Abstraite pour deux raisons : isoler `web_socket_channel` du reste du code
/// et permettre d'injecter une fausse connexion en test sans ouvrir de port.
abstract interface class QueueSocket {
  /// Messages entrants, déjà décodés par la couche transport.
  Stream<dynamic> get messages;

  /// Envoie un message texte. Sert au `ping` de maintien de connexion et au
  /// `sync` qui redemande un état complet sans rouvrir le socket.
  void send(String message);

  /// Ferme la connexion.
  Future<void> close();
}

class _ChannelSocket implements QueueSocket {
  _ChannelSocket(this._channel);

  final WebSocketChannel _channel;

  @override
  Stream<dynamic> get messages => _channel.stream;

  @override
  void send(String message) => _channel.sink.add(message);

  @override
  Future<void> close() async {
    await _channel.sink.close();
  }
}

/// Suivi de file par WebSocket, avec repli automatique sur du polling HTTP.
///
/// Contrat réel du backend :
///   `ws(s)://<hôte>/api/v1/tickets/ws/queue/{ticket_id}?agency_id=…&token=…`
///
/// Le jeton passe en paramètre de requête et non dans un en-tête : les
/// navigateurs — et donc la plateforme web de Flutter — n'autorisent pas
/// d'en-tête personnalisé à l'ouverture d'un WebSocket. C'est aussi la forme que
/// documente le serveur.
///
/// Le socket est fragile par nature (réseau mobile, mise en veille, redémarrage
/// d'instance). Le service bascule donc sur `GET /tickets/{id}` dès qu'il tombe,
/// et retente le socket à intervalles réguliers. La source accompagne chaque
/// mise à jour pour que l'écran puisse dire honnêtement « Direct » ou « Mode
/// secours ».
final class WebSocketQueueTrackingService implements QueueTrackingService {
  WebSocketQueueTrackingService({
    required AppConfig config,
    required ApiClient client,
    this.pollInterval = const Duration(seconds: 15),
    this.reconnectEveryPolls = 4,
    this.pingInterval = const Duration(seconds: 25),
    QueueSocket Function(Uri uri)? connect,
    Future<Map<String, dynamic>> Function(Ticket ticket)? pollOverride,
  }) : _config = config,
       _client = client,
       _connect =
           connect ?? ((uri) => _ChannelSocket(WebSocketChannel.connect(uri))),
       _pollOverride = pollOverride;

  final AppConfig _config;
  final ApiClient _client;

  /// Période du repli HTTP.
  final Duration pollInterval;

  /// Nombre de cycles de polling avant de retenter le WebSocket.
  final int reconnectEveryPolls;

  /// Période du `ping` de maintien de connexion.
  ///
  /// Les proxys et équilibreurs coupent une connexion inactive au bout de
  /// 30 à 60 s. Sans ping, un client qui attend 20 minutes verrait sa
  /// connexion tomber en boucle et basculerait définitivement en mode secours.
  final Duration pingInterval;

  final QueueSocket Function(Uri uri) _connect;

  /// Remplace l'appel HTTP du repli, pour les tests.
  ///
  /// Même raison d'être que [connect] : vérifier le comportement de secours
  /// sans monter de pile HTTP ni ouvrir de port.
  final Future<Map<String, dynamic>> Function(Ticket ticket)? _pollOverride;

  @override
  Stream<QueueUpdate> watch(Ticket ticket) {
    late final StreamController<QueueUpdate> controller;

    QueueSocket? socket;
    StreamSubscription<dynamic>? socketSubscription;
    Timer? pollTimer;
    Timer? pingTimer;

    var closed = false;
    var pollsSinceSocket = 0;
    var generation = 0;
    QueueSnapshot? last;

    // Le QR vient du ticket, jamais du flux : les événements de file ne le
    // transportent pas. Sans ce repli, l'écran de suivi perdrait le QR à la
    // première mise à jour de position.
    final qrFallback = ticket.qrToken;

    void emit(QueueSnapshot snapshot, QueueFeedSource source) {
      if (closed) {
        return;
      }
      last = snapshot;
      controller.add(QueueUpdate(snapshot: snapshot, source: source));
    }

    void emitFrom(Map<String, dynamic> json, QueueFeedSource source) {
      final snapshot = QueueSnapshot.fromJson(
        json,
        previous: last,
      ).copyWith(qrPayload: last?.qrPayload ?? qrFallback);
      emit(snapshot, source);
    }

    /// Applique un changement de statut sans toucher au reste.
    ///
    /// L'échéance de présentation et l'avertissement d'absence n'ont de sens
    /// que pendant l'appel : tout autre statut les efface.
    void emitStatus(
      QueueStatus status, {
      String? counter,
      String? called,
      DateTime? presentBefore,
      bool? absentWarning,
      DateTime? calledAt,
      DateTime? servedAt,
      DateTime? doneAt,
      DateTime? recoveryExpiresAt,
      bool? recoveryAllowed,
      int? missedCount,
      int? missedLimit,
    }) {
      final previous = last;
      final base =
          previous ??
          QueueSnapshot(
            ticketNumber: ticket.number,
            position: ticket.position,
            estimatedMinutes: ticket.estimatedMinutes,
            status: QueueStatus.waiting,
            updatedAt: DateTime.now(),
            qrPayload: qrFallback,
          );
      emit(
        base.copyWith(
          status: status,
          counterLabel: counter ?? base.counterLabel,
          calledNumber: called ?? base.calledNumber,
          updatedAt: DateTime.now(),
          presentBefore: presentBefore,
          clearPresentBefore: status != QueueStatus.called,
          absentWarning: status == QueueStatus.called
              ? (absentWarning ?? base.absentWarning)
              : false,
          // Une relance ne remplace pas l'heure du premier appel ; à la
          // clôture, l'heure transmise par le serveur fait foi.
          calledAt: status == QueueStatus.done
              ? (calledAt ?? base.calledAt)
              : (base.calledAt ?? calledAt),
          servedAt: servedAt,
          doneAt: doneAt,
          recoveryExpiresAt: recoveryExpiresAt,
          recoveryAllowed: recoveryAllowed,
          missedCount: missedCount,
          missedLimit: missedLimit,
          // Les événements en direct ne signalent jamais une annulation :
          // celle-ci n'arrive que par une relecture complète.
          cancelled: false,
        ),
        QueueFeedSource.live,
      );
    }

    Future<void> pollOnce({
      QueueFeedSource source = QueueFeedSource.polling,
    }) async {
      try {
        final json = await _poll(ticket);
        emitFrom(json, source);
      } on Object {
        // Un échec de polling ne doit pas vider l'écran : on réémet la dernière
        // position connue en signalant qu'elle vient du mode secours.
        //
        // Surtout, on ne rajeunit PAS `updatedAt` : ce serait mentir à l'écran
        // « mis à jour à HH:mm » et faire croire à une donnée fraîche alors que
        // le serveur n'a pas répondu. Le rafraîchissement au retour de connexion
        // remplacera cette valeur par un vrai snapshot.
        final previous = last;
        if (previous != null) {
          emit(previous, QueueFeedSource.polling);
        }
      }
    }

    // Déclaré avant définition : le repli et la reconnexion s'appellent
    // mutuellement.
    late final void Function() openSocket;

    void startPolling() {
      if (closed || pollTimer != null) {
        return;
      }
      pingTimer?.cancel();
      pingTimer = null;
      pollTimer = Timer.periodic(pollInterval, (_) {
        pollsSinceSocket++;
        if (pollsSinceSocket >= reconnectEveryPolls) {
          pollsSinceSocket = 0;
          openSocket();
        } else {
          unawaited(pollOnce());
        }
      });
      unawaited(pollOnce());
    }

    void handleMessage(Object? raw) {
      Object? decoded;
      try {
        decoded = jsonDecode(raw.toString());
      } on FormatException {
        // Message illisible : on ignore plutôt que de casser le flux.
        return;
      }
      if (decoded is! Map<String, dynamic>) {
        return;
      }
      switch (decoded['type']) {
        case 'queue_update':
          // Un ticket absent n'a pas de place dans la file : s'il reçoit un
          // rang, c'est qu'il y est revenu — remis en file au guichet, ou
          // repris depuis un autre appareil. Le message ne porte pas le
          // statut ; sans cette lecture, le téléphone restait « absent » et
          // l'appel suivant passait inaperçu.
          //
          // Uniquement depuis l'absence : un ticket APPELÉ peut recevoir un
          // rang périmé (snapshot calculé juste avant l'appel), et le faire
          // repasser « en attente » masquerait l'écran d'appel.
          final position = _asInt(decoded['position']);
          final returned =
              decoded['status'] == null &&
              last?.status == QueueStatus.absent &&
              position != null &&
              position > 0;
          emitFrom(
            returned
                ? <String, dynamic>{...decoded, 'status': 'waiting'}
                : decoded,
            QueueFeedSource.live,
          );
        case 'your_turn':
          // `timeout_seconds` dit combien de temps le client a pour se
          // présenter avant d'être déclaré absent. Un rappel du guichet renvoie
          // un `your_turn` complet : l'échéance repart de zéro et l'éventuel
          // avertissement précédent tombe. Un `your_turn` sans délai (ancien
          // chemin serveur) garde l'échéance déjà connue.
          final timeout = _asInt(decoded['timeout_seconds']);
          final deadline = timeout != null && timeout > 0
              ? DateTime.now().add(Duration(seconds: timeout))
              : null;
          emitStatus(
            QueueStatus.called,
            counter: decoded['counter_name']?.toString(),
            presentBefore: deadline,
            absentWarning: deadline != null ? false : null,
            // Reçu en direct : l'heure de réception EST l'heure d'appel, à
            // la latence réseau près.
            calledAt: DateTime.now(),
          );
        case 'absent_warning':
          // Envoyé seulement pendant l'appel, environ une minute avant le
          // passage automatique en « absent ». `seconds_left` recale le compte
          // à rebours sur l'horloge du serveur.
          final left = _asInt(decoded['seconds_left']);
          emitStatus(
            QueueStatus.called,
            counter: decoded['counter_name']?.toString(),
            presentBefore: left != null && left >= 0
                ? DateTime.now().add(Duration(seconds: left))
                : null,
            absentWarning: true,
          );
        case 'broadcast_message':
          // Message de l'agence à toute la salle. `message: null` = retiré
          // par l'agence avant son expiration.
          final message = AgencyMessage.fromJson(decoded);
          final base = last;
          if (base != null) {
            emit(
              message == null
                  ? base.copyWith(clearAgencyMessage: true)
                  : base.copyWith(agencyMessage: message),
              QueueFeedSource.live,
            );
          }
        case 'ticket_called':
          // Diffusion de salle : le numéro appelé n'est pas forcément le nôtre.
          // On met à jour l'affichage du guichet, jamais notre statut.
          final called = decoded['called_number']?.toString();
          if (called != null && last != null) {
            emit(
              last!.copyWith(
                calledNumber: called,
                updatedAt: DateTime.now(),
              ),
              QueueFeedSource.live,
            );
          }
        case 'ticket_absent':
          // L'événement dit tout ce que le client doit savoir pour agir :
          // jusqu'à quand revenir, et s'il en a encore le droit.
          final allowed = decoded['recovery_allowed'];
          emitStatus(
            QueueStatus.absent,
            recoveryExpiresAt: parseServerDate(decoded['recovery_expires_at']),
            recoveryAllowed: allowed is bool ? allowed : null,
            missedCount: _asInt(decoded['missed_count']),
            missedLimit: _asInt(decoded['missed_limit']),
          );
        case 'ticket_transferred':
        case 'ticket_expired':
        case 'priority_updated':
          // Le ticket a changé de file, de numéro, de priorité, ou a été
          // annulé par le système : l'événement n'en donne qu'une partie.
          // On relit l'état complet tout de suite plutôt que d'attendre le
          // prochain cycle — le client voit son nouveau numéro ou la
          // clôture dans la seconde.
          unawaited(pollOnce(source: QueueFeedSource.live));
        case 'ticket_done':
          // Le serveur joint les horodatages du passage ; à défaut, la
          // réception en direct date la fin du service.
          emitStatus(
            QueueStatus.done,
            calledAt: parseServerDate(decoded['called_at']),
            servedAt: parseServerDate(decoded['served_at']),
            doneAt: parseServerDate(decoded['done_at']) ?? DateTime.now(),
          );
        // `connected` et `pong` sont des accusés de réception : le snapshot
        // arrive juste après `connected`, il n'y a rien à afficher ici.
      }
    }

    openSocket = () {
      if (closed) {
        return;
      }
      pollTimer?.cancel();
      pollTimer = null;

      final current = ++generation;
      unawaited(socketSubscription?.cancel());
      unawaited(socket?.close());
      socketSubscription = null;
      socket = null;

      final uri = _socketUri(ticket);
      if (uri == null) {
        // Pas de jeton : inutile de tenter un socket qui sera refusé en 4001.
        // Le polling, lui, passera par le renouvellement automatique du jeton.
        startPolling();
        return;
      }

      try {
        final opened = _connect(uri);
        socket = opened;
        socketSubscription = opened.messages.listen(
          (dynamic raw) {
            if (current != generation || closed) {
              return;
            }
            handleMessage(raw);
          },
          onError: (Object _) {
            if (current == generation) {
              startPolling();
            }
          },
          onDone: () {
            if (current == generation && !closed) {
              startPolling();
            }
          },
          cancelOnError: true,
        );
        pingTimer?.cancel();
        pingTimer = Timer.periodic(pingInterval, (_) {
          if (current != generation || closed) {
            return;
          }
          try {
            opened.send('ping');
          } on Object {
            // Socket déjà fermé : `onDone` enchaînera sur le repli.
          }
        });
      } on Object {
        startPolling();
      }
    };

    controller = StreamController<QueueUpdate>(
      onListen: openSocket,
      onCancel: () {
        closed = true;
        generation++;
        pollTimer?.cancel();
        pollTimer = null;
        pingTimer?.cancel();
        pingTimer = null;
        unawaited(socketSubscription?.cancel());
        unawaited(socket?.close());
      },
    );

    return controller.stream;
  }

  /// État complet par HTTP, quand le socket n'est pas disponible.
  ///
  /// `GET /tickets/{id}` renvoie la même vérité que le snapshot de connexion :
  /// position, statut, guichet. C'est ce qui permet au repli de rester fidèle
  /// au lieu d'afficher une position figée.
  Future<Map<String, dynamic>> _poll(Ticket ticket) {
    final override = _pollOverride;
    if (override != null) {
      return override(ticket);
    }
    final id = ticket.id;
    if (id == null) {
      // Ticket local : rien à demander au serveur.
      return Future<Map<String, dynamic>>.error(
        StateError('Ticket sans identifiant serveur.'),
      );
    }
    return _client.get('/tickets/$id');
  }

  /// URL du socket, ou null si le ticket n'est pas encore confirmé.
  ///
  /// Un ticket pris hors ligne n'a pas d'identifiant serveur : il n'existe
  /// qu'en local, et le serveur n'a rien à pousser pour lui.
  Uri? _socketUri(Ticket ticket) {
    final root = _config.apiRoot;
    final id = ticket.id;
    final token = _client.accessToken;
    if (root == null || id == null || token == null) {
      return null;
    }
    final prefix = root.path.endsWith('/')
        ? root.path.substring(0, root.path.length - 1)
        : root.path;
    return root.replace(
      scheme: root.scheme == 'https' ? 'wss' : 'ws',
      path: '$prefix/tickets/ws/queue/$id',
      queryParameters: <String, String>{
        'agency_id': ticket.agencyId,
        'token': token,
      },
    );
  }

  static int? _asInt(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.round();
    }
    return int.tryParse(value?.toString() ?? '');
  }
}
