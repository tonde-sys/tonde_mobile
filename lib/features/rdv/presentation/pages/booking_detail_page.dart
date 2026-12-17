import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/app/theme/tonde_motion.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/brand_header.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/presentation/controllers/booking_controller.dart';
import 'package:tonde/features/rdv/presentation/widgets/rdv_ui.dart';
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
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context);
    final time = _formatDateTime(booking.slotStartAt, locale);
    final status = booking.status;
    final canCancel = booking.status.isActive;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BrandHeader(
                titleRegion: Text(
                  l10n.rdvDetailTitle,
                  style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Hero : icône, horaire et libellé du créneau.
                      RdvCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                RdvHeroIcon(status: status),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            RdvStatusBadge(status: status, l10n: l10n),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      FadeSlideIn(
                        order: 1,
                        child: RdvCard(
                          child: _bookingFacts(context, booking, locale),
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (canCancel) ...[
                        FadeSlideIn(
                          order: 2,
                          child: _CancelButton(
                            onPressed: () => _cancel(context, ref),
                          ),
                        ),
                      ] else ...[
                        FadeSlideIn(
                          order: 2,
                          child: _endedNotice(context, booking.status),
                        ),
                      ],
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

  String _formatDateTime(String? iso, Locale locale) {
    final parsed = DateTime.tryParse(iso ?? '');
    if (parsed == null) return '—';
    return RdvFormats.full(parsed.toLocal(), locale);
  }

  String _formatDate(String? iso, Locale locale) {
    final parsed = DateTime.tryParse(iso ?? '');
    if (parsed == null) return '—';
    return RdvFormats.dateOnly(parsed.toLocal(), locale);
  }

  /// Annulation en deux temps : confirmation, puis retour.
  ///
  /// Annuler un rendez-vous est irréversible — on demande confirmation
  /// avant d'appeler le service, et on repart de l'écran une fois fait.
  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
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
    if (confirmed != true) return;
    if (!context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await ref.read(bookingsControllerProvider.notifier).cancel(booking.id);
    } on Object catch (_) {
      if (!context.mounted) return;
      final l10nNow = AppLocalizations.of(context);
      messenger.showSnackBar(
        SnackBar(content: Text(l10nNow.rdvCancelFailed)),
      );
      return;
    }
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.rdvCancelled)),
    );
    navigator.pop();
  }

  /// Faits du rendez-vous : horaire, durée, visiteur, rappel, annulation.
  Widget _bookingFacts(BuildContext context, Booking booking, Locale locale) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final duration = booking.slotDurationMinutes;
    final reminder = booking.reminderSentAt;
    final cancelled = booking.cancelledAt;
    final visitor = booking.visitorLabel;
    final created = booking.createdAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RdvSectionLabel(l10n.rdvSectionWhen),
        const SizedBox(height: 12),
        RdvInfoLine(
          icon: CupertinoIcons.clock,
          label: l10n.rdvSlotLabel,
          value: _formatDateTime(booking.slotStartAt, locale),
        ),
        if (duration != null) ...[
          const SizedBox(height: 8),
          RdvInfoLine(
            icon: CupertinoIcons.timer,
            label: l10n.rdvDuration,
            value: '$duration ${l10n.rdvMinutesUnit}',
          ),
        ],
        if (visitor != null && visitor.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          RdvInfoLine(
            icon: CupertinoIcons.person,
            label: l10n.rdvVisitor,
            value: visitor,
          ),
        ],
        if (reminder != null) ...[
          const SizedBox(height: 8),
          RdvInfoLine(
            icon: CupertinoIcons.bell,
            label: l10n.rdvReminderSent,
            value: _formatDateTime(reminder, locale),
          ),
        ],
        if (cancelled != null) ...[
          const SizedBox(height: 8),
          RdvInfoLine(
            icon: CupertinoIcons.xmark_circle,
            color: scheme.error,
            label: l10n.rdvCancelledOn,
            value: _formatDate(cancelled, locale),
          ),
        ],
        if (created != null) ...[
          const SizedBox(height: 8),
          RdvInfoLine(
            icon: CupertinoIcons.calendar,
            label: l10n.rdvCreatedOn,
            value: _formatDate(created, locale),
          ),
        ],
      ],
    );
  }

  /// Bandeau de fin : le rendez-vous est clos, plus rien à faire ici.
  Widget _endedNotice(BuildContext context, BookingStatus status) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final closed = status != BookingStatus.pending &&
        status != BookingStatus.confirmed;
    final label = closed
        ? l10n.rdvClosedNotice
        : l10n.rdvUpcomingNotice;
    return RdvCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(
            CupertinoIcons.info_circle,
            size: 20,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bouton d'annulation (sur fond d'erreur, pleine largeur).
class _CancelButton extends StatelessWidget {
  const _CancelButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.errorContainer,
          foregroundColor: scheme.onErrorContainer,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TondeRadius.md),
          ),
        ),
        onPressed: onPressed,
        icon: const Icon(CupertinoIcons.xmark_circle_fill, size: 20),
        label: Text(l10n.rdvCancel),
      ),
    );
  }
}
