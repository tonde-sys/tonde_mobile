import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tonde/app/theme/tonde_motion.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/brand_header.dart';
import 'package:tonde/core/widgets/skeleton.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/presentation/controllers/booking_controller.dart';
import 'package:tonde/features/rdv/presentation/controllers/rdv_tab_mode_provider.dart';
import 'package:tonde/features/rdv/presentation/pages/booking_detail_page.dart';
import 'package:tonde/features/rdv/presentation/pages/new_booking_page.dart';
import 'package:tonde/features/rdv/presentation/widgets/booking_action_sheets.dart';
import 'package:tonde/features/rdv/presentation/widgets/rdv_ui.dart';
import 'package:tonde/features/rdv/presentation/widgets/slots_explorer_view.dart';
import 'package:tonde/features/tickets/presentation/widgets/qr_fullscreen.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Onglet Rendez-vous en deux modes :
/// - « Mes RDV » : À venir / Historique avec QR, code de référence, Itinéraire,
///   Reprogrammer, Annuler et « Transformer en ticket à l'arrivée » ;
/// - « Créneaux » : explorateur groupé des créneaux publiés (Parcours B1).
class RendezvousTab extends ConsumerStatefulWidget {
  const RendezvousTab({super.key});

  @override
  ConsumerState<RendezvousTab> createState() => _RendezvousTabState();
}

enum _RdvSubTab { upcoming, history }

class _RendezvousTabState extends ConsumerState<RendezvousTab> {
  _RdvSubTab _subTab = _RdvSubTab.upcoming;

  void _openNewBooking() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const NewBookingPage()));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final mode = ref.watch(rdvTabModeProvider);
    final isMine = mode == RdvTabModeNotifier.myRdv;
    final bookingsState = ref.watch(bookingsControllerProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BrandHeader(
              titleRegion: Text(
                l10n.tabRendezvous,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              trailing: isMine
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: l10n.rdvRefresh,
                          onPressed:
                              bookingsState.isRefreshing ||
                                  bookingsState.isLoading
                              ? null
                              : ref
                                    .read(bookingsControllerProvider.notifier)
                                    .refresh,
                          icon: Icon(
                            bookingsState.isRefreshing
                                ? CupertinoIcons.clock
                                : CupertinoIcons.arrow_clockwise,
                            size: 22,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.rdvNewBooking,
                          onPressed: _openNewBooking,
                          icon: const Icon(CupertinoIcons.add),
                        ),
                      ],
                    )
                  : null,
            ),
            const SizedBox(height: 14),
            _TabSwitch(
              labels: [l10n.rdvModeMine, l10n.rdvModeSlots],
              index: isMine ? 0 : 1,
              onChanged: (i) => ref.read(rdvTabModeProvider.notifier).select(i),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: isMine
                  ? _buildMyRdv(context, l10n, bookingsState)
                  : const SlotsExplorerView(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMyRdv(
    BuildContext context,
    AppLocalizations l10n,
    BookingsState state,
  ) {
    final hasAny = state.bookings.isNotEmpty;
    final list = _subTab == _RdvSubTab.upcoming ? state.upcoming : state.past;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const ValueKey('rdv-new-cta'),
            onPressed: _openNewBooking,
            icon: const Icon(CupertinoIcons.calendar_badge_plus, size: 18),
            label: Text(l10n.rdvFlowTitle),
          ),
        ),
        if (hasAny) ...[
          const SizedBox(height: 10),
          _TabSwitch(
            labels: [l10n.rdvUpcomingTab, l10n.rdvHistoryTab],
            index: _subTab == _RdvSubTab.upcoming ? 0 : 1,
            onChanged: (i) => setState(
              () => _subTab = i == 0 ? _RdvSubTab.upcoming : _RdvSubTab.history,
            ),
          ),
        ],
        const SizedBox(height: 12),
        Expanded(
          child: state.error != null && !hasAny
              ? _ErrorState(
                  message: state.error!,
                  onRetry: () =>
                      ref.read(bookingsControllerProvider.notifier).refresh(),
                )
              : state.isLoading
              ? const _LoadingState()
              : !hasAny
              ? _EmptyState(onNewBooking: _openNewBooking)
              : list.isEmpty
              ? RefreshIndicator(
                  onRefresh: ref
                      .read(bookingsControllerProvider.notifier)
                      .refresh,
                  child: ListView(
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.35,
                        child: Center(
                          child: Text(
                            _subTab == _RdvSubTab.upcoming
                                ? l10n.rdvEmptyTitle
                                : l10n.rdvEmptyHistoryTitle,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: ref
                      .read(bookingsControllerProvider.notifier)
                      .refresh,
                  child: ListView.separated(
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, i) => _BookingCard(booking: list[i]),
                  ),
                ),
        ),
      ],
    );
  }
}

/// Commutateur à deux positions (Mes RDV / Créneaux, À venir / Historique).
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
                  padding: const EdgeInsets.symmetric(vertical: 9),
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

/// Carte d'un RDV : référence + QR, créneau, agence, consigne jour J et actions.
class _BookingCard extends ConsumerWidget {
  const _BookingCard({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context);
    final time = _formatTime(booking.slotStartAt, locale);
    final day = _formatDay(booking.slotStartAt, l10n, locale);
    final active = booking.status.isActive;
    final title =
        booking.serviceName ?? booking.organizationName ?? l10n.rdvSlotLabel;

    return RdvTapCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BookingDetailPage(booking: booking),
        ),
      ),
      child: RdvCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ligne date + statut en haut : deux éléments courts, aucun
            // n'étrangle l'autre. Le service, l'agence et le code disposent
            // ensuite de la largeur complète de la carte (plus de code RDV
            // renvoyé sur trois lignes ni d'agence réduite à « Siège… »).
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$day · $time',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                RdvStatusBadge(status: booking.status, l10n: l10n),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (booking.branchName != null &&
                booking.branchName!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    CupertinoIcons.location_solid,
                    size: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      booking.branchName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (booking.referenceCode != null &&
                booking.referenceCode!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(TondeRadius.md),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${l10n.rdvReferenceCode} : ${booking.referenceCode}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                    if (active) ...[
                      const SizedBox(width: 10),
                      Tooltip(
                        message: l10n.rdvReferenceCode,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(TondeRadius.sm),
                          onTap: () => showQrFullscreen(
                            context,
                            payload: booking.qrPayload,
                            ticketNumber: booking.referenceCode ?? booking.id,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(
                                TondeRadius.sm,
                              ),
                            ),
                            child: QrImageView(
                              data: booking.qrPayload,
                              size: 34,
                              padding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (booking.isToday && active) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(TondeRadius.md),
                ),
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.info_circle,
                      size: 16,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 8),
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
            if (active) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => launchBookingDirections(context, booking),
                    icon: const Icon(CupertinoIcons.location, size: 15),
                    label: Text(l10n.rdvDirections),
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  if (booking.canReschedule)
                    OutlinedButton.icon(
                      onPressed: () =>
                          showRescheduleBookingSheet(context, booking),
                      icon: const Icon(CupertinoIcons.calendar, size: 15),
                      label: Text(l10n.rdvReschedule),
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: () =>
                        cancelBookingWithConfirmation(context, ref, booking),
                    icon: const Icon(CupertinoIcons.xmark_circle, size: 15),
                    label: Text(l10n.rdvCancelShort),
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: scheme.error,
                    ),
                  ),
                ],
              ),
              if (booking.canConvertToTicket) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: () =>
                        convertBookingToTicket(context, ref, booking),
                    icon: const Icon(CupertinoIcons.ticket, size: 17),
                    label: Text(
                      l10n.rdvConvertToTicket,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  String _formatTime(String? iso, Locale locale) {
    final parsed = DateTime.tryParse(iso ?? '');
    if (parsed == null) return '—';
    return RdvFormats.time(parsed.toLocal(), locale);
  }

  String _formatDay(String? iso, AppLocalizations l10n, Locale locale) {
    final parsed = DateTime.tryParse(iso ?? '');
    if (parsed == null) return '—';
    final local = parsed.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(local.year, local.month, local.day);
    if (day == today) return l10n.rdvToday;
    if (day == today.add(const Duration(days: 1))) return l10n.rdvTomorrow;
    return RdvFormats.dayShort(local, locale);
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: const Column(
        children: [
          SkeletonBox(height: 120, radius: TondeRadius.xl),
          SizedBox(height: 12),
          SkeletonBox(height: 120, radius: TondeRadius.xl),
          SizedBox(height: 12),
          SkeletonBox(height: 120, radius: TondeRadius.xl),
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
            size: 44,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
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

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RdvIconChip(
                icon: CupertinoIcons.calendar_circle_fill,
                color: scheme.primary,
                size: 60,
              ),
              const SizedBox(height: 14),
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
        ),
      ),
    );
  }
}
