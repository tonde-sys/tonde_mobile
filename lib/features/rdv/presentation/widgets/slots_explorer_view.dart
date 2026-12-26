import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/features/organizations/presentation/controllers/organizations_controller.dart';
import 'package:tonde/features/rdv/data/location_service.dart';
import 'package:tonde/features/rdv/data/slot_explorer_service_provider.dart';
import 'package:tonde/features/rdv/domain/entities/slot_explorer_item.dart';
import 'package:tonde/features/rdv/presentation/pages/service_slot_selector_page.dart';
import 'package:tonde/features/rdv/presentation/rdv_error_message.dart';
import 'package:tonde/features/rdv/presentation/widgets/rdv_ui.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Explorateur groupé des créneaux publiés — Parcours B1 (« Créneaux ») et
/// variante B2 quand [fixedOrganizationId] est fourni (fiche institution).
///
/// - Recherche par nom d'institution ou de service (debounce 350 ms).
/// - Puces de période : Aujourd'hui, Demain, Cette semaine (re-tap → tout).
/// - Puces « Mes organisations », « À proximité » (GPS réel avec repli gracieux)
///   et secteur (Banque, Santé, Université).
/// - Cartes avec prochain créneau libre et badge « Créneaux ouverts » /
///   « Complet cette semaine », ouverture du sélecteur de créneaux et alerte
///   « Me prévenir si un créneau se libère ».
class SlotsExplorerView extends ConsumerStatefulWidget {
  const SlotsExplorerView({
    super.key,
    this.fixedOrganizationId,
    this.fixedOrganizationName,
    this.scrollPadding = const EdgeInsets.fromLTRB(0, 8, 0, 96),
  });

  final String? fixedOrganizationId;
  final String? fixedOrganizationName;
  final EdgeInsets scrollPadding;

  @override
  ConsumerState<SlotsExplorerView> createState() => _SlotsExplorerViewState();
}

class _SlotsExplorerViewState extends ConsumerState<SlotsExplorerView> {
  late final TextEditingController _searchController;
  Timer? _debounce;
  String _query = '';
  String _window = 'all';
  String? _sector;
  bool _onlyMyOrgs = false;
  bool _proximity = false;
  bool _loading = true;
  String? _error;
  List<SlotExplorerItem> _items = const <SlotExplorerItem>[];
  final Set<String> _subscribedServices = <String>{};
  int _epoch = 0;

  @override
  void initState() {
    super.initState();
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

  Future<void> _subscribeAlert(SlotExplorerItem item) async {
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
      if (alert.active) {
        setState(() => _subscribedServices.add(item.serviceId));
      }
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final sectorChips = <(String, String)>[
      ('bank', l10n.organizationTypeBank),
      ('hospital', l10n.organizationTypeHealth),
      ('university', l10n.rdvChipSectorUniversity),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              TextField(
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
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(TondeRadius.md),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _chip(
                      label: l10n.rdvToday,
                      selected: _window == 'today',
                      key: const ValueKey('window-today'),
                      onTap: () => _toggleWindow('today'),
                    ),
                    const SizedBox(width: 6),
                    _chip(
                      label: l10n.rdvTomorrow,
                      selected: _window == 'tomorrow',
                      key: const ValueKey('window-tomorrow'),
                      onTap: () => _toggleWindow('tomorrow'),
                    ),
                    const SizedBox(width: 6),
                    _chip(
                      label: l10n.rdvChipThisWeek,
                      selected: _window == 'week',
                      key: const ValueKey('window-week'),
                      onTap: () => _toggleWindow('week'),
                    ),
                    if (widget.fixedOrganizationId == null) ...[
                      const SizedBox(width: 6),
                      _chip(
                        label: l10n.myOrganizations,
                        selected: _onlyMyOrgs,
                        key: const ValueKey('filter-my-orgs'),
                        onTap: () {
                          setState(() => _onlyMyOrgs = !_onlyMyOrgs);
                          _reload();
                        },
                      ),
                    ],
                    if (widget.fixedOrganizationId == null) ...[
                      const SizedBox(width: 6),
                      _chip(
                        label: l10n.rdvProximityChip,
                        selected: _proximity,
                        key: const ValueKey('filter-proximity'),
                        onTap: () {
                          if (_proximity) {
                            setState(() {
                              _proximity = false;
                              _items = _items
                                  .map((e) => e.withDistance(null))
                                  .toList();
                            });
                          } else {
                            setState(() => _proximity = true);
                            _reload(requestLocation: true);
                          }
                        },
                      ),
                    ],
                    for (final s in sectorChips) ...[
                      const SizedBox(width: 6),
                      _chip(
                        label: s.$2,
                        selected: _sector == s.$1,
                        key: ValueKey('sector-${s.$1}'),
                        onTap: () {
                          setState(
                            () => _sector = _sector == s.$1 ? null : s.$1,
                          );
                          _reload();
                        },
                      ),
                    ],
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
    if (_items.isEmpty) {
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
            l10n.rdvExplorerEmpty,
            textAlign: TextAlign.center,
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: widget.scrollPadding.copyWith(left: 16, right: 16, top: 12),
      itemCount: _items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _ExplorerCard(
        key: ValueKey('explorer-item-${_items[index].serviceId}'),
        item: _items[index],
        alertSubscribed: _subscribedServices.contains(_items[index].serviceId),
        onOpen: () => _openService(_items[index]),
        onSubscribeAlert: () => _subscribeAlert(_items[index]),
      ),
    );
  }

  void _toggleWindow(String value) {
    setState(() => _window = _window == value ? 'all' : value);
    _reload();
  }

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    Key? key,
  }) {
    return FilterChip(
      key: key,
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 4),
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

    final badgeColor = open ? scheme.primary : scheme.error;
    final badgeLabel = open ? l10n.rdvBadgeOpen : l10n.rdvBadgeFullWeek;

    return RdvCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                    const SizedBox(height: 4),
                    Text(
                      '${item.branchName} · ${item.serviceName}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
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
                  _nextSlotLabel(l10n, locale),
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
      ),
    );
  }

  String _nextSlotLabel(AppLocalizations l10n, Locale locale) {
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
    return l10n.rdvFreeOnDateAt(
      RdvFormats.dayShort(day, locale),
      next.startTime,
    );
  }
}
