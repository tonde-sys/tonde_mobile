import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/brand_header.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/presentation/controllers/booking_controller.dart';
import 'package:tonde/features/rdv/presentation/pages/booking_detail_page.dart';
import 'package:tonde/features/rdv/presentation/pages/new_booking_page.dart';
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
                    onPressed: state.isRefreshing ? null : state.isLoading ? null : ref.read(bookingsControllerProvider.notifier).refresh,
                    icon: Icon(
                      state.isRefreshing
                          ? Icons.circle_outlined
                          : Icons.refresh,
                      size: 20,
                      color: state.isRefreshing
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.rdvNewBooking,
                    icon: const Icon(Icons.add_rounded),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const NewBookingPage()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: state.error != null && state.bookings.isEmpty
                  ? _ErrorState(message: state.error!, onRetry: () => ref.read(bookingsControllerProvider.notifier).refresh())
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
                                              ref.read(bookingsControllerProvider.notifier).cancel(booking.id),
                                          onOpen: () => Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) => BookingDetailPage(booking: booking),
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
                                              ref.read(bookingsControllerProvider.notifier).cancel(booking.id),
                                          onOpen: () => Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) => BookingDetailPage(booking: booking),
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
          Icon(Icons.wifi_off, size: 48, color: scheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: Text(AppLocalizations.of(context).rdvRetry)),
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
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.calendar_month_outlined,
            size: 48,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            l10n.rdvEmptyTitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.rdvEmptyBody,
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
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final time = _formatTime(booking.slotStartAt);
    final statusLabel = _statusLabel(booking.status, l10n);
    final statusColor = _statusColor(booking.status, colorScheme);
    final canCancel = booking.status.isActive;

    return Dismissible(
      key: ValueKey(booking.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(TondeRadius.md),
        ),
        child: Icon(Icons.cancel_outlined, color: colorScheme.onErrorContainer),
      ),
      onDismissed: (_) {
        if (canCancel) onCancel();
      },
      child: Tooltip(
        message: l10n.rdvViewDetail,
        child: Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
          leading: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(TondeRadius.md),
            ),
            child: Icon(
              booking.status == BookingStatus.completed
                  ? Icons.task_alt_outlined
                  : Icons.event_outlined,
              size: 22,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
          title: Text(
            time,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.rdvSlotLabel),
              if (booking.visitorLabel != null &&
                  booking.visitorLabel!.isNotEmpty)
                Text(booking.visitorLabel!),
              const SizedBox(height: 4),
              Text(
                statusLabel,
                style: textTheme.labelMedium?.copyWith(color: statusColor),
              ),
            ],
          ),
          onTap: onOpen,
          trailing: canCancel
              ? IconButton(
                  tooltip: l10n.rdvCancel,
                  icon: const Icon(Icons.close),
                  onPressed: onCancel,
                )
              : null,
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

  String _statusLabel(BookingStatus status, AppLocalizations l10n) {
    return switch (status) {
      BookingStatus.pending => l10n.rdvStatusPending,
      BookingStatus.confirmed => l10n.rdvStatusConfirmed,
      BookingStatus.completed => l10n.rdvStatusCompleted,
      BookingStatus.cancelled => l10n.rdvStatusCancelled,
      BookingStatus.absent => l10n.rdvStatusAbsent,
    };
  }

  Color _statusColor(BookingStatus status, ColorScheme scheme) {
    return switch (status) {
      BookingStatus.pending => scheme.onSurfaceVariant,
      BookingStatus.confirmed => scheme.primary,
      BookingStatus.completed => scheme.onSurfaceVariant,
      BookingStatus.cancelled => scheme.onSurfaceVariant,
      BookingStatus.absent => scheme.error,
    };
  }
}
