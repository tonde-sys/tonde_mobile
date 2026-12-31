import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tonde/app/theme/tonde_motion.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/skeleton.dart';
import 'package:tonde/features/dashboard/presentation/controllers/dashboard_tab_provider.dart';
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
  int _fabRevealToken = 0;

  void _triggerFabReveal() {
    if (!mounted) return;
    setState(() => _fabRevealToken++);
  }

  void _goBack() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    // Onglet principal du tableau de bord : retour à l'onglet Accueil.
    ref.read(dashboardTabProvider.notifier).select(DashboardTabNotifier.home);
  }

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

    // L'onglet vit dans un IndexedStack : on rejoue la révélation du libellé
    // à chaque retour sur l'onglet Rendez-vous depuis un autre onglet.
    ref.listen<int>(dashboardTabProvider, (previous, next) {
      if (next == DashboardTabNotifier.rendezvous &&
          previous != next &&
          ref.read(rdvTabModeProvider) == RdvTabModeNotifier.myRdv) {
        _triggerFabReveal();
      }
    });

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  key: const ValueKey('rendezvous-back-button'),
                  onPressed: _goBack,
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  icon: const Icon(Icons.arrow_back_rounded),
                  iconSize: 23,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    maximumSize: const Size(44, 44),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: EdgeInsets.zero,
                  ),
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    l10n.tabRendezvous,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 146,
                  child: _TabSwitch(
                    labels: [l10n.rdvModeMine, l10n.rdvModeSlots],
                    index: isMine ? 0 : 1,
                    compact: true,
                    onChanged: (i) {
                      ref.read(rdvTabModeProvider.notifier).select(i);
                      if (i == 0) _triggerFabReveal();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: isMine
                        ? _buildMyRdv(context, l10n, bookingsState)
                        : const SlotsExplorerView(
                            outerPadding: EdgeInsets.zero,
                          ),
                  ),
                  if (isMine)
                    Positioned(
                      right: 0,
                      bottom: 16,
                      child: _ExpandableBookingFab(
                        revealToken: _fabRevealToken,
                        label: l10n.rdvFlowTitle,
                        onPressed: _openNewBooking,
                      ),
                    ),
                ],
              ),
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
        if (hasAny) ...[
          const SizedBox(height: 4),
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
                    // Espace en bas pour que la dernière carte puisse remonter
                    // au-dessus du bouton flottant sans rester masquée.
                    padding: const EdgeInsets.only(bottom: 96),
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
    this.compact = false,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.all(compact ? 3 : 4),
      decoration: BoxDecoration(
        color: compact
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.65)
            : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(
          compact ? TondeRadius.pill : TondeRadius.md,
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: TondeMotion.fast,
                  constraints: BoxConstraints(minHeight: compact ? 38 : 0),
                  padding: EdgeInsets.symmetric(
                    vertical: 9,
                    horizontal: compact ? 2 : 8,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == index ? scheme.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(
                      compact ? 9 : TondeRadius.sm,
                    ),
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
                      fontSize: compact ? 12 : 13,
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

/// Bouton flottant « Prendre un RDV » en bas à droite de « Mes RDV ».
///
/// À l'entrée sur l'écran RDV (et à chaque retour sur l'onglet), il s'affiche
/// sous forme de pilule avec l'icône et le libellé pendant 2 secondes, puis se
/// referme en douceur en un cercle avec la seule icône, juste au-dessus du dock.
class _ExpandableBookingFab extends StatefulWidget {
  const _ExpandableBookingFab({
    required this.label,
    required this.onPressed,
    required this.revealToken,
  });

  final String label;
  final VoidCallback onPressed;
  final int revealToken;

  @override
  State<_ExpandableBookingFab> createState() => _ExpandableBookingFabState();
}

class _ExpandableBookingFabState extends State<_ExpandableBookingFab> {
  static const _morphDuration = Duration(milliseconds: 380);
  static const _holdDuration = Duration(seconds: 2);
  static const double _fabSize = 54;

  Timer? _timer;
  bool _expanded = true;

  @override
  void initState() {
    super.initState();
    _scheduleCollapse();
  }

  @override
  void didUpdateWidget(covariant _ExpandableBookingFab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.revealToken != oldWidget.revealToken) {
      setState(() => _expanded = true);
      _scheduleCollapse();
    }
  }

  void _scheduleCollapse() {
    _timer?.cancel();
    _timer = Timer(_holdDuration, () {
      if (mounted) setState(() => _expanded = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: widget.label,
      child: Material(
        color: scheme.primary,
        elevation: 6,
        shadowColor: scheme.shadow.withValues(alpha: 0.30),
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('rdv-new-cta'),
          onTap: widget.onPressed,
          child: AnimatedContainer(
            duration: _morphDuration,
            curve: Curves.easeInOutCubic,
            height: _fabSize,
            padding: EdgeInsets.symmetric(horizontal: _expanded ? 18 : 16.5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  CupertinoIcons.calendar_badge_plus,
                  size: 21,
                  color: scheme.onPrimary,
                ),
                AnimatedAlign(
                  alignment: Alignment.centerLeft,
                  widthFactor: _expanded ? 1 : 0,
                  duration: _morphDuration,
                  curve: Curves.easeInOutCubic,
                  child: AnimatedOpacity(
                    opacity: _expanded ? 1 : 0,
                    duration: Duration(
                      milliseconds: _expanded ? 220 : 160,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          color: scheme.onPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
