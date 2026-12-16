import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/brand_header.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/presentation/controllers/booking_controller.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Écran de détail d'une réservation — lot B (RDV & créneaux).
///
/// Affiche l'horaire du créneau, le statut, et permet d'annuler la
/// réservation tant qu'elle est encore active (créneau non écoulé).
class BookingDetailPage extends ConsumerWidget {
  const BookingDetailPage({super.key, required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final time = _formatDateTime(booking.slotStartAt);
    final statusLabel = _statusLabel(booking.status, l10n);
    final statusColor = _statusColor(booking.status, scheme);
    final canCancel = booking.status.isActive;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BrandHeader(
                titleRegion: Text(
                  l10n.rdvDetailTitle,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(TondeRadius.lg),
                        ),
                        child: Icon(
                          booking.status == BookingStatus.completed
                              ? Icons.task_alt_outlined
                              : Icons.event_outlined,
                          size: 28,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        time,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.rdvSlotLabel,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        statusLabel,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 24),
                      if (canCancel)
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: scheme.errorContainer,
                            foregroundColor: scheme.onErrorContainer,
                          ),
                          onPressed: () => ref
                              .read(bookingsControllerProvider.notifier)
                              .cancel(booking.id),
                          icon: const Icon(Icons.cancel_outlined),
                          label: Text(l10n.rdvCancel),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDateTime(String? iso) {
    final parsed = DateTime.tryParse(iso ?? '');
    if (parsed == null) return '—';
    return DateFormat('EEEE d MMM, HH:mm').format(parsed.toLocal());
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
