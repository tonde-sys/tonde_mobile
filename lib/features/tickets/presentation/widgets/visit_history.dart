import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tonde/app/theme/tonde_colors.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// « Mes passages » : les derniers tickets terminés, du plus récent au plus
/// ancien.
///
/// Rien n'est estimé : la durée d'attente n'apparaît que si l'heure de prise
/// ET l'heure d'appel sont connues ; la moyenne, que si au moins deux passages
/// en ont une.
class VisitHistorySection extends StatelessWidget {
  const VisitHistorySection({required this.visits, super.key});

  final List<Ticket> visits;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final waits = visits
        .where((visit) => visit.status == TicketStatus.done)
        .map((visit) => visit.waitDuration)
        .whereType<Duration>()
        .toList(growable: false);
    final average = waits.length >= 2
        ? waits.fold<int>(0, (sum, wait) => sum + wait.inSeconds) ~/
              waits.length
        : null;

    return Column(
      key: const ValueKey('visit-history'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.historyTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (average != null) ...[
          const SizedBox(height: 2),
          Text(
            l10n.historyAverageWait(math.max(1, (average / 60).round())),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 10),
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(TondeRadius.lg),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            children: [
              for (var index = 0; index < visits.length; index++) ...[
                if (index > 0)
                  Divider(
                    height: 1,
                    indent: 64,
                    color: theme.colorScheme.outlineVariant,
                  ),
                _VisitTile(visit: visits[index]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _VisitTile extends StatelessWidget {
  const _VisitTile({required this.visit});

  final Ticket visit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final served = visit.status == TicketStatus.done;
    final tone = served ? TondeColors.success : TondeColors.neutral;
    final wait = served ? visit.waitDuration : null;

    final title = [
      visit.number,
      if ((visit.serviceName ?? '').isNotEmpty) visit.serviceName!,
    ].join(' · ');
    final when = visit.doneAt ?? visit.issuedAt;
    final subtitle = [
      if (visit.agencyName.isNotEmpty) visit.agencyName,
      if (when != null) _formatWhen(context, when),
    ].join(' · ');

    return Semantics(
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(
                  served ? Icons.task_alt_rounded : Icons.event_busy_outlined,
                  size: 20,
                  color: tone,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              wait != null
                  ? l10n.closureWaited(math.max(1, (wait.inSeconds / 60).round()))
                  : served
                  ? l10n.historyServed
                  : l10n.historyCancelled,
              style: theme.textTheme.labelMedium?.copyWith(
                color: served ? scheme.onSurface : scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatWhen(BuildContext context, DateTime when) {
    final local = when.toLocal();
    final material = MaterialLocalizations.of(context);
    return '${material.formatShortMonthDay(local)}, '
        '${material.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
  }
}
