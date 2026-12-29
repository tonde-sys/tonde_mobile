import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/skeleton.dart';
import 'package:tonde/core/widgets/tonde_back_button.dart';
import 'package:tonde/core/widgets/tonde_chevron.dart';
import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/organizations/domain/entities/organization.dart';
import 'package:tonde/features/organizations/domain/service_requirements.dart';
import 'package:tonde/features/organizations/presentation/controllers/organizations_controller.dart';
import 'package:tonde/features/organizations/presentation/organization_type_style.dart';
import 'package:tonde/features/organizations/presentation/pages/service_detail_page.dart';
import 'package:tonde/features/organizations/presentation/widgets/agency_opening_badge.dart';
import 'package:tonde/features/organizations/presentation/widgets/async_error_view.dart';
import 'package:tonde/features/rdv/presentation/pages/new_booking_page.dart';
import 'package:tonde/features/rdv/presentation/widgets/rdv_ui.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Étape intermédiaire entre l'agence et le ticket : le choix du service.
///
/// Un ticket n'a de sens que rattaché à une file, et une agence en gère
/// plusieurs (« Ouverture de compte » et « Retrait & dépôt » ne font pas la
/// même queue). Le client choisit donc son service ici, puis confirme sur
/// l'écran suivant.
class AgencyServicesPage extends ConsumerWidget {
  const AgencyServicesPage({
    super.key,
    required this.organizationId,
    required this.agencyId,
  });

  final String organizationId;
  final String agencyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final organizationsAsync = ref.watch(organizationsProvider);
    final agenciesAsync = ref.watch(agenciesProvider(organizationId));
    final servicesAsync = ref.watch(
      servicesProvider((organizationId: organizationId, agencyId: agencyId)),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.servicesTitle),
        leading: const TondeBackButton(
          key: ValueKey('agency-services-back'),
        ),
      ),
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
          data: (agencies) {
            final organization = _findOrganization(organizations);
            final agency = _findAgency(agencies);
            if (organization == null || agency == null) {
              return const SizedBox.shrink();
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _AgencyHeader(organization: organization, agency: agency),
                const SizedBox(height: 20),
                Text(
                  l10n.servicesChooseHint,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                ...servicesAsync.when(
                  loading: () => const [
                    SkeletonList(
                      count: 3,
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                    ),
                  ],
                  error: (error, stackTrace) => [
                    AsyncErrorView(
                      error: error,
                      onRetry: () => ref.invalidate(
                        servicesProvider((
                          organizationId: organizationId,
                          agencyId: agencyId,
                        )),
                      ),
                    ),
                  ],
                  data: (services) => services.isEmpty
                      ? [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Center(child: Text(l10n.servicesEmpty)),
                          ),
                        ]
                      : [
                          for (final service in services)
                            _ServiceTile(
                              service: service,
                              onBookRdv: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => NewBookingPage(
                                    organizationId: organizationId,
                                    agencyId: agencyId,
                                    serviceId: service.id,
                                    initialService: service,
                                  ),
                                ),
                              ),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ServiceDetailPage(
                                    organizationId: organizationId,
                                    organizationName: organization.name,
                                    agencyId: agencyId,
                                    agencyName: agency.name,
                                    service: service,
                                  ),
                                ),
                              ),
                            ),
                        ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Organization? _findOrganization(List<Organization> organizations) {
    for (final organization in organizations) {
      if (organization.id == organizationId) {
        return organization;
      }
    }
    return null;
  }

  Agency? _findAgency(List<Agency> agencies) {
    for (final agency in agencies) {
      if (agency.id == agencyId) {
        return agency;
      }
    }
    return null;
  }
}

class _AgencyHeader extends StatelessWidget {
  const _AgencyHeader({required this.organization, required this.agency});

  final Organization organization;
  final Agency agency;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: scheme.primaryContainer,
              child: Icon(
                organization.type.icon,
                size: 22,
                color: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    agency.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    organization.name,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    agency.address,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AgencyOpeningBadge(agency: agency),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Semantics(
              label: l10n.queueCountSemantics(agency.waitingCount),
              child: ExcludeSemantics(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.people_alt_outlined,
                        size: 16,
                        color: scheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${agency.waitingCount}',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({
    required this.service,
    required this.onTap,
    required this.onBookRdv,
  });

  final AgencyService service;
  final VoidCallback onTap;
  final VoidCallback onBookRdv;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final docs = parseRequiredDocuments(service.requirements);
    final preview = service.description
        .split('\n')
        .map((line) => line.trim().replaceAll(RegExp(r'[.\s]+$'), ''))
        .where((line) => line.isNotEmpty)
        .join(' · ');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: RdvCard(
        padding: EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(TondeRadius.xl),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RdvIconChip(icon: serviceIconFor(service.name), size: 40),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                service.name,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (docs.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Text(
                                    l10n.serviceDocsCount(docs.length),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: scheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: TondeChevron(),
                        ),
                      ],
                    ),
                    if (preview.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          l10n.queueAhead(service.waitingCount),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        _EstimatedWaitBadge(
                          minutes: service.estimatedWaitMinutes,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: ValueKey('service-rdv-${service.id}'),
                        onPressed: onBookRdv,
                        icon: const Icon(
                          Icons.calendar_month_outlined,
                          size: 17,
                        ),
                        label: Text(
                          l10n.rdvFlowTitle,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              TondeRadius.lg,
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
        ),
      ),
    );
  }
}

/// Temps d'attente estimé d'un service, affiché avant même que le client
/// prenne son ticket : c'est l'information principale qui lui permet de
/// décider s'il rejoint cette file maintenant ou plus tard.
///
/// Un service sans estimation fiable (capacité inconnue côté backend) affiche
/// un état « en estimation » au lieu d'un nombre qui serait trompeur.
class _EstimatedWaitBadge extends StatelessWidget {
  const _EstimatedWaitBadge({required this.minutes});

  final int? minutes;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: minutes == null
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.12)
            : scheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            minutes == null
                ? Icons.hourglass_top_outlined
                : Icons.timer_outlined,
            size: 14,
            color: minutes == null ? scheme.onSurfaceVariant : scheme.primary,
          ),
          const SizedBox(width: 4),
          Text(
            minutes == null
                ? l10n.serviceEstimatedWaitUnavailable
                : l10n.serviceEstimatedWait(minutes!),
            style: theme.textTheme.labelSmall?.copyWith(
              color: minutes == null ? scheme.onSurfaceVariant : scheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Icône d'un service, devinée d'après son nom.
///
/// Le backend ne transmet pas de catégorie de service : une même icône sur
/// toute la liste obligeait à lire chaque ligne. Quelques mots-clés courants
/// (français, anglais, kirundi) suffisent à distinguer les guichets ; à défaut
/// on garde l'icône générique.
IconData serviceIconFor(String name) {
  final n = name.toLowerCase();
  bool has(List<String> words) => words.any(n.contains);
  if (has(['retrait', 'dépôt', 'depot', 'cash', 'espèce', 'withdraw'])) {
    return Icons.payments_outlined;
  }
  if (has(['virement', 'transfert', 'transfer', 'envoi'])) {
    return Icons.swap_horiz_rounded;
  }
  if (has(['crédit', 'credit', 'prêt', 'pret', 'loan', 'financement'])) {
    return Icons.request_quote_outlined;
  }
  if (has(['change', 'devise', 'currency'])) {
    return Icons.currency_exchange_rounded;
  }
  if (has(['compte', 'account', 'konte'])) {
    return Icons.account_balance_wallet_outlined;
  }
  if (has(['carte', 'card'])) {
    return Icons.credit_card_rounded;
  }
  if (has(['laboratoire', 'labo', 'analyse', 'laboratory'])) {
    return Icons.biotech_outlined;
  }
  if (has(['pharmac', 'médicament', 'medicine'])) {
    return Icons.medication_outlined;
  }
  if (has(['maternité', 'maternite', 'grossesse', 'maternity'])) {
    return Icons.pregnant_woman_rounded;
  }
  if (has(['imagerie', 'radio', 'échographie', 'imaging', 'scanner'])) {
    return Icons.monitor_heart_outlined;
  }
  if (has(['vaccin', 'vaccine'])) {
    return Icons.vaccines_outlined;
  }
  if (has(['consult', 'médecin', 'medecin', 'doctor', 'soin'])) {
    return Icons.medical_services_outlined;
  }
  if (has(['paiement', 'facture', 'payment', 'bill'])) {
    return Icons.receipt_long_outlined;
  }
  if (has(['information', 'renseignement', 'accueil', 'info'])) {
    return Icons.info_outline_rounded;
  }
  if (has(['document', 'passeport', 'identité', 'passport'])) {
    return Icons.badge_outlined;
  }
  return Icons.assignment_outlined;
}
