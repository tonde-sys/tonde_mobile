import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/app/theme/app_theme.dart';
import 'package:tonde/app/theme/tonde_motion.dart';
import 'package:tonde/features/dashboard/presentation/widgets/pending_sync_chip.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';
import 'package:tonde/features/tickets/presentation/widgets/agency_message_banner.dart';
import 'package:tonde/features/tickets/presentation/ticket_status_display.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';
import 'package:tonde/features/tracking/presentation/controllers/queue_tracking_controller.dart';
import 'package:tonde/features/tracking/presentation/widgets/eta_countdown.dart';
import 'package:tonde/features/tracking/presentation/widgets/queue_status_badge.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Ticket en cours, résumé sur l'accueil.
///
/// Une seule carte, lisible d'un coup d'œil, dans l'esprit d'une « activité
/// en direct » : où (organisation, agence), quel numéro, combien de personnes
/// devant, dans combien de temps — puis une seule action. Le QR code et le
/// détail vivent sur le pass plein écran, ouvert d'un toucher.
///
/// La carte se met à jour toute seule : elle écoute le même flux temps réel
/// que l'écran de suivi (`queueTrackingProvider`), donc la position, l'attente
/// et le statut bougent sans que l'accueil ait à se reconstruire entièrement.
///
/// Deux retours sensoriels seulement, pour ne pas transformer le téléphone en
/// vibreur :
///  * le passage au statut « appelé » déclenche une vibration franche ;
///  * chaque place gagnée dans la file donne un clic discret.
class TicketPassCard extends ConsumerStatefulWidget {
  const TicketPassCard({
    super.key,
    required this.ticket,
    this.onTap,
    this.action,
  });

  final Ticket ticket;
  final VoidCallback? onTap;

  /// Bouton principal posé en bas de la carte (voir ma position, reprendre
  /// mon ticket…), choisi par l'écran selon l'état du ticket.
  final Widget? action;

  @override
  ConsumerState<TicketPassCard> createState() => _TicketPassCardState();
}

class _TicketPassCardState extends ConsumerState<TicketPassCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ticket = widget.ticket;
    final updateAsync = ref.watch(
      queueTrackingProvider(QueueTrackingKey(ticket)),
    );

    // Le flux peut être indisponible (hors ligne, ticket en attente de
    // synchronisation) : la carte retombe alors sur l'état enregistré du
    // ticket, jamais sur « en attente » par défaut — un client absent verrait
    // sa carte lui dire qu'il fait la queue.
    final snapshot = updateAsync.value?.snapshot;
    final status = effectiveQueueStatusOf(ticket, snapshot);
    final position = snapshot?.position ?? ticket.position;
    final ahead = position > 1 ? position - 1 : 0;
    // Le flux fait foi même sans estimation : pas de retour à une valeur
    // périmée du ticket.
    final minutes = snapshot != null
        ? snapshot.estimatedMinutes
        : ticket.estimatedMinutes;
    final counter = snapshot?.counterLabel ?? ticket.counterLabel;
    // L'état exact, quand le ticket n'attend plus : appelé, au guichet,
    // absent, terminé. Jamais « Bientôt votre tour » à un client déjà appelé.
    final stateValue = ticketStateValueOf(l10n, status, closedAs: ticket.status);
    final stateDetail =
        status == QueueStatus.absent || status == QueueStatus.done
        ? ticketStateDetailOf(l10n, status, closedAs: ticket.status)
        : null;
    final stateColor = QueueStatusBadge.colorFor(status);
    final next = !ticket.pendingSync && isNextInLine(status, position);
    final nextColor = QueueStatusBadge.colorFor(QueueStatus.called);

    ref.listen(queueTrackingProvider(QueueTrackingKey(ticket)), (
      previous,
      next,
    ) {
      final before = previous?.value?.snapshot;
      final after = next.value?.snapshot;
      if (after == null) {
        return;
      }
      if (before?.status != QueueStatus.called &&
          after.status == QueueStatus.called) {
        HapticFeedback.heavyImpact();
        _pulse.forward(from: 0);
      } else if (before != null && after.position < before.position) {
        HapticFeedback.selectionClick();
      }
    });

    final valueStyle = theme.textTheme.titleMedium?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final service = ticket.serviceName;
    final place = [
      ticket.agencyName,
      if (service != null && service.isNotEmpty) service,
    ].join(' · ');

    final agencyMessage = agencyMessageFor(ticket, snapshot);
    final card = AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final beat = _pulse.isAnimating
            ? 1 + 0.02 * (1 - (_pulse.value * 2 - 1).abs())
            : 1.0;
        return Transform.scale(scale: beat, child: child);
      },
      child: Semantics(
        button: widget.onTap != null,
        label: l10n.ticketSemantics(ticket.number, position),
        child: Material(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            child: Ink(
              // Carte blanche sur fond gris en clair, sans contour ; en sombre
              // un filet discret détache la carte du noir.
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: theme.brightness == Brightness.dark
                    ? Border.all(color: scheme.outlineVariant)
                    : null,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // — Où : organisation, agence et service, puis l'état —
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ticket.organizationName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                place,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        if (ticket.pendingSync)
                          const PendingSyncChip()
                        else if (ticket.isClosed)
                          _ServedChip(
                            cancelled: ticket.status == TicketStatus.cancelled,
                          )
                        else
                          QueueStatusBadge(status: status),
                      ],
                    ),
                    const SizedBox(height: 18),
                    // — Le numéro : l'information que l'on vient chercher —
                    Text(
                      l10n.passYourNumber,
                      style: theme.textTheme.bodySmall,
                    ),
                    TondeValueSwitcher(
                      child: Text(
                        ticket.number,
                        key: ValueKey(ticket.number),
                        maxLines: 1,
                        style: theme.textTheme.displaySmall?.copyWith(
                          fontFamily: AppTheme.displayFontFamily,
                          fontSize: 44,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // — Les mesures, en liste groupée façon Réglages iOS :
                    // libellé à gauche, valeur à droite. Chaque valeur a toute
                    // la largeur, rien n'est réduit ni coupé.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: stateValue == null
                            ? [
                                _MetricRow(
                                  icon: Icons.groups_2_outlined,
                                  label: l10n.detailsPeopleAhead,
                                  value: Text(
                                    '$ahead',
                                    key: ValueKey(ahead),
                                    style: valueStyle?.copyWith(
                                      color: next ? nextColor : null,
                                    ),
                                  ),
                                ),
                                const _MetricSeparator(),
                                _MetricRow(
                                  icon: next
                                      ? Icons.near_me_outlined
                                      : Icons.schedule_rounded,
                                  // « État » est court : la valeur garde
                                  // toute la place, sans libellé tronqué.
                                  label: next
                                      ? l10n.stateLabel
                                      : l10n.trackingWaitTime,
                                  // Personne devant : on le dit tel quel,
                                  // plutôt qu'un compte à rebours approximatif.
                                  value: next
                                      ? Text(
                                          l10n.stateNext,
                                          key: const ValueKey('next'),
                                          style: valueStyle?.copyWith(
                                            color: nextColor,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        )
                                      : snapshot == null
                                      ? Text(
                                          minutes == null
                                              ? l10n.trackingEtaUnavailable
                                              : l10n.trackingMinutesValue(
                                                  minutes,
                                                ),
                                          style: valueStyle,
                                        )
                                      // Compte à rebours réel, pas un nombre
                                      // de minutes figé.
                                      : EtaCountdown(
                                          minutes: minutes,
                                          since: snapshot.etaStart,
                                          style: valueStyle,
                                        ),
                                ),
                                // Le guichet n'apparaît que lorsqu'il est
                                // connu : une ligne « en attente » n'apprend
                                // rien.
                                if (counter != null) ...[
                                  const _MetricSeparator(),
                                  _MetricRow(
                                    icon: Icons.storefront_outlined,
                                    label: l10n.passDesk,
                                    value: Text(counter, style: valueStyle),
                                  ),
                                ],
                              ]
                            : [
                                _MetricRow(
                                  icon: _stateIcon(status, ticket.status),
                                  label: l10n.stateLabel,
                                  value: Text(
                                    stateValue,
                                    key: ValueKey(stateValue),
                                    style: valueStyle?.copyWith(
                                      color: stateColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                // Appelé ou au guichet : *lequel* est la seule
                                // chose qui manque au client.
                                if (status == QueueStatus.called ||
                                    status == QueueStatus.inService) ...[
                                  const _MetricSeparator(),
                                  _MetricRow(
                                    icon: Icons.storefront_outlined,
                                    label: l10n.passDesk,
                                    value: Text(
                                      counter ?? l10n.stateCounterOnScreen,
                                      style: valueStyle,
                                    ),
                                  ),
                                ],
                              ],
                      ),
                    ),
                    if (stateDetail != null) ...[
                      const SizedBox(height: 12),
                      Text(stateDetail, style: theme.textTheme.bodySmall),
                    ],
                    if (snapshot?.pausedCounters.isNotEmpty ?? false) ...[
                      const SizedBox(height: 12),
                      _counterPauseLabel(
                        context,
                        l10n,
                        snapshot!.pausedCounters.first,
                      ),
                    ],
                    if (ticket.pendingSync) ...[
                      const SizedBox(height: 12),
                      Text(
                        l10n.passPendingQr,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                    if (widget.action != null) ...[
                      const SizedBox(height: 16),
                      widget.action!,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // Le message de l'agence se lit sur l'accueil aussi, au-dessus du pass :
    // le client n'a pas à ouvrir son ticket pour apprendre qu'un guichet
    // ferme.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AgencyMessageBanner(
          message: agencyMessage,
          agencyName: ticket.agencyName,
        ),
        if (agencyMessage != null) const SizedBox(height: 12),
        card,
      ],
    );
  }
}

/// Une ligne de mesure : icône et libellé gris à gauche, valeur à droite.
class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: muted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
          ),
          const SizedBox(width: 12),
          // Garde-fou pour un nom de guichet très long : la valeur se réduit
          // plutôt que de déborder.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 190),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: TondeValueSwitcher(child: value),
            ),
          ),
        ],
      ),
    );
  }
}

/// Filet entre deux lignes, aligné sur le texte (après l'icône), comme iOS.
class _MetricSeparator extends StatelessWidget {
  const _MetricSeparator();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 0.6,
      indent: 42,
      color: Theme.of(context).colorScheme.outlineVariant,
    );
  }
}

/// Icône de la ligne « État », selon ce qui arrive au ticket.
IconData _stateIcon(QueueStatus status, TicketStatus ticketStatus) =>
    switch (status) {
      QueueStatus.waiting => Icons.hourglass_top_rounded,
      QueueStatus.called => Icons.campaign_outlined,
      QueueStatus.inService => Icons.support_agent_outlined,
      QueueStatus.absent => Icons.person_off_outlined,
      QueueStatus.done =>
        ticketStatus == TicketStatus.cancelled
            ? Icons.cancel_outlined
            : Icons.check_circle_outline,
    };

/// Pastille d'un ticket clos : servi, ou annulé.
class _ServedChip extends StatelessWidget {
  const _ServedChip({this.cancelled = false});

  final bool cancelled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = scheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            cancelled ? Icons.cancel_outlined : Icons.check_circle_outline,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            cancelled ? l10n.historyCancelled : l10n.ticketServed,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

Widget _counterPauseLabel(
  BuildContext context,
  AppLocalizations l10n,
  CounterPauseInfo pause,
) {
  final until = pause.pausedUntil;
  final text = until == null
      ? l10n.trackingCounterPaused(pause.name)
      : l10n.trackingCounterPausedUntil(
          pause.name,
          MaterialLocalizations.of(
            context,
            // `paused_until` arrive en UTC : sans `toLocal()`, Bujumbura
            // (UTC+2) annonçait une reprise deux heures trop tôt.
          ).formatTimeOfDay(TimeOfDay.fromDateTime(until.toLocal())),
        );
  final color = Theme.of(context).colorScheme.tertiary;
  return Row(
    children: [
      Icon(Icons.pause_circle_outline, size: 15, color: color),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
}
