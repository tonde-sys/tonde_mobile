import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/brand_header.dart';
import 'package:tonde/features/dashboard/presentation/controllers/dashboard_tab_provider.dart';
import 'package:tonde/features/notifications/domain/entities/tonde_notification.dart';
import 'package:tonde/features/notifications/presentation/controllers/notification_providers.dart';
import 'package:tonde/features/rdv/presentation/controllers/rdv_tab_mode_provider.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Onglet Notifications : historique des alertes reçues pendant la session.
///
/// Les messages sont exactement ceux envoyés au téléphone : l'usager qui a
/// raté une bannière retrouve la même information ici, dans le même ordre.
///
/// Le tout est groupé par jour, lu ou non lu visible au premier regard, et
/// chaque alerte se retire d'un balayage : l'historique est un confort, l'
/// usager doit pouvoir le consulter sans effort et le nettoyer sans menu.
class NotificationsTab extends ConsumerWidget {
  const NotificationsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BrandHeader(
              titleRegion: Text(
                l10n.tabNotifications,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              trailing: const NotificationCenterActions(),
            ),
            const SizedBox(height: 16),
            const Expanded(child: NotificationCenterBody()),
          ],
        ),
      ),
    );
  }
}

/// Actions de l'écran des notifications : compteur des non lues, tout marquer
/// comme lu, tout effacer.
///
/// Partagées entre l'en-tête de l'onglet et la barre de la page poussée depuis
/// la cloche de l'accueil : les deux présentations du même historique ne
/// doivent pas diverger.
class NotificationCenterActions extends ConsumerWidget {
  const NotificationCenterActions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifications = ref.watch(notificationCenterProvider);
    final unread = ref.watch(unreadNotificationsProvider);
    final center = ref.read(notificationCenterProvider.notifier);

    return Row(
      children: [
        if (unread > 0)
          Text(
            l10n.notifUnreadCount(unread),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        if (unread > 0)
          IconButton(
            tooltip: l10n.notifMarkAllRead,
            onPressed: () => center.markAllRead(),
            icon: const Icon(Icons.check_circle_outline, size: 20),
          ),
        if (notifications.isNotEmpty)
          IconButton(
            tooltip: l10n.notifClearAll,
            onPressed: () => center.clear(),
            icon: const Icon(Icons.delete_sweep_outlined, size: 20),
          ),
      ],
    );
  }
}

/// Contenu défilant du centre des notifications : historique groupé par jour,
/// ou état vide.
///
/// Utilisé par l'onglet comme par la page poussée depuis la cloche de
/// l'accueil — un seul et même historique.
class NotificationCenterBody extends ConsumerWidget {
  const NotificationCenterBody({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Déclenche la récupération des notifications serveur (RDV, créneau libéré).
    ref.watch(serverNotificationsSyncProvider);
    final l10n = AppLocalizations.of(context);
    final notifications = ref.watch(notificationCenterProvider);
    final center = ref.read(notificationCenterProvider.notifier);

    if (notifications.isEmpty) {
      return const _EmptyState();
    }
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(serverNotificationsSyncProvider),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 8),
        children: [
          for (final section in _sections(l10n, notifications))
            _Section(
              label: section.label,
              children: [
                for (final item in section.items)
                  _NotificationTile(
                    notification: item,
                    onMarkRead: () => center.markRead(item.dedupKey),
                    onOpen: _hasRdvTarget(item)
                        ? () => _openNotificationTarget(context, ref, item)
                        : null,
                    onRemove: () => center.remove(item.dedupKey),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  static bool _hasRdvTarget(TondeNotification item) =>
      item.kind == TondeNotificationKind.bookingUpdate ||
      item.kind == TondeNotificationKind.slotAvailable;

  static void _openNotificationTarget(
    BuildContext context,
    WidgetRef ref,
    TondeNotification item,
  ) {
    if (!_hasRdvTarget(item)) return;
    ref.read(notificationCenterProvider.notifier).markRead(item.dedupKey);
    ref
        .read(rdvTabModeProvider.notifier)
        .select(
          item.kind == TondeNotificationKind.slotAvailable
              ? RdvTabModeNotifier.slotsExplorer
              : RdvTabModeNotifier.myRdv,
        );
    ref
        .read(dashboardTabProvider.notifier)
        .select(DashboardTabNotifier.rendezvous);
    context.go(AppRoutes.home);
  }

  /// Groupe les alertes par jour, du plus récent au plus ancien.
  List<_SectionData> _sections(
    AppLocalizations l10n,
    List<TondeNotification> notifications,
  ) {
    final today = _dayStart(DateTime.now().toUtc());
    final yesterday = today.subtract(const Duration(days: 1));
    final sections = <_SectionData>[];
    for (final notification in notifications) {
      final day = _dayStart(notification.sentAt.toUtc());
      final label = day == today
          ? l10n.notifSectionToday
          : day == yesterday
          ? l10n.notifSectionYesterday
          : l10n.notifSectionEarlier;
      final last = sections.isNotEmpty ? sections.last : null;
      if (last != null && last.label == label) {
        last.items.add(notification);
      } else {
        sections.add(_SectionData(label: label, items: [notification]));
      }
    }
    return sections;
  }
}

/// Début de la journée (midi) d'une date, pour comparer deux dates au jour
/// près sans tenir compte de l'heure.
DateTime _dayStart(DateTime value) {
  return DateTime(value.year, value.month, value.day);
}

/// Un jour d'historique, avec son libellé.
class _SectionData {
  _SectionData({required this.label, required this.items});

  final String label;
  final List<TondeNotification> items;
}

class _Section extends StatelessWidget {
  const _Section({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ),
        ...children,
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.notifications_none,
            size: 48,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            l10n.notifCenterEmpty,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.notifCenterEmptyBody,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.onMarkRead,
    required this.onRemove,
    this.onOpen,
  });

  final TondeNotification notification;
  final VoidCallback onMarkRead;
  final VoidCallback onRemove;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final unread = !notification.read;

    return Dismissible(
      key: ValueKey(notification.dedupKey),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(TondeRadius.md),
        ),
        child: Icon(Icons.delete_outline, color: colorScheme.onErrorContainer),
      ),
      onDismissed: (_) => onRemove(),
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        // Une alerte non lue se repère au premier regard : fond teinté et
        // titre en gras. Une fois lue, elle redevient une carte neutre.
        color: unread
            ? colorScheme.primaryContainer.withValues(alpha: 0.35)
            : null,
        child: ListTile(
          onTap: (unread || onOpen != null)
              ? () {
                  if (unread) onMarkRead();
                  onOpen?.call();
                }
              : null,
          // Suppression directe : l'historique est un confort, l'usager doit
          // pouvoir faire le ménage sans passer par un menu. Le balayage
          // (Dismissible) est un moyen supplémentaire.
          trailing: IconButton(
            tooltip: l10n.notifDelete,
            icon: const Icon(Icons.delete_outline),
            color: colorScheme.onSurfaceVariant,
            onPressed: onRemove,
          ),
          leading: CircleAvatar(
            backgroundColor: notification.urgent
                ? colorScheme.errorContainer
                : notification.important
                ? colorScheme.primaryContainer
                : colorScheme.surfaceContainerHighest,
            child: Icon(
              _iconFor(notification.kind),
              size: 20,
              color: notification.urgent
                  ? colorScheme.onErrorContainer
                  : colorScheme.primary,
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  notification.title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: unread ? FontWeight.w800 : FontWeight.w500,
                    color: unread
                        ? colorScheme.onSurface
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (notification.urgent)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Icon(
                    Icons.campaign_outlined,
                    size: 16,
                    color: colorScheme.error,
                  ),
                ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.body,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    // Le numéro du ticket est l'étiquette de l'alerte :
                    // deux files ne se confondent jamais dans l'historique.
                    if (notification.ticketNumber.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(TondeRadius.pill),
                        ),
                        child: Text(
                          notification.ticketNumber,
                          style: textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    Text(
                      _time(notification.sentAt),
                      style: textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Heure pour les alertes du jour et d'hier (le jour est indiqué par la
  /// section), date complète au-delà.
  String _time(DateTime sentAt) {
    final today = _dayStart(DateTime.now().toUtc());
    final yesterday = today.subtract(const Duration(days: 1));
    final day = _dayStart(sentAt.toUtc());
    if (day == today || day == yesterday) {
      return DateFormat.Hm().format(sentAt);
    }
    return DateFormat('dd/MM/yy HH:mm').format(sentAt);
  }

  static IconData _iconFor(TondeNotificationKind kind) {
    return switch (kind) {
      TondeNotificationKind.ticketConfirmed =>
        Icons.confirmation_number_outlined,
      TondeNotificationKind.queueProgress => Icons.trending_up,
      TondeNotificationKind.turnApproaching => Icons.directions_walk,
      TondeNotificationKind.called => Icons.campaign_outlined,
      TondeNotificationKind.presentationReminder => Icons.alarm,
      TondeNotificationKind.absent => Icons.person_off_outlined,
      TondeNotificationKind.resumed => Icons.replay,
      TondeNotificationKind.served => Icons.celebration_outlined,
      TondeNotificationKind.nextInLine => Icons.near_me_outlined,
      TondeNotificationKind.inService => Icons.support_agent_outlined,
      TondeNotificationKind.counterChanged => Icons.swap_horiz_rounded,
      TondeNotificationKind.cancelled => Icons.cancel_outlined,
      TondeNotificationKind.bookingUpdate => Icons.event_note_outlined,
      TondeNotificationKind.slotAvailable =>
        Icons.notifications_active_outlined,
    };
  }
}
