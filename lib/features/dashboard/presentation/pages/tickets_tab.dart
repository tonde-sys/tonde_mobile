import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/core/widgets/brand_header.dart';
import 'package:tonde/core/widgets/skeleton.dart';
import 'package:tonde/features/organizations/presentation/widgets/async_error_view.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';
import 'package:tonde/features/tickets/presentation/controllers/ticket_controller.dart';
import 'package:tonde/features/tickets/presentation/controllers/visit_history_controller.dart';
import 'package:tonde/features/tickets/presentation/widgets/visit_history.dart';
import 'package:tonde/features/tickets/presentation/widgets/ticket_pass.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Onglet Tickets : ticket actif ou état vide.
class TicketsTab extends ConsumerWidget {
  const TicketsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ticketAsync = ref.watch(activeTicketProvider);

    return ticketAsync.when(
      loading: () => const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: SkeletonTicketCard(),
        ),
      ),
      error: (error, stackTrace) => AsyncErrorView(
        error: error,
        onRetry: () => ref.invalidate(activeTicketProvider),
      ),
      data: (ticket) {
        if (ticket == null) {
          final visits =
              ref.watch(visitHistoryProvider).value ?? const <Ticket>[];
          final closed = ref.watch(lastClosedTicketProvider).value;
          if (visits.isNotEmpty) {
            // Des passages existent : l'invitation à prendre un ticket reste
            // en haut, le journal suit — l'onglet devient un carnet de bord.
            return SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  BrandHeader(
                    titleRegion: Text(
                      l10n.tabTickets,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _EmptyState(closed: closed),
                  const SizedBox(height: 32),
                  VisitHistorySection(visits: visits),
                ],
              ),
            );
          }
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BrandHeader(
                    titleRegion: Text(
                      l10n.tabTickets,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _EmptyState(closed: closed),
                  ),
                ],
              ),
            ),
          );
        }
        // Même pass que celui présenté juste après la prise de ticket : un
        // seul écran, une seule source de vérité (le flux de la file).
        return TicketPass(ticket: ticket, variant: TicketPassVariant.tab);
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({this.closed});

  /// Ticket qui vient de cesser d'être actif, s'il y en a un.
  final Ticket? closed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final closed = this.closed;

    // Même distinction que sur l'accueil : un ticket arrivé au guichet a été
    // servi, il n'a pas expiré. C'est le dernier écran que le client consulte
    // après son passage, autant qu'il y lise la vérité.
    final wasServed =
        closed != null &&
        (closed.status == TicketStatus.serving ||
            closed.status == TicketStatus.done);

    final title = closed == null
        ? l10n.noActiveTicket
        : wasServed
        ? l10n.ticketClosedServedTitle
        : l10n.ticketClosedExpiredTitle;
    final body = closed == null
        ? l10n.noActiveTicketBody
        : wasServed
        ? l10n.ticketClosedServedBody(closed.number)
        : l10n.ticketClosedExpiredBody(closed.number);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            closed == null
                ? Icons.confirmation_number_outlined
                : wasServed
                ? Icons.task_alt
                : Icons.hourglass_disabled_outlined,
            size: 56,
            color: closed == null
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => context.push(AppRoutes.organizations),
            icon: const Icon(Icons.confirmation_number_outlined),
            label: Text(l10n.heroCta),
          ),
        ],
      ),
    );
  }
}
