import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/app/theme/tonde_motion.dart';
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
/// l'application a raté, il centralise ce que l'usager a réservé. Deux
/// onglets — « À venir » et « Historique » — séparent les rendez-vous actifs
/// des passés ; chaque carte affiche l'horaire du créneau et le statut, et
/// se retire par balayage pour annuler la réservation.
class RendezvousTab extends ConsumerStatefulWidget {
  const RendezvousTab({super.key});

  @override
  ConsumerState<RendezvousTab> createState() => _RendezvousTabState();
}

enum _RdvTab { upcoming, history }

class _RendezvousTabState extends ConsumerState<RendezvousTab> {
  _RdvTab _tab = _RdvTab.upcoming;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(bookingsControllerProvider);
    final upcoming = state.upcoming;
    final past = state.past;
    final hasAny = state.bookings.isNotEmpty;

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
            if (hasAny)
              Row(
                children: [
                  Expanded(
                    child: _TabSwitch(
                      labels: [l10n.rdvUpcomingTab, l10n.rdvHistoryTab],
                      index: _tab == _RdvTab.upcoming ? 0 : 1,
                      onChanged: (i) => setState(
                        () => _tab =
                            i == 0 ? _RdvTab.upcoming : _RdvTab.history,
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 12),
            Expanded(
              child: state.error != null && !hasAny
                  ? _ErrorState(
                      message: state.error!,
                      onRetry: () => ref
                          .read(bookingsControllerProvider.notifier)
                          .refresh(),
                    )
                  : state.isLoading
                      ? const _LoadingState()
                      : !hasAny
                          ? _EmptyState(
                              onNewBooking: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const NewBookingPage(),
                                ),
                              ),
                            )
                          : _tab == _RdvTab.upcoming
                              ? (upcoming.isEmpty
                                  ? _EmptyState(
                                      onNewBooking: () =>
                                          Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const NewBookingPage(),
                                        ),
                                      ),
                                    )
                                  : _RdvList(
                                      bookings: upcoming,
                                      onCancel: (booking) =>
                                          _cancel(context, ref, booking),
                                    ))
                              : (past.isEmpty
                                  ? _EmptyHistoryState(
                                      onNewBooking: () =>
                                          Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const NewBookingPage(),
                                        ),
                                      ),
                                    )
                                  : _RdvList(
                                      bookings: past,
                                      onCancel: (booking) =>
                                          _cancel(context, ref, booking),
                                    )),
            ),
          ],
        ),
      ),
    );
  }
}

/// Commutateur À venir / Historique.
class _TabSwitch extends StatelessWidget {
  const _TabSwitch({
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(TondeRadius.md),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: TondeMotion.fast,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == index ? scheme.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(TondeRadius.sm),
                  ),
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: i == index
                          ? scheme.onPrimary
                          : scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Liste de cartes de rendez-vous, avec ouverture en détail.
class _RdvList extends StatelessWidget {
  const _RdvList({
    required this.bookings,
    required this.onCancel,
  });

  final List<Booking> bookings;
  final Future<bool> Function(Booking) onCancel;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 8),
      itemCount: bookings.length,
      itemBuilder: (context, i) {
        final booking = bookings[i];
        return _RdvTile(
          booking: booking,
          onCancel: () => onCancel(booking),
          onOpen: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => BookingDetailPage(booking: booking),
            ),
          ),
        );
      },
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

/// Historique vide : le visiteur n'a pas encore de rendez-vous passé.
class _EmptyHistoryState extends StatelessWidget {
  const _EmptyHistoryState({required this.onNewBooking});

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
            icon: CupertinoIcons.clock,
            color: scheme.onSurfaceVariant,
            size: 64,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.rdvEmptyHistoryTitle,
            textAlign: TextAlign.center,
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.rdvEmptyHistoryMessage,
            textAlign: TextAlign.center,
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onNewBooking,
            icon: const Icon(CupertinoIcons.plus, size: 18),
            label: Text(l10n.rdvEmptyHistoryAction),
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

    final locale = Localizations.localeOf(context);
    final time = _formatTime(booking.slotStartAt, locale);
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
                      '${_formatDay(booking.slotStartAt, l10n, locale)}',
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

  String _formatTime(String? iso, Locale locale) {
    final parsed = DateTime.tryParse(iso ?? '');
    if (parsed == null) return '—';
    return RdvFormats.time(parsed.toLocal(), locale);
  }

  /// Jour du rendez-vous : « Aujourd'hui », « Demain », sinon la date.
  String _formatDay(String? iso, AppLocalizations l10n, Locale locale) {
    final parsed = DateTime.tryParse(iso ?? '');
    if (parsed == null) return '—';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(parsed.year, parsed.month, parsed.day);
    if (day == today) return l10n.rdvToday;
    if (day == today.add(const Duration(days: 1))) return l10n.rdvTomorrow;
    return RdvFormats.dayShort(parsed.toLocal(), locale);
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
