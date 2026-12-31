import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/app/theme/tonde_colors.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/features/organizations/domain/agency_opening.dart';
import 'package:tonde/features/organizations/domain/entities/organization.dart';
import 'package:tonde/features/organizations/domain/service_requirements.dart';
import 'package:tonde/features/organizations/presentation/controllers/organizations_controller.dart';
import 'package:tonde/features/organizations/presentation/pages/agency_services_page.dart';
import 'package:tonde/features/organizations/presentation/pages/organization_detail_page.dart';
import 'package:tonde/features/organizations/presentation/pages/service_detail_page.dart';
import 'package:tonde/features/organizations/presentation/widgets/agency_opening_badge.dart';
import 'package:tonde/features/organizations/presentation/widgets/organization_logo.dart';
import 'package:tonde/features/rdv/data/location_service.dart';
import 'package:tonde/features/rdv/data/slot_explorer_service_provider.dart';
import 'package:tonde/features/rdv/domain/entities/slot_explorer_item.dart';
import 'package:tonde/features/rdv/presentation/pages/new_booking_page.dart';
import 'package:tonde/features/rdv/presentation/pages/service_slot_selector_page.dart';
import 'package:tonde/features/rdv/presentation/rdv_error_message.dart';
import 'package:tonde/features/rdv/presentation/widgets/rdv_ui.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Explorateur des créneaux publiés — Parcours B1 (« Créneaux ») et
/// variante B2 quand [fixedOrganizationId] est fourni (fiche institution).
///
/// Deux façons de parcourir l'offre :
/// - **Par institution** (défaut hors fiche) : une carte par entreprise avec
///   logo, pastille Ouverte/Fermée, aperçu des services et de leurs pièces,
///   prochain créneau et boutons « Créneaux & RDV » / « Voir l'entreprise ».
/// - **Par service** : une carte par couple (agence, service), avec ouverture
///   directe du sélecteur de créneaux et alerte « Me prévenir » quand la
///   semaine est complète.
///
/// Filtres : recherche (debounce 350 ms), période (Aujourd'hui, Demain, Cette
/// semaine), « Ouvert maintenant », « Mes organisations », « À proximité » et
/// secteur (Banque, Santé, Université).
class SlotsExplorerView extends ConsumerStatefulWidget {
  const SlotsExplorerView({
    super.key,
    this.fixedOrganizationId,
    this.fixedOrganizationName,
    this.scrollPadding = const EdgeInsets.fromLTRB(0, 8, 0, 96),
    this.outerPadding = const EdgeInsets.symmetric(horizontal: 16),
  });

  final String? fixedOrganizationId;
  final String? fixedOrganizationName;
  final EdgeInsets scrollPadding;

  /// Marge latérale de l'en-tête de filtres et des cartes. Passer
  /// `EdgeInsets.zero` quand le parent applique déjà sa propre marge (évite le
  /// double retrait de 32 px observé dans l'onglet Rendez-vous).
  final EdgeInsets outerPadding;

  @override
  ConsumerState<SlotsExplorerView> createState() => _SlotsExplorerViewState();
}

class _SlotsExplorerViewState extends ConsumerState<SlotsExplorerView> {
  late final TextEditingController _searchController;
  late bool _byInstitution;
  Timer? _debounce;
  String _query = '';
  String _window = 'all';
  String? _sector;
  bool _onlyMyOrgs = false;
  bool _openNowOnly = false;
  bool _proximity = false;
  bool _loading = true;
  String? _error;
  List<SlotExplorerItem> _items = const <SlotExplorerItem>[];
  final Set<String> _subscribedServices = <String>{};
  final Set<String> _subscribedOrgs = <String>{};
  int _epoch = 0;

  @override
  void initState() {
    super.initState();
    _byInstitution = widget.fixedOrganizationId == null;
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() => _query = value.trim());
      _reload();
    });
  }

  Future<void> _reload({bool requestLocation = false}) async {
    final epoch = ++_epoch;
    setState(() {
      _loading = true;
      _error = null;
    });

    final service = ref.read(slotExplorerServiceProvider);
    List<String>? orgIds;
    if (widget.fixedOrganizationId != null) {
      orgIds = <String>[widget.fixedOrganizationId!];
    } else if (_onlyMyOrgs) {
      final orgs = ref.read(organizationsProvider).value ?? const [];
      orgIds = orgs.map((o) => o.id).toList(growable: false);
      if (orgIds.isEmpty) {
        if (mounted && epoch == _epoch) {
          setState(() {
            _items = const <SlotExplorerItem>[];
            _loading = false;
          });
        }
        return;
      }
    }

    try {
      var results = await service.explore(
        query: _query.isEmpty ? null : _query,
        sector: _sector,
        window: _window,
        organizationIds: orgIds,
        onlyPublished: true,
      );
      if (!mounted || epoch != _epoch) return;

      var proximityOn = _proximity;
      if (_proximity || requestLocation) {
        final point = await ref.read(locationServiceProvider).currentPosition();
        if (!mounted || epoch != _epoch) return;
        if (point != null) {
          results =
              results
                  .map((item) {
                    if (item.latitude == null || item.longitude == null) {
                      return item.withDistance(null);
                    }
                    final km = haversineKm(
                      point.latitude,
                      point.longitude,
                      item.latitude!,
                      item.longitude!,
                    );
                    return item.withDistance(km);
                  })
                  .toList(growable: true)
                ..sort((a, b) {
                  final da = a.distanceKm;
                  final db = b.distanceKm;
                  if (da == null && db == null) return 0;
                  if (da == null) return 1;
                  if (db == null) return -1;
                  return da.compareTo(db);
                });
          proximityOn = true;
        } else {
          proximityOn = false;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context).rdvProximityUnavailable,
              ),
            ),
          );
        }
      }

      setState(() {
        _items = results;
        _proximity = proximityOn;
        _loading = false;
      });
    } on Object catch (e) {
      if (!mounted || epoch != _epoch) return;
      setState(() {
        _loading = false;
        _error = rdvErrorMessage(AppLocalizations.of(context), e);
      });
    }
  }

  Future<void> _subscribeAlert(
    SlotExplorerItem item, {
    bool forOrganization = false,
  }) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final alert = await ref
          .read(slotExplorerServiceProvider)
          .subscribeAlert(
            organizationId: item.orgId,
            serviceId: item.serviceId,
            branchId: item.branchId,
          );
      if (!mounted) return;
      setState(() {
        if (alert.active) {
          if (forOrganization) {
            _subscribedOrgs.add(item.orgId);
          } else {
            _subscribedServices.add(item.serviceId);
          }
        }
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            alert.availableNow
                ? l10n.rdvAlertAlreadyOpenNow
                : l10n.rdvAlertSubscribed,
          ),
        ),
      );
    } on Object {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.rdvAlertFailed)));
      }
    }
  }

  void _openService(SlotExplorerItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ServiceSlotSelectorPage.fromItem(item),
      ),
    );
  }

  void _openServiceDetails(SlotExplorerItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ServiceDetailPage(
          organizationId: item.orgId,
          organizationName: item.organizationName,
          agencyId: item.branchId,
          agencyName: item.branchName,
          service: item.toAgencyService(),
        ),
      ),
    );
  }

  void _openOrganizationSlots(String orgId, String branchId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            NewBookingPage(organizationId: orgId, agencyId: branchId),
      ),
    );
  }

  void _openOrganization(String orgId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OrganizationDetailPage(organizationId: orgId),
      ),
    );
  }

  bool _isOpenNow(SlotExplorerItem item) {
    final opening = agencyOpeningAt(item.toAgency(), DateTime.now());
    return opening.state == AgencyOpeningState.open;
  }

  List<SlotExplorerItem> get _visibleItems {
    if (!_openNowOnly) return _items;
    return _items.where(_isOpenNow).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final activeFilterCount = _activeSecondaryFilterCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: widget.outerPadding,
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('slots-explorer-search'),
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) {
                        _debounce?.cancel();
                        _query = _searchController.text.trim();
                        _reload();
                      },
                      decoration: InputDecoration(
                        hintText: l10n.rdvSearchSlotsHint,
                        prefixIcon: const Icon(CupertinoIcons.search, size: 20),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: MaterialLocalizations.of(
                                  context,
                                ).clearButtonTooltip,
                                onPressed: () {
                                  _searchController.clear();
                                  _query = '';
                                  _reload();
                                },
                                icon: const Icon(
                                  CupertinoIcons.xmark_circle_fill,
                                  size: 20,
                                ),
                              ),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(TondeRadius.md),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(TondeRadius.md),
                    child: InkWell(
                      key: const ValueKey('slots-explorer-filter-button'),
                      onTap: _openFilterSheet,
                      borderRadius: BorderRadius.circular(TondeRadius.md),
                      child: Tooltip(
                        message: l10n.explorerFiltersTitle,
                        child: SizedBox(
                          width: 46,
                          height: 46,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Icon(
                                CupertinoIcons.slider_horizontal_3,
                                size: 21,
                                color: activeFilterCount > 0
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                              ),
                              if (activeFilterCount > 0)
                                Positioned(
                                  right: 9,
                                  top: 9,
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: scheme.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _chip(
                      label: l10n.rdvToday,
                      selected: _window == 'today',
                      key: const ValueKey('window-today'),
                      onTap: () => _toggleWindow('today'),
                    ),
                    const SizedBox(width: 8),
                    _chip(
                      label: l10n.rdvTomorrow,
                      selected: _window == 'tomorrow',
                      key: const ValueKey('window-tomorrow'),
                      onTap: () => _toggleWindow('tomorrow'),
                    ),
                    const SizedBox(width: 8),
                    _chip(
                      label: l10n.rdvChipThisWeek,
                      selected: _window == 'week',
                      key: const ValueKey('window-week'),
                      onTap: () => _toggleWindow('week'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _reload,
            child: _buildBody(context, scheme, text, l10n),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(
    BuildContext context,
    ColorScheme scheme,
    TextTheme text,
    AppLocalizations l10n,
  ) {
    if (_loading && _items.isEmpty) {
      return ListView(
        padding: widget.scrollPadding,
        children: const [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 60),
            child: Center(child: CupertinoActivityIndicator(radius: 16)),
          ),
        ],
      );
    }
    if (_error != null && _items.isEmpty) {
      return ListView(
        padding: widget.scrollPadding,
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium,
                ),
                const SizedBox(height: 12),
                FilledButton(onPressed: _reload, child: Text(l10n.rdvRetry)),
              ],
            ),
          ),
        ],
      );
    }

    final items = _visibleItems;
    if (items.isEmpty) {
      return ListView(
        padding: widget.scrollPadding,
        children: [
          const SizedBox(height: 48),
          Icon(
            CupertinoIcons.calendar_badge_minus,
            size: 48,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            _openNowOnly ? l10n.noOpenInstitutionsNow : l10n.rdvExplorerEmpty,
            textAlign: TextAlign.center,
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (_openNowOnly && _items.isNotEmpty) ...[
            const SizedBox(height: 12),
            Center(
              child: OutlinedButton(
                key: const ValueKey('clear-open-now-filter'),
                onPressed: () => setState(() => _openNowOnly = false),
                child: Text(l10n.explorerOpenNow),
              ),
            ),
          ],
        ],
      );
    }

    if (_byInstitution) {
      final groups = _groupByInstitution(items);
      return ListView.separated(
        padding: EdgeInsets.only(
          left: widget.outerPadding.left,
          right: widget.outerPadding.right,
          top: 10,
          bottom: widget.scrollPadding.bottom,
        ),
        itemCount: groups.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final group = groups[index];
          return _InstitutionCard(
            key: ValueKey('institution-card-${group.orgId}'),
            group: group,
            alertSubscribed: _subscribedOrgs.contains(group.orgId),
            onOpenSlots: () => _openOrganizationSlots(
              group.orgId,
              group.representative.branchId,
            ),
            onVisitOrganization: () => _openOrganization(group.orgId),
            onOpenService: _openServiceDetails,
            onSubscribeAlert: () =>
                _subscribeAlert(group.representative, forOrganization: true),
          );
        },
      );
    }

    return ListView.separated(
      padding: EdgeInsets.only(
        left: widget.outerPadding.left,
        right: widget.outerPadding.right,
        top: 10,
        bottom: widget.scrollPadding.bottom,
      ),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) => _ExplorerCard(
        key: ValueKey('explorer-item-${items[index].serviceId}'),
        item: items[index],
        alertSubscribed: _subscribedServices.contains(items[index].serviceId),
        onOpen: () => _openService(items[index]),
        onSubscribeAlert: () => _subscribeAlert(items[index]),
      ),
    );
  }

  List<_InstitutionGroup> _groupByInstitution(List<SlotExplorerItem> items) {
    final order = <String>[];
    final buckets = <String, List<SlotExplorerItem>>{};
    for (final item in items) {
      if (!buckets.containsKey(item.orgId)) {
        order.add(item.orgId);
        buckets[item.orgId] = <SlotExplorerItem>[];
      }
      buckets[item.orgId]!.add(item);
    }
    return [
      for (final orgId in order)
        _InstitutionGroup(orgId: orgId, items: buckets[orgId]!),
    ];
  }

  void _toggleWindow(String value) {
    setState(() => _window = _window == value ? 'all' : value);
    _reload();
  }

  int get _activeSecondaryFilterCount {
    var count = 0;
    if (!_byInstitution) count++;
    if (_openNowOnly) count++;
    if (_onlyMyOrgs) count++;
    if (_proximity) count++;
    if (_sector != null) count++;
    return count;
  }

  void _resetSecondaryFilters() {
    final needsReload = _onlyMyOrgs || _sector != null || _proximity;
    setState(() {
      _byInstitution = widget.fixedOrganizationId == null;
      _openNowOnly = false;
      _onlyMyOrgs = false;
      _sector = null;
      if (_proximity) {
        _proximity = false;
        _items = _items.map((e) => e.withDistance(null)).toList();
      }
    });
    if (needsReload) _reload();
  }

  Future<void> _openFilterSheet() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) {
        final l10n = AppLocalizations.of(sheetContext);
        final sectorChips = <(String, String)>[
          ('bank', l10n.organizationTypeBank),
          ('hospital', l10n.organizationTypeHealth),
          ('university', l10n.rdvChipSectorUniversity),
        ];
        return StatefulBuilder(
          builder: (context, setSheetState) {
            void refresh(VoidCallback action) {
              action();
              setSheetState(() {});
            }

            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.8,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.explorerFiltersTitle,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          IconButton(
                            key: const ValueKey('close-explorer-filters'),
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).closeButtonLabel,
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            icon: const Icon(CupertinoIcons.xmark),
                          ),
                        ],
                      ),
                      Flexible(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.fixedOrganizationId == null) ...[
                                _ModeSwitch(
                                  byInstitution: _byInstitution,
                                  onChanged: (value) => refresh(() {
                                    setState(() => _byInstitution = value);
                                  }),
                                  institutionLabel: l10n.explorerByInstitution,
                                  serviceLabel: l10n.explorerByService,
                                ),
                                const SizedBox(height: 14),
                              ],
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _chip(
                                    label: l10n.explorerOpenNow,
                                    selected: _openNowOnly,
                                    key: const ValueKey('filter-open-now'),
                                    onTap: () => refresh(
                                      () => setState(
                                        () => _openNowOnly = !_openNowOnly,
                                      ),
                                    ),
                                  ),
                                  if (widget.fixedOrganizationId == null)
                                    _chip(
                                      label: l10n.myOrganizations,
                                      selected: _onlyMyOrgs,
                                      key: const ValueKey('filter-my-orgs'),
                                      onTap: () => refresh(() {
                                        setState(
                                          () => _onlyMyOrgs = !_onlyMyOrgs,
                                        );
                                        _reload();
                                      }),
                                    ),
                                  if (widget.fixedOrganizationId == null)
                                    _chip(
                                      label: l10n.rdvProximityChip,
                                      selected: _proximity,
                                      key: const ValueKey('filter-proximity'),
                                      onTap: () => refresh(() {
                                        if (_proximity) {
                                          setState(() {
                                            _proximity = false;
                                            _items = _items
                                                .map(
                                                  (e) => e.withDistance(null),
                                                )
                                                .toList();
                                          });
                                        } else {
                                          setState(() => _proximity = true);
                                          _reload(requestLocation: true);
                                        }
                                      }),
                                    ),
                                  for (final s in sectorChips)
                                    _chip(
                                      label: s.$2,
                                      selected: _sector == s.$1,
                                      key: ValueKey('sector-${s.$1}'),
                                      onTap: () => refresh(() {
                                        setState(
                                          () => _sector = _sector == s.$1
                                              ? null
                                              : s.$1,
                                        );
                                        _reload();
                                      }),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          key: const ValueKey('reset-explorer-filters'),
                          onPressed: () => refresh(_resetSecondaryFilters),
                          child: Text(l10n.explorerResetFilters),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      if (mounted) setState(() {});
    });
  }

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    Key? key,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      key: key,
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: selected
            ? scheme.primary.withValues(alpha: 0.13)
            : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(TondeRadius.pill),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(TondeRadius.pill),
          child: Container(
            constraints: const BoxConstraints(minHeight: 34),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(TondeRadius.pill),
              border: Border.all(
                color: selected
                    ? Colors.transparent
                    : scheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? scheme.primary : scheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Interrupteur segmenté « Par institution » / « Par service ».
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({
    required this.byInstitution,
    required this.onChanged,
    required this.institutionLabel,
    required this.serviceLabel,
  });

  final bool byInstitution;
  final ValueChanged<bool> onChanged;
  final String institutionLabel;
  final String serviceLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(TondeRadius.lg),
      ),
      child: Row(
        children: [
          Expanded(
            child: _segment(
              key: const ValueKey('view-mode-institutions'),
              label: institutionLabel,
              icon: CupertinoIcons.building_2_fill,
              active: byInstitution,
              onTap: () => onChanged(true),
            ),
          ),
          Expanded(
            child: _segment(
              key: const ValueKey('view-mode-services'),
              label: serviceLabel,
              icon: CupertinoIcons.square_grid_2x2,
              active: !byInstitution,
              onTap: () => onChanged(false),
            ),
          ),
        ],
      ),
    );
  }

  Widget _segment({
    required Key key,
    required String label,
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Builder(
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        final fg = active ? scheme.primary : scheme.onSurfaceVariant;
        return Material(
          color: active ? scheme.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(TondeRadius.md),
          child: InkWell(
            key: key,
            onTap: onTap,
            borderRadius: BorderRadius.circular(TondeRadius.md),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Regroupement des lignes de l'explorateur pour une même institution.
class _InstitutionGroup {
  _InstitutionGroup({required this.orgId, required this.items});

  final String orgId;
  final List<SlotExplorerItem> items;

  String get orgName => items.first.organizationName;
  String get sector => items.first.sector;

  /// Ligne représentative de la carte : on privilégie un service qui a encore
  /// des créneaux cette semaine pour proposer un prochain créneau utile.
  SlotExplorerItem get representative =>
      items.firstWhere((e) => e.hasOpenWeek, orElse: () => items.first);

  /// Services uniques (dédoublonnés entre agences) pour l'aperçu.
  List<SlotExplorerItem> get uniqueServices {
    final seen = <String>{};
    final result = <SlotExplorerItem>[];
    for (final item in items) {
      if (seen.add(item.serviceId)) result.add(item);
    }
    return result;
  }

  bool get hasAnyOpenWeek => items.any((e) => e.hasOpenWeek);
}

/// Carte « vitrine » d'une institution dans l'onglet Créneaux.
class _InstitutionCard extends StatelessWidget {
  const _InstitutionCard({
    super.key,
    required this.group,
    required this.alertSubscribed,
    required this.onOpenSlots,
    required this.onVisitOrganization,
    required this.onOpenService,
    required this.onSubscribeAlert,
  });

  final _InstitutionGroup group;
  final bool alertSubscribed;
  final VoidCallback onOpenSlots;
  final VoidCallback onVisitOrganization;
  final ValueChanged<SlotExplorerItem> onOpenService;
  final VoidCallback onSubscribeAlert;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context);
    final rep = group.representative;
    final services = group.uniqueServices;
    final preview = services.take(3).toList(growable: false);
    final extraCount = services.length - preview.length;

    final city = rep.city?.trim();
    final subtitle = <String>[
      if (city != null && city.isNotEmpty) city else rep.branchName,
      if (rep.distanceKm != null) '${rep.distanceKm!.toStringAsFixed(1)} km',
    ].where((s) => s.trim().isNotEmpty).join(' · ');

    return RdvCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OrganizationLogo(
                name: group.orgName,
                logoUrl: rep.logoUrl,
                type: OrganizationType.fromSector(group.sector),
                size: 48,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.orgName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    AgencyOpeningBadge(agency: rep.toAgency()),
                  ],
                ),
              ),
            ],
          ),
          if (rep.organizationDescription != null &&
              rep.organizationDescription!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              rep.organizationDescription!.trim(),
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
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final item in preview)
                _ServicePreviewChip(
                  item: item,
                  onTap: () => onOpenService(item),
                ),
              if (extraCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(TondeRadius.md),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Text(
                    l10n.moreServicesCount(extraCount),
                    style: text.labelSmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(TondeRadius.md),
            ),
            child: Row(
              children: [
                Icon(CupertinoIcons.calendar, size: 20, color: scheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.nextSlotShortLabel,
                        style: text.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        nextSlotLabelFor(rep, l10n, locale),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  key: ValueKey('institution-slots-${group.orgId}'),
                  onPressed: onOpenSlots,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(TondeRadius.md),
                    ),
                  ),
                  child: Text(
                    l10n.serviceChooseSlotCta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  key: ValueKey('visit-org-${group.orgId}'),
                  onPressed: onVisitOrganization,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(TondeRadius.md),
                    ),
                  ),
                  child: Text(
                    l10n.institutionViewCta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (!group.hasAnyOpenWeek) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: ValueKey('alert-org-${group.orgId}'),
                onPressed: alertSubscribed ? null : onSubscribeAlert,
                icon: Icon(
                  alertSubscribed
                      ? CupertinoIcons.checkmark_circle
                      : CupertinoIcons.bell,
                  size: 16,
                ),
                label: Text(
                  l10n.rdvNotifyIfSlotOpens,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ServicePreviewChip extends StatelessWidget {
  const _ServicePreviewChip({required this.item, required this.onTap});

  final SlotExplorerItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final docs = parseRequiredDocuments(item.requirements);
    return Tooltip(
      message: docs.isEmpty
          ? item.serviceName
          : '${item.serviceName} — ${docs.length}',
      child: Material(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(TondeRadius.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(TondeRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  serviceIconFor(item.serviceName),
                  size: 15,
                  color: scheme.primary,
                ),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 132),
                  child: Text(
                    item.serviceName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (docs.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.doc_text,
                          size: 10,
                          color: TondeColors.openForeground(scheme.brightness),
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${docs.length}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: TondeColors.openForeground(
                              scheme.brightness,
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
    );
  }
}

class _ExplorerCard extends StatelessWidget {
  const _ExplorerCard({
    super.key,
    required this.item,
    required this.alertSubscribed,
    required this.onOpen,
    required this.onSubscribeAlert,
  });

  final SlotExplorerItem item;
  final bool alertSubscribed;
  final VoidCallback onOpen;
  final VoidCallback onSubscribeAlert;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context);
    final open = item.hasOpenWeek;
    final docs = parseRequiredDocuments(item.requirements);

    final badgeColor = open ? scheme.primary : scheme.error;
    final badgeLabel = open ? l10n.rdvBadgeOpen : l10n.rdvBadgeFullWeek;

    return RdvCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OrganizationLogo(
                name: item.organizationName,
                logoUrl: item.logoUrl,
                type: OrganizationType.fromSector(item.sector),
                size: 40,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.organizationName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.serviceName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (item.branchName.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.branchName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(TondeRadius.pill),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    color: badgeColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          if (docs.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  CupertinoIcons.doc_text,
                  size: 14,
                  color: TondeColors.openForeground(scheme.brightness),
                ),
                const SizedBox(width: 5),
                Text(
                  l10n.serviceDocsCount(docs.length),
                  style: text.labelSmall?.copyWith(
                    color: TondeColors.openForeground(scheme.brightness),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                open
                    ? CupertinoIcons.clock
                    : CupertinoIcons.calendar_badge_minus,
                size: 16,
                color: open ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  nextSlotLabelFor(item, l10n, locale),
                  style: text.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: open ? scheme.onSurface : scheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (item.distanceKm != null)
                Text(
                  '${item.distanceKm!.toStringAsFixed(1)} km',
                  style: text.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonal(
                  key: ValueKey('open-slots-${item.serviceId}'),
                  onPressed: onOpen,
                  child: Text(
                    l10n.rdvSeeSlotsCta,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
          if (!item.hasOpenWeek || alertSubscribed) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: ValueKey('alert-${item.serviceId}'),
                onPressed: alertSubscribed ? null : onSubscribeAlert,
                icon: Icon(
                  alertSubscribed
                      ? CupertinoIcons.checkmark_circle
                      : CupertinoIcons.bell,
                  size: 16,
                ),
                label: Text(
                  l10n.rdvNotifyIfSlotOpens,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String nextSlotLabelFor(
  SlotExplorerItem item,
  AppLocalizations l10n,
  Locale locale,
) {
  final next = item.nextAvailable;
  if (next == null || next.date.isEmpty) return l10n.rdvNoSlotsThisWeek;
  final parts = next.date.split('-');
  if (parts.length != 3) return next.date;
  final day = DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final tomorrow = today.add(const Duration(days: 1));
  if (day == today) {
    if (item.todayCount > 1) return l10n.rdvSlotsTodayCount(item.todayCount);
    return l10n.rdvFreeTodayAt(next.startTime);
  }
  if (day == tomorrow) return l10n.rdvFreeTomorrowAt(next.startTime);
  return l10n.rdvFreeOnDateAt(RdvFormats.dayShort(day, locale), next.startTime);
}
