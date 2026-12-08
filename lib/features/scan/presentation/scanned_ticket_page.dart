import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/app/theme/tonde_motion.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/skeleton.dart';
import 'package:tonde/features/scan/data/ticket_lookup_service.dart';
import 'package:tonde/features/scan/domain/scanned_ticket.dart';
import 'package:tonde/features/tickets/presentation/ticket_status_display.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';
import 'package:tonde/features/tracking/presentation/widgets/queue_status_badge.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// État public d'un ticket papier scanné.
///
/// Lecture seule, et dit comme tel : ce ticket n'est pas rattaché au compte
/// (le backend n'offre pas de rattachement), donc pas d'alerte. Promettre un
/// suivi qu'on ne peut pas tenir serait pire que de ne rien promettre.
class ScannedTicketPage extends ConsumerWidget {
  const ScannedTicketPage({super.key, required this.token});

  final String token;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(scannedTicketProvider(token));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.scannedTitle)),
      body: SafeArea(
        top: false,
        child: AnimatedSwitcher(
          duration: TondeMotion.medium,
          // Une valeur déjà affichée le reste pendant l'actualisation (et
          // même si elle échoue) : l'écran ne repasse jamais par le squelette.
          child: async.hasValue
              ? RefreshIndicator(
                  key: const ValueKey('data'),
                  onRefresh: () async {
                    try {
                      ref.invalidate(scannedTicketProvider(token));
                      await ref.read(scannedTicketProvider(token).future);
                    } on Object {
                      // L'état précédent reste affiché : un échec
                      // d'actualisation n'efface pas ce qu'on savait.
                    }
                  },
                  child: _TicketView(ticket: async.requireValue),
                )
              : async.hasError
              ? _ErrorView(
                  key: const ValueKey('error'),
                  notFound: async.error is ScannedTicketNotFound,
                  onRetry: () => ref.invalidate(scannedTicketProvider(token)),
                )
              : const _LoadingView(key: ValueKey('loading')),
        ),
      ),
    );
  }
}

class _TicketView extends StatelessWidget {
  const _TicketView({required this.ticket});

  final ScannedTicket ticket;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final status = queueStatusOf(ticket.status);
    final waiting = status == QueueStatus.waiting;
    final place = [
      ticket.serviceName,
      ticket.branchName,
    ].whereType<String>().join(' · ');
    final minutes = ticket.estimatedMinutes;
    final counter = ticket.counterName;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        FadeSlideIn(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(TondeRadius.xxl),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [scheme.primary, scheme.tertiary],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        color: scheme.onPrimary.withValues(alpha: 0.85),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.scannedTitle,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: scheme.onPrimary.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                      QueueStatusBadge(status: status),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    ticket.number,
                    style: theme.textTheme.displayMedium?.copyWith(
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                    ),
                  ),
                  if (place.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      place,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: scheme.onPrimary.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        FadeSlideIn(
          order: 1,
          child: Row(
            children: [
              if (waiting) ...[
                Expanded(
                  child: _Stat(
                    value: '${ticket.peopleAhead}',
                    label: l10n.peopleAhead,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Stat(
                    value: minutes == null
                        ? '—'
                        : minutes < 5
                        ? l10n.trackingEtaSoon
                        : l10n.trackingMinutesValue(minutes),
                    label: minutes == null
                        ? l10n.trackingEtaUnavailable
                        : l10n.trackingWaitTime,
                  ),
                ),
              ] else
                Expanded(
                  child: _Stat(
                    value: counter ?? queueStatusLabelOf(l10n, status),
                    label: counter == null ? l10n.detailsTicket : l10n.passDesk,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FadeSlideIn(
          order: 2,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(TondeRadius.lg),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.visibility_outlined, color: scheme.onSurfaceVariant),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.scannedReadOnly,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: () => context.pushReplacement(AppRoutes.scan),
          icon: const Icon(Icons.qr_code_scanner),
          label: Text(l10n.scanAgain),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Skeleton(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SkeletonBox(height: 160),
            SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: SkeletonBox(height: 84)),
                SizedBox(width: 12),
                Expanded(child: SkeletonBox(height: 84)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({super.key, required this.notFound, required this.onRetry});

  final bool notFound;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              notFound ? Icons.search_off_rounded : Icons.cloud_off_outlined,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            if (notFound) ...[
              Text(
                l10n.scannedNotFoundTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              notFound ? l10n.scannedNotFoundBody : l10n.loadError,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            if (notFound)
              FilledButton.icon(
                onPressed: () => context.pushReplacement(AppRoutes.scan),
                icon: const Icon(Icons.qr_code_scanner),
                label: Text(l10n.scanAgain),
              )
            else
              FilledButton(onPressed: onRetry, child: Text(l10n.retry)),
          ],
        ),
      ),
    );
  }
}
