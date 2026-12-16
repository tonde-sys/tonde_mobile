import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/brand_header.dart';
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
                          ? const _EmptyState()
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
                                          onCancel: () =>
                                              ref
                                                  .read(
                                                    bookingsControllerProvider,
                                                  )
                                                  .notifier
                                                  .cancel(booking.id),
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
                                          onCancel: () =>
                                              ref
                                                  .read(
                                                    bookingsControllerProvider,
                                                  )
                                                  .notifier
                                                  .cancel(booking.id),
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
        Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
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
  const _EmptyState();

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
            icon: CupertinoIcons.calendar_badge_fill,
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
  final VoidCallback onCancel;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final time = _formatTime(booking.slotStartAt);
    final canCancel = booking.status.isActive;

    return Dismissible(
      key: ValueKey(booking.id),
      direction: DismissDirection.endToStart,
      dismissible: canCancel,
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
      onDismissed: (_) {
        if (canCancel) onCancel();
      },
      child: Tooltip(
        message: l10n.rdvViewDetail,
        child: RdvTapCard(
          onTap: onOpen,
          child: RdvCard(
            child: Row(
              children: [
                RdvIconChip(
                  icon: booking.status == BookingStatus.completed
                      ? CupertinoIcons.checkmark_circle_fill
                      : CupertinoIcons.calendar_badge,
                  color: booking.status == BookingStatus.completed
                      ? scheme.primary
                      : scheme.primary,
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
                        l10n.rdvSlotLabel,
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      if (booking.visitorLabel != null &&
                          booking.visitorLabel!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          booking.visitorLabel!,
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
      ),
    );
  }

  String _formatTime(String? iso) {
    final parsed = DateTime.tryParse(iso ?? '');
    if (parsed == null) return '—';
    return DateFormat('HH:mm').format(parsed.toLocal());
  }
}
