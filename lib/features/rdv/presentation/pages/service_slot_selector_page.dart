import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/features/rdv/domain/entities/slot_explorer_item.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/rdv/data/slot_explorer_service_provider.dart';
import 'package:tonde/features/rdv/data/slot_service_provider.dart';
import 'package:tonde/features/rdv/domain/entities/slot.dart';
import 'package:tonde/features/rdv/presentation/rdv_error_message.dart';
import 'package:tonde/features/rdv/presentation/widgets/rdv_ui.dart';
import 'package:tonde/features/rdv/presentation/widgets/slot_day_picker.dart';
import 'package:tonde/features/tickets/presentation/pages/ticket_page.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';
import 'new_booking_page.dart';

/// Sélecteur de créneaux d'un service (ouvert depuis une carte de l'explorateur
/// B1, une institution en variante B2 ou un service).
///
/// Affiche le contexte complet (agence / service / date, durée et prérequis),
/// les créneaux réservables et les boutons d'alternative quand tout est complet.
/// Choisir un créneau ouvre le Parcours A directement à l'étape 2 (date/heure).
class ServiceSlotSelectorPage extends ConsumerStatefulWidget {
  const ServiceSlotSelectorPage({
    super.key,
    required this.organizationId,
    required this.organizationName,
    required this.branchId,
    required this.branchName,
    required this.serviceId,
    required this.serviceName,
    this.requirements,
    this.avgDurationMinutes,
  });

  factory ServiceSlotSelectorPage.fromItem(SlotExplorerItem item) {
    return ServiceSlotSelectorPage(
      organizationId: item.orgId,
      organizationName: item.organizationName,
      branchId: item.branchId,
      branchName: item.branchName,
      serviceId: item.serviceId,
      serviceName: item.serviceName,
      requirements: item.requirements,
      avgDurationMinutes: item.avgDurationMinutes,
    );
  }

  final String organizationId;
  final String organizationName;
  final String branchId;
  final String branchName;
  final String serviceId;
  final String serviceName;
  final String? requirements;
  final int? avgDurationMinutes;

  @override
  ConsumerState<ServiceSlotSelectorPage> createState() =>
      _ServiceSlotSelectorPageState();
}

class _ServiceSlotSelectorPageState
    extends ConsumerState<ServiceSlotSelectorPage> {
  late DateTime _selectedDate;
  Set<DateTime> _availableDates = const <DateTime>{};
  bool _availabilityUnknown = true;
  List<Slot> _slots = const <Slot>[];
  bool _loading = true;
  String? _error;
  DateTime? _updatedAt;
  String? _selectedSlotId;
  bool _alertSubscribed = false;
  bool _subscribingAlert = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    final svc = ref.read(slotServiceProvider);
    Set<DateTime> dates = <DateTime>{};
    var unknown = false;
    try {
      for (var i = 0; i < 2; i++) {
        final m = DateTime(_selectedDate.year, _selectedDate.month + i);
        final d = await svc.availableDates(
          organizationId: widget.organizationId,
          agencyId: widget.branchId,
          serviceId: widget.serviceId,
          month: m,
        );
        if (d == null) {
          unknown = true;
        } else {
          dates.addAll(d);
        }
      }
    } on Object {
      unknown = true;
    }
    if (!mounted) return;
    setState(() {
      _availableDates = dates;
      _availabilityUnknown = unknown;
    });
    await _loadDay(_selectedDate, autoAdvanceToOpenDay: true);
  }

  Future<void> _loadDay(
    DateTime day, {
    bool autoAdvanceToOpenDay = false,
  }) async {
    setState(() {
      _loading = true;
      _error = null;
      _selectedDate = DateTime(day.year, day.month, day.day);
      _selectedSlotId = null;
    });
    try {
      final slots = await ref
          .read(slotServiceProvider)
          .availableSlots(
            organizationId: widget.organizationId,
            agencyId: widget.branchId,
            serviceId: widget.serviceId,
            date: day,
          );
      if (!mounted) return;
      // Si aujourd'hui n'a aucun créneau ouvert, proposer automatiquement le
      // premier jour proche qui en a un (jusqu'à 7 jours).
      final nowDay = DateTime(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day,
      );
      final isTodayOrPast = !_selectedDate.isAfter(nowDay);
      if (autoAdvanceToOpenDay &&
          isTodayOrPast &&
          !slots.any((s) => s.available)) {
        for (var offset = 1; offset <= 7; offset++) {
          final next = day.add(Duration(days: offset));
          final nextSlots = await ref
              .read(slotServiceProvider)
              .availableSlots(
                organizationId: widget.organizationId,
                agencyId: widget.branchId,
                serviceId: widget.serviceId,
                date: next,
              );
          if (!mounted) return;
          if (nextSlots.any((s) => s.available)) {
            setState(() {
              _selectedDate = next;
              _slots = nextSlots;
              _updatedAt = DateTime.now();
              _loading = false;
            });
            return;
          }
        }
      }
      setState(() {
        _slots = slots;
        _updatedAt = DateTime.now();
        _loading = false;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = rdvErrorMessage(AppLocalizations.of(context), e);
      });
    }
  }

  Future<void> _subscribeAlert() async {
    if (_subscribingAlert || _alertSubscribed) return;
    setState(() => _subscribingAlert = true);
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final alert = await ref
          .read(slotExplorerServiceProvider)
          .subscribeAlert(
            organizationId: widget.organizationId,
            serviceId: widget.serviceId,
            branchId: widget.branchId,
          );
      if (!mounted) return;
      setState(() => _alertSubscribed = alert.active);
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
    } finally {
      if (mounted) setState(() => _subscribingAlert = false);
    }
  }

  void _takeOnSiteTicket() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TicketPage(
          organizationId: widget.organizationId,
          agencyId: widget.branchId,
          serviceId: widget.serviceId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.rdvSlotSelectorTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RdvCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.organizationName,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${widget.branchName} · ${widget.serviceName}',
                      style: text.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (widget.avgDurationMinutes != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${l10n.rdvAvgDurationLabel} : ${widget.avgDurationMinutes} min',
                        style: text.bodySmall,
                      ),
                    ],
                    if (widget.requirements != null &&
                        widget.requirements!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${l10n.rdvRequirementsLabel} : ${widget.requirements}',
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SlotDayPicker(
                selectedDate: _selectedDate,
                availableDates: _availableDates,
                availabilityUnknown: _availabilityUnknown,
                slots: _slots,
                isLoading: _loading,
                error: _error,
                updatedAt: _updatedAt,
                selectedSlotId: _selectedSlotId,
                alertSubscribed: _alertSubscribed,
                onRetry: () => _loadDay(_selectedDate),
                onDateSelected: (d) => _loadDay(d),
                onSlotSelected: (s) => setState(() => _selectedSlotId = s.id),
                onTakeOnSiteTicket: _takeOnSiteTicket,
                onSubscribeAlert: _subscribeAlert,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            onPressed: _selectedSlotId == null
                ? null
                : () {
                    final slot = _slots
                        .where((s) => s.id == _selectedSlotId)
                        .firstOrNull;
                    if (slot == null) return;
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => NewBookingPage(
                          organizationId: widget.organizationId,
                          agencyId: widget.branchId,
                          serviceId: widget.serviceId,
                          initialSlot: slot,
                          initialService: AgencyService(
                            id: widget.serviceId,
                            name: widget.serviceName,
                            waitingCount: 0,
                            avgDurationMinutes: widget.avgDurationMinutes,
                            requirements: widget.requirements,
                          ),
                        ),
                      ),
                    );
                  },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(l10n.rdvContinue),
            ),
          ),
        ),
      ),
    );
  }
}
