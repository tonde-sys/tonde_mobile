import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/brand_header.dart';
import 'package:tonde/core/widgets/skeleton.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/presentation/controllers/booking_controller.dart';
import 'package:tonde/features/rdv/presentation/pages/booking_detail_page.dart';
import 'package:tonde/features/rdv/presentation/pages/new_booking_page.dart';
import 'package:tonde/features/rdv/presentation/widgets/rdv_ui.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Onglet Rendez-vous : mes rendez-vous réservés via le lot B.
///
/// L'onglet remplace l'historique Notifications : au lieu de lister ce que
/// l'application a raté, il centralise ce que l'usager a réservé. Les
/// rendez-vous à venir sont groupés au-dessus des passés ; chaque carte
/// affiche l'horaire du créneau et le statut, et se retire par balayage
/// pour annuler la réservation.
class RendezvousTab extends ConsumerWidget {
  const RendezvousTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(bookingsControllerProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BrandHeader(
              titleRegion: Text(
                l10n.tabRendezvous,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              trailing: Row(
                children: [
                  IconButton(
                    tooltip: l10n.rdvRefresh,
                    onPressed:
                        state.isRefreshing || state.isLoading
                            ? null
                            : ref.read(bookingsControllerProvider.notifier).refresh,
                    icon: Icon(
                      state.isRefreshing
                          ? CupertinoIcons.clock
                          : CupertinoIcons.arrow_clockwise,
                      size: 22,
                      color: state.isRefreshing
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.rdvNewBooking,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const NewBookingPage()),
                    ),
                    icon: const Icon(CupertinoIcons.plus),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: state.error != null && state.bookings.isEmpty
                  ? _ErrorState(
                      message: state.error!,
                      onRetry: () =>
                          ref.read(bookingsControllerProvider.notifier).refresh(),
                    )
                  : state.isLoading
                      ? const _LoadingState()
                      : state.bookings.isEmpty
                          ? _EmptyState(
                              onNewBooking: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const NewBookingPage(),
                                ),
                              ),
                            )
                          : ListView(
                              padding: const EdgeInsets.only(bottom: 8),
                              children: [
                                if (state.upcoming.isNotEmpty)
                                  _Section(
                                    label: l10n.rdvUpcoming,
                                    children: [
                                      for (final booking in state.upcoming)
                                        _RdvTile(
                                          booking: booking,
                                          onCancel: () => _cancel(
                                            context,
                                            ref,
                                            booking,
                                          ),
                                          onOpen: () => Navigator.of(context)
                                              .push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  BookingDetailPage(
                                                    booking: booking,
                                                  ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                if (state.past.isNotEmpty)
                                  _Section(
                                    label: l10n.rdvPast,
                                    children: [
                                      for (final booking in state.past)
                                        _RdvTile(
                                          booking: booking,
                                          onCancel: () => _cancel(
                                            context,
                                            ref,
                                            booking,
                                          ),
                                          onOpen: () => Navigator.of(context)
                                              .push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  BookingDetailPage(
                                                    booking: booking,
                                                  ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                              ],
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        RdvSectionLabel(label),
        const SizedBox(height: 8),
        ...children,
      ],
    );
  }
}

/// Charge initiale des rendez-vous : squelette de cartes.
class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: Column(
        children: const [
          SkeletonBox(height: 84, radius: TondeRadius.xl),
          SizedBox(height: 12),
          SkeletonBox(height: 84, radius: TondeRadius.xl),
          SizedBox(height: 12),
          SkeletonBox(height: 84, radius: TondeRadius.xl),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            CupertinoIcons.exclamationmark_triangle,
            size: 48,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onRetry,
            child: Text(AppLocalizations.of(context).rdvRetry),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onNewBooking});

  final VoidCallback onNewBooking;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RdvIconChip(
            icon: CupertinoIcons.calendar_circle_fill,
            color: scheme.primary,
            size: 64,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.rdvEmptyTitle,
            textAlign: TextAlign.center,
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.rdvEmptyBody,
            textAlign: TextAlign.center,
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onNewBooking,
            icon: const Icon(CupertinoIcons.plus, size: 18),
            label: Text(l10n.rdvNewBooking),
          ),
        ],
      ),
    );
  }
}

/// Carte d'un rendez-vous : horaire du créneau, statut, annulation au balayage.
class _RdvTile extends StatelessWidget {
  const _RdvTile({
    required this.booking,
    required this.onCancel,
    required this.onOpen,
  });

  final Booking booking;
  final Future<bool> Function() onCancel;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final time = _formatTime(booking.slotStartAt);
    final canCancel = booking.status.isActive;

    final card = Tooltip(
      message: l10n.rdvViewDetail,
      child: RdvTapCard(
        onTap: onOpen,
        child: RdvCard(
          child: Row(
            children: [
              RdvIconChip(
                icon: booking.status == BookingStatus.completed
                    ? CupertinoIcons.checkmark_circle_fill
                    : CupertinoIcons.calendar,
                color: scheme.primary,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      time,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${l10n.rdvSlotLabel} · '
                      '${_formatDay(booking.slotStartAt, l10n)}',
                      style: text.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (booking.visitorLabel != null &&
                        booking.visitorLabel!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        '${l10n.rdvVisitor} : ${booking.visitorLabel!}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              RdvStatusBadge(status: booking.status, l10n: l10n),
            ],
          ),
        ),
      ),
    );

    // Seuls les rendez-vous encore actifs se retirent par balayage.
    if (!canCancel) return card;
    return Dismissible(
      key: ValueKey(booking.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(TondeRadius.md),
        ),
        child: Icon(
          CupertinoIcons.xmark_circle_fill,
          color: scheme.onErrorContainer,
        ),
      ),
      // Le balayage ne fait qu'**proposer** : la confirmation décide. Si
      // elle est refusée, `confirmDismiss` renvoie false et la tuile reste
      // en place (un `onDismissed` direct l'aurait effacée sans retour).
      confirmDismiss: (_) => onCancel(),
      onDismissed: (_) {},
      child: card,
    );
  }

  String _formatTime(String? iso) {
    final parsed = DateTime.tryParse(iso ?? '');
    if (parsed == null) return '—';
    return DateFormat('HH:mm').format(parsed.toLocal());
  }

  /// Jour du rendez-vous : « Aujourd'hui », « Demain », sinon la date.
  String _formatDay(String? iso, AppLocalizations l10n) {
    final parsed = DateTime.tryParse(iso ?? '');
    if (parsed == null) return '—';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(parsed.year, parsed.month, parsed.day);
    if (day == today) return l10n.rdvToday;
    if (day == today.add(const Duration(days: 1))) return l10n.rdvTomorrow;
    return DateFormat('d MMM').format(parsed.toLocal());
  }
}

/// Annulation d'un rendez-vous depuis l'onglet.
///
/// Le balayage est un geste rapide, facile à faire par mégarde : il ouvre
/// une confirmation. Renvoie true seulement si le rendez-vous a été
/// annulé — l'appelant (un `Dismissible.confirmDismiss`) sait ainsi s'il
/// doit retirer la tuile ou la remettre en place.
Future<bool> _cancel(
  BuildContext context,
  WidgetRef ref,
  Booking booking,
) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showCupertinoDialog<bool>(
    context: context,
    builder: (context) => CupertinoAlertDialog(
      title: Text(l10n.rdvCancel),
      content: Text(l10n.rdvCancelConfirmBody),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.rdvCancelConfirmNo),
        ),
        CupertinoDialogAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.rdvCancelConfirmYes),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;
  if (!context.mounted) return false;

  final messenger = ScaffoldMessenger.of(context);
  try {
    await ref.read(bookingsControllerProvider.notifier).cancel(booking.id);
  } on Object catch (_) {
    if (!context.mounted) return false;
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.rdvCancelFailed)),
    );
    return false;
  }
  messenger.showSnackBar(SnackBar(content: Text(l10n.rdvCancelled)));
  return true;
}
