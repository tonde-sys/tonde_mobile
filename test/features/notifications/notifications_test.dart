import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/features/notifications/presentation/controllers/notification_providers.dart';
import 'package:tonde/features/notifications/domain/entities/tonde_notification.dart';
import 'package:tonde/features/notifications/domain/notification_service.dart';
import 'package:tonde/features/notifications/presentation/controllers/ticket_notification_watcher.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Service d'envoi factice : enregistre au lieu d'afficher.
class _RecordingService implements NotificationService {
  final List<TondeNotification> sent = <TondeNotification>[];
  int permissionRequests = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> show(TondeNotification notification) async {
    sent.add(notification);
  }

  final List<LiveTicketNotification> live = <LiveTicketNotification>[];
  final List<String> cleared = <String>[];

  @override
  Future<void> showLive(LiveTicketNotification notification) async {
    live.add(notification);
  }

  @override
  Future<void> clearTicket({
    required String ticketNumber,
    String? ticketId,
  }) async {
    cleared.add(ticketNumber);
  }
}

const _ticket = Ticket(
  number: 'B-145',
  position: 12,
  estimatedMinutes: 24,
  organizationId: 'org-1',
  organizationName: 'Banque Horizon',
  agencyId: 'ag-1',
  agencyName: 'Agence Centre',
  serviceId: 'svc-1',
  serviceName: 'Consultation',
);

QueueSnapshot _snapshot({
  int position = 12,
  QueueStatus status = QueueStatus.waiting,
  String? counter,
  int? missedCount,
}) {
  return QueueSnapshot(
    ticketNumber: _ticket.number,
    position: position,
    estimatedMinutes: position * 2,
    status: status,
    updatedAt: DateTime(2026, 11, 15, 10),
    counterLabel: counter,
    missedCount: missedCount,
  );
}

void main() {
  late _RecordingService service;
  late AppLocalizations l10n;
  late TicketNotificationWatcher watcher;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('fr'));
  });

  setUp(() {
    service = _RecordingService();
    watcher = TicketNotificationWatcher(
      service: service,
      localizations: () async => l10n,
      onDelivered: (_) {},
      // Rappel très court : le test n'attend pas 90 secondes réelles.
      reminderDelay: const Duration(milliseconds: 40),
    );
  });

  tearDown(() => watcher.dispose());

  List<TondeNotificationKind> kinds() =>
      service.sent.map((n) => n.kind).toList();

  test('la prise de ticket envoie une confirmation nominative', () async {
    watcher.onTicket(_ticket);
    await pumpEventQueue();

    expect(kinds(), [TondeNotificationKind.ticketConfirmed]);
    final message = service.sent.single;
    expect(message.title, contains('B-145'));
    expect(message.body, contains('Consultation'));
    expect(message.body, contains('Agence Centre'));
    expect(message.urgent, isFalse);
  });

  test('un ticket en attente de synchronisation ne confirme rien', () async {
    watcher.onTicket(
      Ticket(
        number: _ticket.number,
        position: _ticket.position,
        estimatedMinutes: _ticket.estimatedMinutes,
        organizationId: _ticket.organizationId,
        organizationName: _ticket.organizationName,
        agencyId: _ticket.agencyId,
        agencyName: _ticket.agencyName,
        serviceName: _ticket.serviceName,
        pendingSync: true,
      ),
    );
    await pumpEventQueue();

    expect(service.sent, isEmpty);
  });

  test('la progression puis l’approche du tour, une seule fois chacune', () async {
    watcher.onTicket(_ticket);

    // Encore 10 personnes : message de progression.
    watcher.onSnapshot(_snapshot(position: 11));
    await pumpEventQueue();
    expect(kinds(), contains(TondeNotificationKind.queueProgress));

    // La même position répétée par le flux ne redouble pas le message.
    watcher.onSnapshot(_snapshot(position: 11));
    watcher.onSnapshot(_snapshot(position: 10));
    await pumpEventQueue();
    expect(
      kinds().where((k) => k == TondeNotificationKind.queueProgress).length,
      1,
    );

    // Trois personnes : le tour approche. Bannière et son court, mais pas la
    // sonnerie d'appel : le client ne doit pas croire qu'il est appelé.
    watcher.onSnapshot(_snapshot(position: 4));
    await pumpEventQueue();
    expect(kinds(), contains(TondeNotificationKind.turnApproaching));
    final approaching = service.sent.firstWhere(
      (n) => n.kind == TondeNotificationKind.turnApproaching,
    );
    expect(approaching.urgent, isFalse);
    expect(approaching.level, TondeNotificationLevel.alert);
  });

  test('deux paliers de progression : 10 puis 5 personnes', () async {
    watcher.onTicket(_ticket);
    watcher.onSnapshot(_snapshot(position: 11));
    watcher.onSnapshot(_snapshot(position: 8));
    watcher.onSnapshot(_snapshot(position: 6));
    await pumpEventQueue();

    final steps = service.sent
        .where((n) => n.kind == TondeNotificationKind.queueProgress)
        .map((n) => n.step)
        .toList();
    expect(steps, ['10', '5']);
    // Deux étapes distinctes : l'historique garde les deux.
    expect(
      service.sent
          .where((n) => n.kind == TondeNotificationKind.queueProgress)
          .map((n) => n.dedupKey)
          .toSet()
          .length,
      2,
    );
  });

  test('plus personne devant : « vous êtes le prochain »', () async {
    watcher.onTicket(_ticket);
    watcher.onSnapshot(_snapshot(position: 1));
    await pumpEventQueue();

    final next = service.sent.firstWhere(
      (n) => n.kind == TondeNotificationKind.nextInLine,
    );
    expect(next.title, contains('prochain'));
    expect(next.body, contains('B-145'));
    expect(next.level, TondeNotificationLevel.alert);
    // Pas d'« approche » en plus : une seule alerte pour un même instant.
    expect(kinds(), isNot(contains(TondeNotificationKind.turnApproaching)));
  });

  test('rang inconnu (file dégradée) : jamais « le prochain »', () async {
    watcher.onTicket(_ticket);
    watcher.onSnapshot(_snapshot(position: 0));
    await pumpEventQueue();

    expect(kinds(), isNot(contains(TondeNotificationKind.nextInLine)));
    expect(kinds(), isNot(contains(TondeNotificationKind.turnApproaching)));
  });

  test('au guichet : le client est prévenu de la prise en charge', () async {
    watcher.onTicket(_ticket);
    watcher.onSnapshot(
      _snapshot(position: 1, status: QueueStatus.called, counter: 'Guichet 4'),
    );
    watcher.onSnapshot(
      _snapshot(
        position: 1,
        status: QueueStatus.inService,
        counter: 'Guichet 4',
      ),
    );
    await pumpEventQueue();

    final served = service.sent.firstWhere(
      (n) => n.kind == TondeNotificationKind.inService,
    );
    expect(served.title, 'Vous êtes au guichet');
    expect(served.body, contains('Guichet 4'));
    expect(served.level, TondeNotificationLevel.info);
  });

  test('changement de guichet pendant l’appel : nouvelle alerte', () async {
    watcher.onTicket(_ticket);
    watcher.onSnapshot(
      _snapshot(position: 1, status: QueueStatus.called, counter: 'Guichet 4'),
    );
    watcher.onSnapshot(
      _snapshot(position: 1, status: QueueStatus.called, counter: 'Guichet 2'),
    );
    await pumpEventQueue();

    final moved = service.sent.firstWhere(
      (n) => n.kind == TondeNotificationKind.counterChanged,
    );
    expect(moved.body, contains('Guichet 2'));
    expect(moved.urgent, isTrue);
    expect(
      kinds().where((k) => k == TondeNotificationKind.called).length,
      1,
    );
  });

  test('absent, reprise, puis nouvel appel : le client est rappelé', () async {
    watcher.onTicket(_ticket);
    watcher.onSnapshot(_snapshot(position: 1, status: QueueStatus.called));
    watcher.onSnapshot(_snapshot(position: 1, status: QueueStatus.absent));
    watcher.onSnapshot(_snapshot(position: 3));
    watcher.onSnapshot(_snapshot(position: 1, status: QueueStatus.called));
    await pumpEventQueue();

    expect(
      kinds().where((k) => k == TondeNotificationKind.called).length,
      2,
    );
    expect(kinds(), contains(TondeNotificationKind.resumed));
    // Les deux appels restent distincts dans l'historique.
    final keys = service.sent
        .where((n) => n.kind == TondeNotificationKind.called)
        .map((n) => n.dedupKey)
        .toSet();
    expect(keys.length, 2);
  });

  test(
    'remis en file au guichet puis rappelé aussitôt : l’appel sonne encore',
    () async {
      // Le téléphone ne voit pas toujours le passage « en attente » : le
      // guichet remet le ticket en file et l'appelle dans la foulée.
      watcher.onTicket(_ticket);
      watcher.onSnapshot(
        _snapshot(position: 1, status: QueueStatus.called, counter: 'G1'),
      );
      watcher.onSnapshot(
        _snapshot(position: 0, status: QueueStatus.absent, missedCount: 1),
      );
      watcher.onSnapshot(
        _snapshot(position: 0, status: QueueStatus.called, counter: 'G2'),
      );
      await pumpEventQueue();

      final called = service.sent
          .where((n) => n.kind == TondeNotificationKind.called)
          .toList();
      expect(called, hasLength(2));
      expect(called.last.urgent, isTrue);
      expect(called.last.body, contains('G2'));
    },
  );

  test('une deuxième absence est annoncée elle aussi', () async {
    watcher.onTicket(_ticket);
    watcher.onSnapshot(_snapshot(position: 1, status: QueueStatus.called));
    watcher.onSnapshot(
      _snapshot(position: 0, status: QueueStatus.absent, missedCount: 1),
    );
    watcher.onSnapshot(_snapshot(position: 1, status: QueueStatus.called));
    watcher.onSnapshot(
      _snapshot(position: 0, status: QueueStatus.absent, missedCount: 2),
    );
    await pumpEventQueue();

    expect(
      kinds().where((k) => k == TondeNotificationKind.absent).length,
      2,
    );
  });

  test('ticket annulé : alerte « annulé », pas « passage terminé »', () async {
    watcher.onTicket(_ticket);
    watcher.onTicket(_ticket.copyWith(status: TicketStatus.cancelled));
    await pumpEventQueue();

    expect(kinds(), contains(TondeNotificationKind.cancelled));
    expect(kinds(), isNot(contains(TondeNotificationKind.served)));
  });

  test('un ticket ancien n’est pas « confirmé » de nouveau', () async {
    final old = TicketNotificationWatcher(
      service: service,
      localizations: () async => l10n,
      onDelivered: (_) {},
      clock: () => DateTime(2026, 11, 15, 14),
    );
    addTearDown(old.dispose);

    old.onTicket(_ticket.copyWith(issuedAt: DateTime(2026, 11, 15, 9)));
    await pumpEventQueue();

    expect(kinds(), isNot(contains(TondeNotificationKind.ticketConfirmed)));
  });

  group('suivi en direct', () {
    test('chaque mouvement met à jour la même notification, sans doublon', () async {
      watcher.onTicket(_ticket);
      watcher.onSnapshot(_snapshot(position: 20));
      watcher.onSnapshot(_snapshot(position: 20));
      watcher.onSnapshot(_snapshot(position: 18));
      await pumpEventQueue();

      expect(service.live.map((n) => n.title), [
        '19 personnes devant vous',
        '17 personnes devant vous',
      ]);
      expect(service.live.last.body, contains('B-145'));
      expect(service.live.last.body, contains('36 min'));
      // La barre avance avec le client.
      expect(service.live.first.progress, 0);
      expect(service.live.last.progress, greaterThan(0));
    });

    test('une étape affichée n’est pas écrasée par le suivi', () async {
      watcher.onTicket(_ticket);
      watcher.onSnapshot(
        _snapshot(position: 1, status: QueueStatus.called, counter: 'G 1'),
      );
      watcher.onSnapshot(
        _snapshot(position: 1, status: QueueStatus.called, counter: 'G 1'),
      );
      await pumpEventQueue();

      expect(kinds(), contains(TondeNotificationKind.called));
      expect(service.live, isEmpty);
    });

    test('l’état exact : appelé, jamais « bientôt votre tour »', () async {
      watcher.onTicket(_ticket);
      watcher.onSnapshot(
        _snapshot(position: 1, status: QueueStatus.called, counter: 'G 1'),
      );
      // Le guichet est confirmé par le flux sans nouvelle étape.
      watcher.onSnapshot(
        _snapshot(position: 2, status: QueueStatus.called, counter: 'G 1'),
      );
      await pumpEventQueue();

      expect(service.live.single.title, 'C\'est votre tour');
      expect(service.live.single.body, contains('G 1'));
      expect(service.live.single.progress, 100);
    });

    test('ticket retiré : sa notification quitte le tiroir', () async {
      watcher.onTicket(_ticket);
      watcher.onSnapshot(_snapshot(position: 6));
      watcher.onTicket(null);
      await pumpEventQueue();

      expect(service.cleared, ['B-145']);
    });

    test('notifications coupées : aucun suivi', () async {
      final muted = TicketNotificationWatcher(
        service: service,
        localizations: () async => l10n,
        onDelivered: (_) {},
        isEnabled: () => false,
      );
      addTearDown(muted.dispose);

      muted.onTicket(_ticket);
      muted.onSnapshot(_snapshot(position: 9));
      await pumpEventQueue();

      expect(service.live, isEmpty);
    });
  });

  test('l’appel au guichet est urgent et relance après le délai', () async {
    watcher.onTicket(_ticket);
    watcher.onSnapshot(_snapshot(position: 1, status: QueueStatus.called, counter: 'Guichet 4'));
    await pumpEventQueue();

    final called = service.sent.firstWhere(
      (n) => n.kind == TondeNotificationKind.called,
    );
    expect(called.title, contains('tour'));
    expect(called.body, contains('Guichet 4'));
    expect(called.urgent, isTrue);

    // Personne ne s'est présenté : le rappel part après le délai.
    await Future<void>.delayed(const Duration(milliseconds: 90));
    expect(kinds(), contains(TondeNotificationKind.presentationReminder));
  });

  test('aucun rappel si le client est déjà au guichet', () async {
    watcher.onTicket(_ticket);
    watcher.onSnapshot(_snapshot(position: 1, status: QueueStatus.called));
    await pumpEventQueue();

    watcher.onSnapshot(_snapshot(position: 1, status: QueueStatus.inService));
    await Future<void>.delayed(const Duration(milliseconds: 90));

    expect(
      kinds(),
      isNot(contains(TondeNotificationKind.presentationReminder)),
    );
  });

  test('absence puis réactivation du ticket', () async {
    watcher.onTicket(_ticket);

    watcher.onSnapshot(_snapshot(position: 1, status: QueueStatus.absent));
    await pumpEventQueue();
    expect(kinds(), contains(TondeNotificationKind.absent));

    watcher.onSnapshot(_snapshot(position: 5));
    await pumpEventQueue();
    expect(kinds(), contains(TondeNotificationKind.resumed));
  });

  test('la fin de prise en charge clôt le parcours', () async {
    watcher.onTicket(_ticket);
    watcher.onTicket(_ticket.copyWith(status: TicketStatus.done));
    await pumpEventQueue();

    expect(kinds(), contains(TondeNotificationKind.served));
  });

  test('un nouveau ticket repart d’une ardoise vierge', () async {
    watcher.onTicket(_ticket);
    await pumpEventQueue();

    watcher.onTicket(
      Ticket(
        number: 'B-146',
        position: 4,
        estimatedMinutes: 8,
        organizationId: _ticket.organizationId,
        organizationName: _ticket.organizationName,
        agencyId: _ticket.agencyId,
        agencyName: _ticket.agencyName,
        serviceName: _ticket.serviceName,
      ),
    );
    await pumpEventQueue();

    final confirmations = service.sent
        .where((n) => n.kind == TondeNotificationKind.ticketConfirmed)
        .toList();
    expect(confirmations.length, 2);
    expect(confirmations.last.ticketNumber, 'B-146');
  });

  test('notifications coupées : rien n’est envoyé', () async {
    final muted = TicketNotificationWatcher(
      service: service,
      localizations: () async => l10n,
      onDelivered: (_) {},
      isEnabled: () => false,
    );
    addTearDown(muted.dispose);

    muted.onTicket(_ticket);
    muted.onSnapshot(_snapshot(position: 4));
    await pumpEventQueue();

    expect(service.sent, isEmpty);
  });

  test('le centre distingue les alertes lues et permet de les supprimer', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final center = container.read(notificationCenterProvider.notifier);

    final confirmation = TondeNotification(
      kind: TondeNotificationKind.ticketConfirmed,
      title: 'Ticket confirmé',
      body: 'Vous êtes inscrit dans la file.',
      ticketNumber: 'B-145',
      sentAt: DateTime(2026, 11, 15, 10),
    );
    final appel = TondeNotification(
      kind: TondeNotificationKind.called,
      title: 'C’est votre tour',
      body: 'Guichet 4.',
      ticketNumber: 'B-145',
      sentAt: DateTime(2026, 11, 15, 10, 5),
      urgent: true,
    );

    center.add(confirmation);
    center.add(appel);
    expect(container.read(notificationCenterProvider).length, 2);
    expect(container.read(unreadNotificationsProvider), 2);

    // Ouvrir une alerte la marque comme lue : elle ne compte plus.
    center.markRead(confirmation.dedupKey);
    expect(container.read(unreadNotificationsProvider), 1);
    expect(
      container
          .read(notificationCenterProvider)
          .firstWhere((n) => n.dedupKey == confirmation.dedupKey)
          .read,
      isTrue,
    );

    // Supprimer retire l'alerte de l'historique, sans toucher aux autres.
    center.remove(appel.dedupKey);
    final rest = container.read(notificationCenterProvider);
    expect(rest.length, 1);
    expect(rest.single.dedupKey, confirmation.dedupKey);
    expect(container.read(unreadNotificationsProvider), 0);
  });
}
