import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tonde/app/theme/tonde_motion.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/brand_header.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/presentation/widgets/booking_action_sheets.dart';
import 'package:tonde/features/rdv/presentation/widgets/rdv_ui.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Écran de détail d'une réservation — lot B (RDV & créneaux).
///
/// Affiche le QR de présentation à l'accueil, le code RDV, l'horaire du
/// créneau, le statut et les actions disponibles (Itinéraire, Reprogrammer,
/// Transformer en ticket à l'arrivée, Annuler).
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
              Row(
                children: [
                  IconButton(
                    tooltip: l10n.rdvBack,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(CupertinoIcons.chevron_back),
                  ),
                  Expanded(
                    child: BrandHeader(
                      titleRegion: Text(
                        l10n.rdvDetailTitle,
                        style: text.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                                      if (booking.serviceName != null) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          booking.serviceName!,
                                          style: text.bodySmall?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (status.isActive) ...[
                              const SizedBox(height: 16),
                              Center(
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(
                                          TondeRadius.md,
                                        ),
                                      ),
                                      child: QrImageView(
                                        data: booking.qrPayload,
                                        size: 156,
                                        padding: EdgeInsets.zero,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${l10n.rdvReferenceCode} : ${booking.referenceCode ?? booking.id}',
                                      style: text.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            RdvStatusBadge(status: status, l10n: l10n),
                          ],
                        ),
                      ),
                      if (booking.isToday && status.isActive) ...[
                        const SizedBox(height: 12),
                        RdvCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                CupertinoIcons.info_circle,
                                size: 18,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  l10n.rdvArrivalNotice,
                                  style: text.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      FadeSlideIn(
                        order: 1,
                        child: RdvCard(
                          child: _bookingFacts(context, booking, locale),
                        ),
                      ),
                      if (status.isActive) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () =>
                                  launchBookingDirections(context, booking),
                              icon: const Icon(
                                CupertinoIcons.location,
                                size: 16,
                              ),
                              label: Text(l10n.rdvDirections),
                            ),
                            if (booking.canReschedule)
                              OutlinedButton.icon(
                                onPressed: () => showRescheduleBookingSheet(
                                  context,
                                  booking,
                                ),
                                icon: const Icon(
                                  CupertinoIcons.calendar,
                                  size: 16,
                                ),
                                label: Text(l10n.rdvReschedule),
                              ),
                          ],
                        ),
                      ],
                      if (booking.canConvertToTicket) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.tonalIcon(
                            onPressed: () =>
                                convertBookingToTicket(context, ref, booking),
                            icon: const Icon(CupertinoIcons.ticket, size: 18),
                            label: Text(
                              l10n.rdvConvertToTicket,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      if (canCancel) ...[
                        FadeSlideIn(
                          order: 2,
                          child: _CancelButton(
                            onPressed: () => cancelBookingWithConfirmation(
                              context,
                              ref,
                              booking,
                              popOnSuccess: true,
                            ),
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
        if (booking.branchAddress != null &&
            booking.branchAddress!.isNotEmpty) ...[
          const SizedBox(height: 8),
          RdvInfoLine(
            icon: CupertinoIcons.location,
            label: l10n.rdvSummaryAddress,
            value: booking.branchAddress!,
          ),
        ],
        if (booking.requirements != null &&
            booking.requirements!.isNotEmpty) ...[
          const SizedBox(height: 8),
          RdvInfoLine(
            icon: CupertinoIcons.doc_text,
            label: l10n.rdvRequirementsLabel,
            value: booking.requirements!,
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

  Widget _endedNotice(BuildContext context, BookingStatus status) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final closed =
        status != BookingStatus.pending && status != BookingStatus.confirmed;
    final label = closed ? l10n.rdvClosedNotice : l10n.rdvUpcomingNotice;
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
