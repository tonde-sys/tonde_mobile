import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/core/widgets/skeleton.dart';
import 'package:tonde/features/notifications/presentation/controllers/notification_providers.dart';
import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/organizations/domain/entities/organization.dart';
import 'package:tonde/features/organizations/presentation/controllers/organizations_controller.dart';
import 'package:tonde/features/organizations/presentation/widgets/agency_opening_badge.dart';
import 'package:tonde/features/organizations/presentation/widgets/async_error_view.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/presentation/controllers/ticket_controller.dart';
import 'package:tonde/features/tickets/presentation/widgets/ticket_pass.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Confirmation de la prise de ticket pour un service précis.
///
/// Le parcours est volontairement linéaire : organisation → agence → service
/// → confirmation. Le service est porté par l'URL, donc revenir en arrière ne
/// fait jamais perdre le choix du client.
class TicketPage extends ConsumerStatefulWidget {
  const TicketPage({
    super.key,
    required this.organizationId,
    required this.agencyId,
    required this.serviceId,
  });

  final String organizationId;
  final String agencyId;
  final String serviceId;

  @override
  ConsumerState<TicketPage> createState() => _TicketPageState();
}

class _TicketPageState extends ConsumerState<TicketPage> {
  /// Numéro du ticket pris **depuis cet écran**.
  ///
  /// Sa confirmation reste affichée même si la démo le marque servi entre
  /// temps. À l'inverse, un ticket servi lors d'une session précédente ne
  /// détourne plus le parcours : le client venu reprendre un ticket voit bien
  /// le bouton de prise, et non la confirmation d'un passage déjà terminé.
  String? _justTaken;

  @override
  Widget build(BuildContext context) {
    final organizationId = widget.organizationId;
    final agencyId = widget.agencyId;
    final organizationsAsync = ref.watch(organizationsProvider);
    final agenciesAsync = ref.watch(agenciesProvider(organizationId));
    final servicesAsync = ref.watch(
      servicesProvider((organizationId: organizationId, agencyId: agencyId)),
    );
    final ticketAsync = ref.watch(activeTicketProvider);
    // Le pass occupe tout l'écran, y compris la barre de statut : pas de barre
    // d'application vide au-dessus de l'en-tête bleu.
    final visibleTicket = ticketAsync.value;
    final passVisible =
        visibleTicket != null &&
        visibleTicket.agencyId == widget.agencyId &&
        (!visibleTicket.isClosed || visibleTicket.number == _justTaken);

    return Scaffold(
      appBar: passVisible ? null : AppBar(),
      body: organizationsAsync.when(
        loading: () => const SkeletonList(),
        error: (error, stackTrace) => AsyncErrorView(
          error: error,
          onRetry: () => ref.invalidate(organizationsProvider),
        ),
        data: (organizations) => agenciesAsync.when(
          loading: () => const SkeletonList(),
          error: (error, stackTrace) => AsyncErrorView(
            error: error,
            onRetry: () => ref.invalidate(agenciesProvider(organizationId)),
          ),
          data: (agencies) => servicesAsync.when(
            loading: () => const SkeletonList(),
            error: (error, stackTrace) => AsyncErrorView(
              error: error,
              onRetry: () => ref.invalidate(
                servicesProvider((
                  organizationId: organizationId,
                  agencyId: agencyId,
                )),
              ),
            ),
            data: (services) {
              final organization = _findOrganization(organizations);
              final agency = _findAgency(agencies);
              final service = _findService(services);
              if (organization == null || agency == null) {
                return const SizedBox.shrink();
              }
              if (service == null) {
                return _ServiceGone(onBack: () => context.pop());
              }
              return ticketAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(),
                ),
                error: (error, stackTrace) => AsyncErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(activeTicketProvider),
                ),
                data: (ticket) {
                  // Un ticket déjà servi ne bloque plus la prise : le client
                  // peut en reprendre un immédiatement.
                  final blocking = ticket != null && !ticket.isClosed;
                  // Deux cas gardent l'écran de confirmation : le ticket encore
                  // en attente de **cette** agence, et celui que le client vient
                  // de prendre ici. Un ticket servi lors d'un passage antérieur
                  // rend la main au parcours de prise, sinon le client ne peut
                  // plus reprendre de ticket depuis le choix du service.
                  final showConfirmation =
                      ticket != null &&
                      ticket.agencyId == agency.id &&
                      (!ticket.isClosed || ticket.number == _justTaken);
                  if (showConfirmation) {
                    return TicketPass(ticket: ticket);
                  }
                  if (blocking) {
                    return _ConflictView(
                      ticket: ticket,
                      onViewTicket: () => context.push(
                        AppRoutes.queueTracking,
                      ),
                    );
                  }
                  return _TakeTicketView(
                    organization: organization,
                    agency: agency,
                    service: service,
                    onTakeTicket: () async {
                      // Autorisation de notification demandée ICI, au moment où
                      // le client accepte d'être prévenu — et non à l'instant de
                      // l'appel, où le dialogue système arriverait par-dessus la
                      // sonnerie qu'il est censé autoriser. Sur Android 13+,
                      // sans cette autorisation, le push est silencieusement
                      // jeté par le système.
                      unawaited(
                        ref.read(notificationServiceProvider).requestPermission(),
                      );
                      await ref
                          .read(activeTicketProvider.notifier)
                          .takeTicket(
                            organization: organization,
                            agency: agency,
                            service: service,
                          );
                      final created = ref.read(activeTicketProvider).value;
                      if (!mounted || created == null || created.isClosed) {
                        return;
                      }
                      setState(() => _justTaken = created.number);
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Organization? _findOrganization(List<Organization> organizations) {
    for (final organization in organizations) {
      if (organization.id == widget.organizationId) {
        return organization;
      }
    }
    return null;
  }

  Agency? _findAgency(List<Agency> agencies) {
    for (final agency in agencies) {
      if (agency.id == widget.agencyId) {
        return agency;
      }
    }
    return null;
  }

  AgencyService? _findService(List<AgencyService> services) {
    for (final service in services) {
      if (service.id == widget.serviceId) {
        return service;
      }
    }
    return null;
  }
}

class _TakeTicketView extends StatelessWidget {
  const _TakeTicketView({
    required this.organization,
    required this.agency,
    required this.service,
    required this.onTakeTicket,
  });

  final Organization organization;
  final Agency agency;
  final AgencyService service;
  final VoidCallback onTakeTicket;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: colorScheme.primaryContainer,
                  child: Icon(
                    Icons.location_on_outlined,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        agency.name,
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        organization.name,
                        style: theme.textTheme.bodyMedium,
                      ),
                      Text(
                        agency.address,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      AgencyOpeningBadge(agency: agency),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.detailsService,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  service.name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (service.description.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    service.description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                // Le temps d'attente estimé est l'information qui précède la
                // décision : on l'affiche en avant, avant même que le client
                // appuie sur « Prendre un ticket ».
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        service.estimatedWaitMinutes == null
                            ? Icons.hourglass_top_outlined
                            : Icons.timer_outlined,
                        size: 20,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.serviceEstimatedWaitLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                letterSpacing: 0.6,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              service.estimatedWaitMinutes == null
                                  ? l10n.serviceEstimatedWaitUnavailable
                                  : l10n.serviceEstimatedWait(
                                      service.estimatedWaitMinutes!,
                                    ),
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.people_alt_outlined,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      l10n.queueAhead(service.waitingCount),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 56,
          child: FilledButton(
            onPressed: onTakeTicket,
            child: Text(l10n.takeTicket),
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => context.pop(),
          child: Text(l10n.changeService),
        ),
      ],
    );
  }
}

class _ServiceGone extends StatelessWidget {
  const _ServiceGone({required this.onBack});

  final VoidCallback onBack;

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
              Icons.assignment_late_outlined,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.serviceUnavailable,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: onBack, child: Text(l10n.changeService)),
          ],
        ),
      ),
    );
  }
}

class _ConflictView extends StatelessWidget {
  const _ConflictView({required this.ticket, required this.onViewTicket});

  final Ticket ticket;
  final VoidCallback onViewTicket;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 16),
        Icon(Icons.warning_amber_rounded, size: 64, color: colorScheme.error),
        const SizedBox(height: 16),
        Text(
          l10n.ticketConflictTitle,
          style: textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          l10n.ticketConflictBody(ticket.agencyName, ticket.number),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          ticket.organizationName,
          style: textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 32),
        FilledButton(onPressed: onViewTicket, child: Text(l10n.viewMyTicket)),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.backToAgencies),
        ),
      ],
    );
  }
}
