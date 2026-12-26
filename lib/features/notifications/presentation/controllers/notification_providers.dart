import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/core/config/app_config_provider.dart';
import 'package:tonde/core/network/dio_provider.dart';
import 'package:tonde/core/settings/settings_providers.dart';
import 'package:tonde/features/notifications/data/call_alert_controller.dart';
import 'package:tonde/features/notifications/domain/entities/tonde_notification.dart';
import 'package:tonde/features/notifications/domain/notification_service.dart';
import 'package:tonde/features/notifications/presentation/controllers/ticket_notification_watcher.dart';
import 'package:tonde/features/tickets/presentation/controllers/ticket_controller.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';
import 'package:tonde/features/tracking/presentation/controllers/queue_tracking_controller.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Canal d'envoi des notifications.
///
/// La valeur par défaut n'affiche rien : les tests et les aperçus n'ont donc
/// jamais besoin d'un appareil ni d'une autorisation. `main()` la remplace par
/// l'implémentation système.
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => const NoopNotificationService(),
);

/// Historique des notifications reçues pendant la session.
///
/// Il alimente l'onglet Notifications : ce que l'usager a raté dans le tiroir
/// du téléphone reste lisible dans l'application.
final notificationCenterProvider =
    NotifierProvider<NotificationCenter, List<TondeNotification>>(
      NotificationCenter.new,
    );

class NotificationCenter extends Notifier<List<TondeNotification>> {
  @override
  List<TondeNotification> build() => const <TondeNotification>[];

  /// Ajoute [notification] en tête, sans doublon.
  void add(TondeNotification notification) {
    if (state.any((item) => item.dedupKey == notification.dedupKey)) {
      return;
    }
    state = <TondeNotification>[notification, ...state];
  }

  /// Marque une alerte comme lue (elle quitte la pastille, reste dans la liste).
  void markRead(String dedupKey) {
    state = [
      for (final item in state)
        if (item.dedupKey == dedupKey && !item.read)
          item.copyWith(read: true)
        else
          item,
    ];
  }

  /// Marque toutes les alertes comme lues.
  ///
  /// L'historique reste complet : l'utilisateur ne perd pas ce qu'il a
  /// reçu, il dit seulement qu'il a tout vu.
  void markAllRead() {
    if (state.every((item) => item.read)) {
      return;
    }
    state = [
      for (final item in state) item.read ? item : item.copyWith(read: true),
    ];
  }

  /// Supprime définitivement une alerte de l'historique.
  void remove(String dedupKey) {
    state = state.where((item) => item.dedupKey != dedupKey).toList();
  }

  void clear() => state = const <TondeNotification>[];

  /// Fusionne les lignes issues de la boîte de réception serveur (cloche) sans
  /// créer de doublon ni repasser en non-lue une alerte lue localement.
  void mergeServerItems(List<TondeNotification> items) {
    if (items.isEmpty) return;
    final byKey = <String, TondeNotification>{
      for (final item in state) item.dedupKey: item,
    };
    for (final incoming in items) {
      final existing = byKey[incoming.dedupKey];
      if (existing == null) {
        byKey[incoming.dedupKey] = incoming;
      } else {
        byKey[incoming.dedupKey] = existing.copyWith(
          read: existing.read || incoming.read,
        );
      }
    }
    final merged = byKey.values.toList()
      ..sort((a, b) => b.sentAt.compareTo(a.sentAt));
    state = merged;
  }
}

/// Synchronise la boîte de réception serveur (`GET /notifications`) vers le
/// centre de notifications local.
///
/// Ne remonte que les notifications **sans ticket associé** (RDV, alertes de
/// libération de créneau), car les notifications de ticket sont déjà émises en
/// temps réel par le veilleur local — les fusionner en double serait trompeur.
/// Sans API configurée (démo / tests) ou hors ligne : no-op silencieux.
final serverNotificationsSyncProvider = FutureProvider<void>((ref) async {
  final config = ref.watch(appConfigProvider);
  if (!config.isApiConfigured) return;
  try {
    final client = ref.watch(apiClientProvider);
    final payload = await client
        .get(
          '/notifications',
          query: <String, dynamic>{'page': 1, 'page_size': 50},
        )
        .timeout(const Duration(seconds: 10));
    final data = payload['data'];
    final rawItems = data is Map ? data['items'] : null;
    if (rawItems is! List) return;
    final mapped = <TondeNotification>[];
    for (final raw in rawItems) {
      if (raw is! Map) continue;
      final ticketId = raw['ticket_id'];
      if (ticketId is String && ticketId.isNotEmpty) continue;
      final type = raw['type'];
      final title = raw['title'] as String? ?? '';
      final id = raw['id'] as String? ?? '';
      if (id.isEmpty) continue;
      final isSlotAlert =
          title.toLowerCase().contains('créneau') ||
          title.toLowerCase().contains('creneau');
      final sentAt =
          DateTime.tryParse('${raw['created_at'] ?? ''}')?.toLocal() ??
          DateTime.now();
      mapped.add(
        TondeNotification(
          kind: isSlotAlert
              ? TondeNotificationKind.slotAvailable
              : TondeNotificationKind.bookingUpdate,
          title: title,
          body: raw['body'] as String? ?? '',
          ticketNumber: '',
          sentAt: sentAt,
          important: true,
          read: raw['is_read'] as bool? ?? false,
          serverId: id,
          step: type is String ? type : 'booking',
        ),
      );
    }
    ref.read(notificationCenterProvider.notifier).mergeServerItems(mapped);
  } on Object {
    // Hors ligne ou serveur indisponible : l'historique local reste affiché.
  }
});

/// Nombre d'alertes non lues, pour la pastille de l'onglet.
final unreadNotificationsProvider = Provider<int>((ref) {
  final notifications = ref.watch(notificationCenterProvider);
  return notifications.where((item) => !item.read).length;
});

/// Sonnerie d'appel au guichet.
///
/// Instance unique : elle porte l'état « en train de sonner » et la mémoire du
/// dernier ticket sonné, qui sont ce qui empêche deux alertes simultanées.
final callAlertProvider = Provider<CallAlertController>((ref) {
  final controller = CallAlertController(
    // Deux interrupteurs, un seul effet : le réglage général des notifications
    // coupe tout, celui du son ne coupe que l'alerte sonore.
    isEnabled: () =>
        ref.read(notificationsEnabledProvider) &&
        ref.read(callSoundEnabledProvider),
  );
  ref.onDispose(() => unawaited(controller.dispose()));
  return controller;
});

/// Instance unique du veilleur : elle conserve la mémoire des étapes déjà
/// notifiées d'un ticket à l'autre.
final _notificationWatcherProvider = Provider<TicketNotificationWatcher>((ref) {
  final watcher = TicketNotificationWatcher(
    service: ref.watch(notificationServiceProvider),
    localizations: () => _resolveLocalizations(ref),
    onDelivered: (notification) {
      ref.read(notificationCenterProvider.notifier).add(notification);
      // L'appel au guichet est le seul cas qui fait sonner l'application :
      // c'est aussi celui où le client peut être à vingt mètres du guichet,
      // dans le bruit. Le rappel de présentation en hérite — c'est la même
      // urgence, une minute plus tard.
      if (notification.kind == TondeNotificationKind.called ||
          notification.kind == TondeNotificationKind.presentationReminder) {
        unawaited(
          ref
              .read(callAlertProvider)
              .ring(ticketNumber: notification.ticketNumber),
        );
      }
    },
    isEnabled: () => ref.read(notificationsEnabledProvider),
  );
  ref.onDispose(watcher.dispose);
  return watcher;
});

/// Branche le veilleur sur le ticket courant et sur le flux de la file.
///
/// Observé une seule fois, au sommet de l'application : les notifications
/// doivent partir même quand l'utilisateur est sur un autre écran que le suivi.
final ticketNotificationDriverProvider = Provider<void>((ref) {
  final watcher = ref.watch(_notificationWatcherProvider);
  final ticket = ref.watch(activeTicketProvider).value;

  watcher.onTicket(ticket);

  if (ticket == null) {
    // Plus de ticket : plus rien à annoncer. Couper ici évite qu'une sonnerie
    // survive à l'annulation qu'elle annonçait.
    unawaited(ref.read(callAlertProvider).stop());
    return;
  }
  // Le flux est partagé avec les écrans : une seule connexion, plusieurs
  // lecteurs (carte du tableau de bord, suivi, notifications).
  ref.listen(queueTrackingProvider(QueueTrackingKey(ticket)), (previous, next) {
    final snapshot = next.value?.snapshot;
    if (snapshot == null) {
      return;
    }
    watcher.onSnapshot(snapshot);
    // Le client est arrivé au guichet (ou son passage est terminé) : la
    // sonnerie n'a plus de raison d'être, et insister deviendrait du harcèlement.
    if (snapshot.status == QueueStatus.inService ||
        snapshot.status == QueueStatus.done) {
      unawaited(ref.read(callAlertProvider).stop());
    }
  }, fireImmediately: true);
});

/// Charge les libellés dans la langue réellement appliquée par l'application.
Future<AppLocalizations> _resolveLocalizations(Ref ref) {
  final preference = ref.read(localeProvider);
  final code =
      preference?.languageCode ??
      WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  final locale = supportedAppLocales[code] ?? const Locale('fr');
  return AppLocalizations.delegate.load(locale);
}
