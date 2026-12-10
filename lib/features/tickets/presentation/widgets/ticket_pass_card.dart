import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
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

/// Ticket présenté comme un pass numérique.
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
  const TicketPassCard({super.key, required this.ticket, this.onTap});

  final Ticket ticket;
  final VoidCallback? onTap;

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
    final updateAsync = ref.watch(
      queueTrackingProvider(QueueTrackingKey(widget.ticket)),
    );

    // Le flux peut être indisponible (hors ligne, ticket en attente de
    // synchronisation) : la carte retombe alors sur l'état enregistré du
    // ticket, jamais sur « en attente » par défaut — un client absent verrait
    // sa carte lui dire qu'il fait la queue.
    final snapshot = updateAsync.value?.snapshot;
    final status = snapshot?.status ?? queueStatusOf(widget.ticket.status);
    final position = snapshot?.position ?? widget.ticket.position;
    // Le flux fait foi même sans estimation : pas de retour à une valeur
    // périmée du ticket.
    final minutes = snapshot != null
        ? snapshot.estimatedMinutes
        : widget.ticket.estimatedMinutes;
    final counter = snapshot?.counterLabel;

    ref.listen(queueTrackingProvider(QueueTrackingKey(widget.ticket)), (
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

    final agencyMessage = agencyMessageFor(widget.ticket, snapshot);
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
        label: l10n.ticketSemantics(widget.ticket.number, position),
        child: Material(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(24),
            child: Ink(
              // Carte blanche sur fond gris en clair, sans contour ; en sombre
              // un filet discret détache la carte du noir.
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: theme.brightness == Brightness.dark
                    ? Border.all(color: scheme.outlineVariant)
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PassHeader(ticket: widget.ticket, status: status),
                  const _DashedRule(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.passYourNumber,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        TondeValueSwitcher(
                          child: Text(
                            widget.ticket.number,
                            key: ValueKey(widget.ticket.number),
                            style: theme.textTheme.headlineMedium?.copyWith(
                              // Inter en chiffres tabulaires : la police
                              // « monospace » n'existe pas sur tous les
                              // Android et s'affichait en rectangles.
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                              color: scheme.primary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _PassMetric(
                                icon: Icons.groups_2_outlined,
                                label: l10n.detailsPeopleAhead,
                                value: '${position > 1 ? position - 1 : 0}',
                                emphasize: position <= 1,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 34,
                              color: scheme.outlineVariant.withValues(
                                alpha: 0.6,
                              ),
                            ),
                            Expanded(
                              child: _PassMetric(
                                icon: Icons.schedule,
                                label: l10n.trackingWaitTime,
                                value: minutes == null
                                    ? l10n.trackingEtaUnavailable
                                    : l10n.trackingMinutesValue(minutes),
                                // Compte à rebours réel, pas un nombre de
                                // minutes figé. Le widget gère lui-même les
                                // cas « pas d'estimation » et « bientôt ».
                                valueWidget: snapshot == null
                                    ? null
                                    : EtaCountdown(
                                        minutes: minutes,
                                        since: snapshot.etaStart,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (snapshot?.pausedCounters.isNotEmpty ?? false)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _counterPauseLabel(
                              context,
                              l10n,
                              snapshot!.pausedCounters.first,
                            ),
                          ),
                        Row(
                          children: [
                            Icon(
                              Icons.meeting_room_outlined,
                              size: 15,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              counter ?? l10n.passDeskPending,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: counter == null
                                    ? scheme.onSurfaceVariant
                                    : scheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const _DashedRule(),
                  _PassFooter(
                    ticket: widget.ticket,
                    payload: snapshot?.qrPayload,
                    pendingSync: widget.ticket.pendingSync,
                  ),
                ],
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
          agencyName: widget.ticket.agencyName,
        ),
        if (agencyMessage != null) const SizedBox(height: 12),
        card,
      ],
    );
  }
}

class _PassHeader extends StatelessWidget {
  const _PassHeader({required this.ticket, required this.status});

  final Ticket ticket;
  final QueueStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              Icons.account_balance_outlined,
              size: 20,
              color: scheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ticket.organizationName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  ticket.agencyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (ticket.serviceName != null &&
                    ticket.serviceName!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    ticket.serviceName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (ticket.pendingSync)
            const PendingSyncChip()
          else if (ticket.isClosed)
            const _ServedChip()
          else
            QueueStatusBadge(status: status),
        ],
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

class _PassMetric extends StatelessWidget {
  const _PassMetric({
    required this.icon,
    required this.label,
    required this.value,
    this.valueWidget,
    this.emphasize = false,
  });

  final IconData icon;
  final String label;
  final String value;

  /// Remplace le texte figé quand la valeur vit toute seule (compte à rebours).
  final Widget? valueWidget;

  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: scheme.onSurfaceVariant),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        // Une seule ligne, réduite au besoin : « Bientôt votre tour » ne
        // doit pas casser la rangée en deux hauteurs différentes.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: TondeValueSwitcher(
            child: valueWidget ??
              Text(
                value,
                key: ValueKey(value),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: emphasize
                      ? QueueStatusBadge.colorFor(QueueStatus.called)
                      : null,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
          ),
        ),
      ],
    );
  }
}

class _PassFooter extends StatelessWidget {
  const _PassFooter({
    required this.ticket,
    required this.payload,
    required this.pendingSync,
  });

  final Ticket ticket;
  final String? payload;
  final bool pendingSync;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasQr = !pendingSync && payload != null && payload!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
      child: Row(
        children: [
          if (hasQr)
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: QrImageView(
                data: payload!,
                version: QrVersions.auto,
                size: 62,
                padding: EdgeInsets.zero,
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Colors.black,
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Colors.black,
                ),
              ),
            )
          else
            Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                pendingSync
                    ? Icons.cloud_off_rounded
                    : Icons.qr_code_2_rounded,
                size: 40,
                color: scheme.primary,
              ),
            ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              pendingSync ? l10n.passPendingQr : l10n.trackingQrHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Trait de perforation du pass, dessiné à la main pour éviter une dépendance.
class _DashedRule extends StatelessWidget {
  const _DashedRule();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 1,
      child: CustomPaint(
        painter: _DashedRulePainter(
          Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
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

class _DashedRulePainter extends CustomPainter {
  const _DashedRulePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    const dash = 5.0;
    const gap = 4.0;
    var x = 12.0;
    while (x < size.width - 12) {
      canvas.drawLine(Offset(x, 0.5), Offset(x + dash, 0.5), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRulePainter oldDelegate) =>
      oldDelegate.color != color;
}
