import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/app/theme/app_theme.dart';
import 'package:tonde/app/theme/tonde_motion.dart';
import 'package:tonde/features/dashboard/presentation/widgets/pending_sync_chip.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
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
    final status = snapshot?.status ?? queueStatusOf(ticket.status);
    final position = snapshot?.position ?? ticket.position;
    final ahead = position > 1 ? position - 1 : 0;
    // Le flux fait foi même sans estimation : pas de retour à une valeur
    // périmée du ticket.
    final minutes = snapshot != null
        ? snapshot.estimatedMinutes
        : ticket.estimatedMinutes;
    final counter = snapshot?.counterLabel;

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

    final valueStyle = theme.textTheme.titleLarge?.copyWith(
      fontSize: 19,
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
                                maxLines: 1,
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
                          const _ServedChip()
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
                    // — Les mesures, regroupées sur un fond discret —
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: _Metric(
                                  label: l10n.detailsPeopleAhead,
                                  value: Text(
                                    '$ahead',
                                    key: ValueKey(ahead),
                                    style: valueStyle?.copyWith(
                                      color: position <= 1
                                          ? QueueStatusBadge.colorFor(
                                              QueueStatus.called,
                                            )
                                          : null,
                                    ),
                                  ),
                                ),
                              ),
                              const _MetricDivider(),
                              Expanded(
                                child: _Metric(
                                  label: l10n.trackingWaitTime,
                                  // Compte à rebours réel, pas un nombre de
                                  // minutes figé. Le widget gère lui-même les
                                  // cas « pas d'estimation » et « bientôt ».
                                  value: snapshot == null
                                      ? Text(
                                          minutes == null
                                              ? l10n.trackingEtaUnavailable
                                              : l10n.trackingMinutesValue(
                                                  minutes,
                                                ),
                                          style: valueStyle,
                                        )
                                      : EtaCountdown(
                                          minutes: minutes,
                                          since: snapshot.etaStart,
                                          style: valueStyle,
                                        ),
                                ),
                              ),
                              // Le guichet n'apparaît que lorsqu'il est connu :
                              // une case « en attente » n'apprend rien.
                              if (counter != null) ...[
                                const _MetricDivider(),
                                Expanded(
                                  child: _Metric(
                                    label: l10n.passDesk,
                                    value: Text(counter, style: valueStyle),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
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

/// Une mesure : valeur en gras, libellé gris dessous.
class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Une seule ligne, réduite au besoin : « Bientôt votre tour » ne
          // doit pas casser la rangée en deux hauteurs différentes.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: TondeValueSwitcher(child: value),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _MetricDivider extends StatelessWidget {
  const _MetricDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: VerticalDivider(
        width: 13,
        thickness: 1,
        color: Theme.of(context).colorScheme.outlineVariant,
      ),
    );
  }
}

/// Pastille d'un ticket déjà servi : le client est passé au guichet.
class _ServedChip extends StatelessWidget {
  const _ServedChip();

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
          Icon(Icons.check_circle_outline, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            l10n.ticketServed,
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
