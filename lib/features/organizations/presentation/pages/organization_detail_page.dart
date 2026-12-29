import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/skeleton.dart';
import 'package:tonde/core/widgets/tonde_back_button.dart';
import 'package:tonde/features/organizations/domain/directions_uri.dart';
import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/organizations/domain/entities/organization.dart';
import 'package:tonde/features/organizations/domain/service_requirements.dart';
import 'package:tonde/features/organizations/presentation/controllers/organizations_controller.dart';
import 'package:tonde/features/organizations/presentation/organization_type_style.dart';
import 'package:tonde/features/organizations/presentation/pages/agency_services_page.dart';
import 'package:tonde/features/organizations/presentation/pages/service_detail_page.dart';
import 'package:tonde/features/organizations/presentation/widgets/agency_opening_badge.dart';
import 'package:tonde/features/organizations/presentation/widgets/async_error_view.dart';
import 'package:tonde/features/organizations/presentation/widgets/organization_logo.dart';
import 'package:tonde/features/rdv/presentation/widgets/rdv_ui.dart';
import 'package:tonde/features/rdv/presentation/widgets/slots_explorer_view.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Fiche institution « Voir l'entreprise » : identité (logo, présentation),
/// actions Ticket / Créneaux & RDV, et trois onglets Services, Horaires et Infos.
///
/// Objectif produit : le client comprend *avant* de se déplacer quels services
/// sont offerts, quelles pièces sont demandées, si l'agence est ouverte et
/// comment joindre l'institution.
class OrganizationDetailPage extends ConsumerStatefulWidget {
  const OrganizationDetailPage({super.key, required this.organizationId});

  final String organizationId;

  @override
  ConsumerState<OrganizationDetailPage> createState() =>
      _OrganizationDetailPageState();
}

class _OrganizationDetailPageState
    extends ConsumerState<OrganizationDetailPage> {
  int _tab = 0;
  String? _selectedAgencyId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final organizationsAsync = ref.watch(organizationsProvider);
    final agenciesAsync = ref.watch(agenciesProvider(widget.organizationId));

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: const TondeBackButton(
          key: ValueKey('org-detail-back'),
          fallbackLocation: AppRoutes.organizations,
        ),
        title: Text(
          _headerTitle(organizationsAsync.value),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      body: organizationsAsync.when(
        loading: () => const SkeletonList(),
        error: (error, stackTrace) => AsyncErrorView(
          error: error,
          onRetry: () => ref.invalidate(organizationsProvider),
        ),
        data: (organizations) {
          final organization = _findById(organizations, widget.organizationId);
          if (organization == null) {
            return Center(child: Text(l10n.agenciesEmpty));
          }
          final agencies = agenciesAsync.value ?? const <Agency>[];
          final selectedAgency = _resolveSelectedAgency(agencies);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              _buildHeaderCard(organization),
              if (organization.description.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  organization.description.trim(),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('org-take-ticket-cta'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(TondeRadius.lg),
                        ),
                      ),
                      onPressed: agenciesAsync.isLoading
                          ? null
                          : () => _takeTicket(context, agencies),
                      child: Text(
                        l10n.rdvTakeTicketCta,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.tonal(
                      key: const ValueKey('org-see-slots-cta'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(TondeRadius.lg),
                        ),
                      ),
                      onPressed: () =>
                          _openInstitutionSlots(context, organization),
                      child: Text(
                        l10n.serviceChooseSlotCta,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _SegmentedTabs(
                index: _tab,
                labels: [l10n.servicesTitle, l10n.orgHoursTab, l10n.orgInfoTab],
                onSelected: (value) => setState(() => _tab = value),
              ),
              const SizedBox(height: 14),
              if (_tab == 0)
                ..._buildServicesSection(
                  l10n,
                  agenciesAsync,
                  selectedAgency,
                  agencies,
                )
              else if (_tab == 1)
                ..._buildHoursSection(l10n, agenciesAsync, selectedAgency)
              else
                ..._buildInfoSection(l10n, organization, selectedAgency),
            ],
          );
        },
      ),
    );
  }

  String _headerTitle(List<Organization>? organizations) {
    if (organizations != null) {
      final name = _findById(organizations, widget.organizationId)?.name.trim();
      if (name != null && name.isNotEmpty) return name;
    }
    return AppLocalizations.of(context).organizationsTitle;
  }

  Widget _buildHeaderCard(Organization organization) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final city = organization.city.trim().isNotEmpty
        ? organization.city.trim()
        : null;

    return RdvCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OrganizationLogo(
            name: organization.name,
            logoUrl: organization.logoUrl,
            type: organization.type,
            size: 62,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  organization.name,
                  style: text.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  organization.type.label(l10n),
                  style: text.bodyMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (city != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        CupertinoIcons.location_solid,
                        size: 14,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          city,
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
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildServicesSection(
    AppLocalizations l10n,
    AsyncValue<List<Agency>> agenciesAsync,
    Agency? selectedAgency,
    List<Agency> agencies,
  ) {
    if (agenciesAsync.isLoading) {
      return const [
        SkeletonList(count: 3, padding: EdgeInsets.zero, shrinkWrap: true),
      ];
    }
    if (agenciesAsync.hasError) {
      return [
        AsyncErrorView(
          error: agenciesAsync.error!,
          onRetry: () =>
              ref.invalidate(agenciesProvider(widget.organizationId)),
        ),
      ];
    }
    if (agencies.isEmpty) {
      return [
        Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Text(l10n.agenciesEmpty),
          ),
        ),
      ];
    }
    final agency = selectedAgency ?? agencies.first;
    final query = (organizationId: widget.organizationId, agencyId: agency.id);
    final servicesAsync = ref.watch(servicesProvider(query));

    return [
      Text(
        l10n.agenciesTitle,
        style: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      _AgencyPillRow(
        agencies: agencies,
        selectedId: agency.id,
        keyPrefix: 'org-agency-pill',
        onSelected: (id) => setState(() => _selectedAgencyId = id),
      ),
      const SizedBox(height: 10),
      if (agency.address.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                CupertinoIcons.location_solid,
                size: 15,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  agency.address,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: AgencyOpeningBadge(agency: agency),
      ),
      const SizedBox(height: 14),
      ...servicesAsync.when(
        loading: () => const [
          SkeletonList(count: 3, padding: EdgeInsets.zero, shrinkWrap: true),
        ],
        error: (error, stackTrace) => [
          AsyncErrorView(
            error: error,
            onRetry: () => ref.invalidate(servicesProvider(query)),
          ),
        ],
        data: (services) => services.isEmpty
            ? [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: Text(l10n.servicesEmpty)),
                ),
              ]
            : [
                for (final service in services) ...[
                  _RichServiceCard(
                    service: service,
                    onTap: () => _openServiceDetail(
                      organizationId: widget.organizationId,
                      agency: agency,
                      service: service,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
      ),
    ];
  }

  List<Widget> _buildHoursSection(
    AppLocalizations l10n,
    AsyncValue<List<Agency>> agenciesAsync,
    Agency? selectedAgency,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context);
    if (agenciesAsync.isLoading) {
      return const [
        SkeletonList(count: 2, padding: EdgeInsets.zero, shrinkWrap: true),
      ];
    }
    if (agenciesAsync.hasError || selectedAgency == null) {
      return [
        Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Text(l10n.agenciesEmpty),
          ),
        ),
      ];
    }
    final agencies = agenciesAsync.value!;
    final hours = selectedAgency.operatingHours;
    final hasPerDay = hours != null && hours.isNotEmpty;
    final now = DateTime.now();
    const weekdayKeys = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday',
    ];

    return [
      if (agencies.length > 1) ...[
        _AgencyPillRow(
          agencies: agencies,
          selectedId: selectedAgency.id,
          keyPrefix: 'org-hours-agency',
          onSelected: (id) => setState(() => _selectedAgencyId = id),
        ),
        const SizedBox(height: 12),
      ],
      Align(
        alignment: Alignment.centerLeft,
        child: AgencyOpeningBadge(agency: selectedAgency),
      ),
      const SizedBox(height: 12),
      RdvCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            for (var i = 0; i < 7; i++) ...[
              Builder(
                builder: (context) {
                  final weekdayIndex = i + 1;
                  final isToday = now.weekday == weekdayIndex;
                  final reference = DateTime(2024, 1, 1 + i);
                  var dayLabel = RdvFormats.weekdayFull(reference, locale);
                  if (dayLabel.isNotEmpty) {
                    dayLabel =
                        dayLabel[0].toUpperCase() + dayLabel.substring(1);
                  }
                  String hoursLabel;
                  if (hasPerDay) {
                    final raw = hours[weekdayKeys[i]];
                    if (raw is Map) {
                      final open = raw['open'];
                      final close = raw['close'];
                      hoursLabel = (open is String && close is String)
                          ? '$open – $close'
                          : l10n.orgClosedDay;
                    } else {
                      hoursLabel = l10n.orgClosedDay;
                    }
                  } else {
                    hoursLabel =
                        '${selectedAgency.opensAt ?? '08:00'} – ${selectedAgency.closesAt ?? '17:00'}';
                  }
                  return Container(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      color: isToday
                          ? scheme.primary.withValues(alpha: 0.06)
                          : Colors.transparent,
                      border: i < 6
                          ? Border(
                              bottom: BorderSide(
                                color: scheme.outlineVariant.withValues(
                                  alpha: 0.4,
                                ),
                              ),
                            )
                          : null,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              isToday
                                  ? '$dayLabel ${l10n.orgTodaySuffix}'
                                  : dayLabel,
                              style: text.bodyMedium?.copyWith(
                                fontWeight: isToday
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                          Text(
                            hoursLabel,
                            style: text.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: hoursLabel == l10n.orgClosedDay
                                  ? scheme.onSurfaceVariant
                                  : scheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildInfoSection(
    AppLocalizations l10n,
    Organization organization,
    Agency? selectedAgency,
  ) {
    final text = Theme.of(context).textTheme;
    final street = selectedAgency?.address.trim() ?? '';
    final city = (selectedAgency?.city?.trim().isNotEmpty ?? false)
        ? selectedAgency!.city!.trim()
        : organization.city.trim();
    final showCity =
        city.isNotEmpty && !street.toLowerCase().contains(city.toLowerCase());
    final address = [
      if (street.isNotEmpty) street,
      if (showCity) city,
    ].join(', ');

    return [
      RdvCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (address.isNotEmpty)
              _InfoLine(icon: CupertinoIcons.location_solid, label: address),
            if (selectedAgency?.description != null &&
                selectedAgency!.description!.isNotEmpty) ...[
              const SizedBox(height: 12),
              _InfoLine(
                icon: CupertinoIcons.info_circle,
                label: selectedAgency.description!,
              ),
            ],
            if (selectedAgency != null &&
                (selectedAgency.hasCoordinates || address.isNotEmpty)) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const ValueKey('org-directions-cta'),
                  onPressed: () => _openDirections(selectedAgency, address),
                  icon: const Icon(CupertinoIcons.compass, size: 18),
                  label: Text(l10n.rdvDirections),
                ),
              ),
            ],
            const Divider(height: 28),
            if (organization.hasSupportContact) ...[
              if (organization.supportPhone.trim().isNotEmpty)
                _ContactActionRow(
                  icon: CupertinoIcons.phone_fill,
                  title: organization.supportPhone.trim(),
                  actionLabel: l10n.contactCall,
                  onPressed: () => _launchExternal(
                    Uri(
                      scheme: 'tel',
                      path: organization.supportPhone.trim().replaceAll(
                        ' ',
                        '',
                      ),
                    ),
                  ),
                ),
              if (organization.supportWhatsapp.trim().isNotEmpty)
                _ContactActionRow(
                  icon: CupertinoIcons.chat_bubble_2_fill,
                  title: l10n.contactWhatsApp,
                  actionLabel: l10n.contactWhatsApp,
                  onPressed: () => _launchExternal(
                    Uri.parse(
                      'https://wa.me/${organization.supportWhatsapp.replaceAll(RegExp(r'[^0-9]'), '')}',
                    ),
                  ),
                ),
              if (organization.supportEmail.isNotEmpty)
                _ContactActionRow(
                  icon: CupertinoIcons.mail_solid,
                  title: organization.supportEmail,
                  actionLabel: l10n.contactEmail,
                  onPressed: () => _launchExternal(
                    Uri(scheme: 'mailto', path: organization.supportEmail),
                  ),
                ),
              if (organization.supportHours.isNotEmpty)
                _InfoLine(
                  icon: CupertinoIcons.clock,
                  label: organization.supportHours,
                ),
            ] else
              Text(
                l10n.contactNoChannel,
                style: text.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    ];
  }

  void _openServiceDetail({
    required String organizationId,
    required Agency agency,
    required AgencyService service,
  }) {
    final organizations = ref.read(organizationsProvider).value;
    final orgName =
        _findById(organizations ?? const [], organizationId)?.name ?? '';
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ServiceDetailPage(
          organizationId: organizationId,
          organizationName: orgName,
          agencyId: agency.id,
          agencyName: agency.name,
          service: service,
        ),
      ),
    );
  }

  void _openInstitutionSlots(BuildContext context, Organization organization) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(organization.name)),
          body: SafeArea(
            child: SlotsExplorerView(
              fixedOrganizationId: organization.id,
              fixedOrganizationName: organization.name,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openDirections(Agency agency, String address) async {
    final l10n = AppLocalizations.of(context);
    final uri = directionsUriFor(
      latitude: agency.latitude,
      longitude: agency.longitude,
      address: address,
      city: agency.city,
    );
    if (uri == null) return;
    final ok = await _launchExternal(uri);
    if (!ok && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.rdvDirectionsUnavailable)));
    }
  }

  Future<bool> _launchExternal(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Object {
      return false;
    }
  }

  Agency? _resolveSelectedAgency(List<Agency> agencies) {
    if (agencies.isEmpty) return null;
    for (final agency in agencies) {
      if (agency.id == _selectedAgencyId) return agency;
    }
    return agencies.first;
  }

  Future<void> _takeTicket(BuildContext context, List<Agency> agencies) async {
    if (agencies.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).agenciesEmpty)),
      );
      return;
    }
    var selected = _resolveSelectedAgency(agencies);
    if (agencies.length > 1) {
      selected = await showModalBottomSheet<Agency>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final agency in agencies)
                ListTile(
                  title: Text(agency.name),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (agency.address.isNotEmpty) Text(agency.address),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          AgencyOpeningBadge(agency: agency),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.people_alt_outlined,
                                size: 15,
                                color: Theme.of(
                                  sheetContext,
                                ).colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${agency.waitingCount}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(
                                    sheetContext,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  onTap: () => Navigator.of(sheetContext).pop(agency),
                ),
            ],
          ),
        ),
      );
    }
    if (selected == null || !context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AgencyServicesPage(
          organizationId: widget.organizationId,
          agencyId: selected!.id,
        ),
      ),
    );
  }

  static Organization? _findById(List<Organization> organizations, String id) {
    for (final organization in organizations) {
      if (organization.id == id) {
        return organization;
      }
    }
    return null;
  }
}

class _SegmentedTabs extends StatelessWidget {
  const _SegmentedTabs({
    required this.index,
    required this.labels,
    required this.onSelected,
  });

  final int index;
  final List<String> labels;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const keys = ['org-tab-services', 'org-tab-hours', 'org-tab-info'];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(TondeRadius.lg),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: InkWell(
                key: ValueKey(keys[i]),
                onTap: () => onSelected(i),
                borderRadius: BorderRadius.circular(TondeRadius.md),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                    color: index == i ? scheme.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(TondeRadius.md),
                    border: index == i
                        ? Border.all(
                            color: scheme.primary.withValues(alpha: 0.25),
                          )
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: index == i
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: index == i
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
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

class _AgencyPillRow extends StatelessWidget {
  const _AgencyPillRow({
    required this.agencies,
    required this.selectedId,
    required this.keyPrefix,
    required this.onSelected,
  });

  final List<Agency> agencies;
  final String selectedId;
  final String keyPrefix;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final agency in agencies)
          InkWell(
            key: ValueKey('$keyPrefix-${agency.id}'),
            onTap: () => onSelected(agency.id),
            borderRadius: BorderRadius.circular(TondeRadius.pill),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: agency.id == selectedId
                    ? scheme.primary.withValues(alpha: 0.12)
                    : scheme.surface,
                borderRadius: BorderRadius.circular(TondeRadius.pill),
                border: Border.all(
                  color: agency.id == selectedId
                      ? scheme.primary
                      : scheme.outlineVariant,
                ),
              ),
              child: Text(
                agency.name,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: agency.id == selectedId
                      ? scheme.primary
                      : scheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _RichServiceCard extends StatelessWidget {
  const _RichServiceCard({required this.service, required this.onTap});

  final AgencyService service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final docs = parseRequiredDocuments(service.requirements);

    return RdvCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(TondeRadius.xl),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RdvIconChip(icon: serviceIconFor(service.name), size: 44),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          service.name,
                          style: text.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Icon(
                        CupertinoIcons.chevron_right,
                        size: 16,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                  if (service.description.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      service.description
                          .split('\n')
                          .map((line) => line.trim().replaceAll(RegExp(r'[.\s]+$'), ''))
                          .where((line) => line.isNotEmpty)
                          .join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _SmallTag(
                        icon: CupertinoIcons.person_2,
                        label: l10n.queueNowCount(service.waitingCount),
                      ),
                      _SmallTag(
                        icon: CupertinoIcons.timer,
                        label: service.estimatedWaitMinutes != null
                            ? l10n.serviceEstimatedWait(
                                service.estimatedWaitMinutes!,
                              )
                            : l10n.serviceEstimatedWaitUnavailable,
                        primary: true,
                      ),
                      if (docs.isNotEmpty)
                        _SmallTag(
                          icon: CupertinoIcons.doc_text,
                          label: l10n.serviceDocsCount(docs.length),
                        ),
                    ],
                  ),
                  if (docs.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(TondeRadius.md),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            CupertinoIcons.checkmark_seal,
                            size: 15,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${l10n.servicePrepareTitle} : ${docs.take(2).join(', ')}${docs.length > 2 ? '…' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.labelSmall?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SmallTag extends StatelessWidget {
  const _SmallTag({
    required this.icon,
    required this.label,
    this.primary = false,
  });

  final IconData icon;
  final String label;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = primary ? scheme.primary : scheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactActionRow extends StatelessWidget {
  const _ContactActionRow({
    required this.icon,
    required this.title,
    required this.actionLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String actionLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: onPressed,
            child: Text(actionLabel, maxLines: 1),
          ),
        ],
      ),
    );
  }
}
