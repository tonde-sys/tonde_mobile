import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/app/theme/tonde_motion.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/skeleton.dart';
import 'package:tonde/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tonde/features/dashboard/presentation/controllers/dashboard_tab_provider.dart';
import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/organizations/domain/entities/organization.dart';
import 'package:tonde/features/organizations/presentation/controllers/organizations_controller.dart';
import 'package:tonde/features/rdv/data/rdv_device_actions.dart';
import 'package:tonde/features/rdv/data/slot_explorer_service_provider.dart';
import 'package:tonde/features/rdv/domain/booking_service.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/domain/entities/slot.dart';
import 'package:tonde/features/rdv/presentation/controllers/booking_controller.dart';
import 'package:tonde/features/rdv/presentation/controllers/booking_flow_controller.dart';
import 'package:tonde/features/rdv/presentation/controllers/rdv_tab_mode_provider.dart';
import 'package:tonde/features/rdv/presentation/rdv_error_message.dart';
import 'package:tonde/features/rdv/presentation/widgets/rdv_ui.dart';
import 'package:tonde/features/rdv/presentation/widgets/slot_day_picker.dart';
import 'package:tonde/features/tickets/presentation/pages/ticket_page.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Parcours A en 4 étapes pour « Prendre un RDV » :
///
/// 1. Institution → agence → service (durée moyenne et prérequis affichés avant l'heure) ;
/// 2. Bandeau horizontal de dates + grille Matin / Après-midi (capacité restante,
///    « mis à jour il y a … », repli cache hors ligne) ;
/// 3. Nom / téléphone préremplis, notes optionnelles, récapitulatif, re-vérification serveur ;
/// 4. Carte « RDV confirmé » (QR, code de référence, rappel) avec ajout direct au
///    calendrier, « Voir mes RDV » et « Partager / Exporter le reçu ».
///
/// Si [initialSlot] est fourni (depuis l'explorateur B1 ou un sélecteur), le parcours
/// démarre directement à l'étape 2 (date et créneau).
class NewBookingPage extends ConsumerStatefulWidget {
  const NewBookingPage({
    super.key,
    this.organizationId,
    this.agencyId,
    this.serviceId,
    this.initialSlot,
    this.initialService,
  });

  final String? organizationId;
  final String? agencyId;
  final String? serviceId;
  final Slot? initialSlot;
  final AgencyService? initialService;

  @override
  ConsumerState<NewBookingPage> createState() => _NewBookingPageState();
}

class _NewBookingPageState extends ConsumerState<NewBookingPage> {
  int _step = 0;
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _notesController;
  String? _stepError;
  bool _bootstrapping = false;
  String? _bootstrappedOrgId;
  bool _alertSubscribed = false;
  bool _changingOrg = false;
  Booking? _confirmedBooking;
  bool _contactPrefilled = false;

  BookingFlowController get _controller =>
      ref.read(bookingFlowControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _notesController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    if (_bootstrapping) return;
    _prefillContact();
    final user = ref.read(authControllerProvider).value;
    final orgId = widget.organizationId ?? user?.organization;
    if (orgId == null || _bootstrappedOrgId == orgId) return;

    _bootstrapping = true;
    _bootstrappedOrgId = orgId;
    try {
      await _bootstrapForOrg(orgId);
    } finally {
      _bootstrapping = false;
    }
  }

  Future<void> _bootstrapForOrg(String orgId) async {
    await _controller.initForOrganization(
      orgId,
      service: widget.initialService,
    );
    if (!mounted) return;

    if (widget.agencyId != null) {
      final agencies = ref.read(bookingFlowControllerProvider).agencies;
      final match = agencies.where((a) => a.id == widget.agencyId).firstOrNull;
      if (match != null) await _controller.selectAgency(match);
    }
    if (!mounted) return;

    final sid = widget.serviceId ?? widget.initialService?.id;
    if (sid != null) {
      final services = ref.read(bookingFlowControllerProvider).services;
      final svc =
          services.where((s) => s.id == sid).firstOrNull ??
          (widget.initialService?.id == sid ? widget.initialService : null);
      if (svc != null) {
        _controller.selectService(svc);
        await _enterSlotStep(initialSlot: widget.initialSlot);
      }
    }
  }

  void _prefillContact() {
    if (_contactPrefilled) return;
    final user = ref.read(authControllerProvider).value;
    if (user != null) {
      if (_nameController.text.isEmpty) {
        _nameController.text = user.name;
      }
      if (_phoneController.text.isEmpty && user.phone != null) {
        _phoneController.text = user.phone!;
      }
      _contactPrefilled = true;
      unawaited(_restoreDraft());
    }
  }

  Future<void> _restoreDraft() async {
    try {
      final draft = await _controller.loadDraft();
      if (!mounted || draft == null) return;
      final name = draft['name'] as String?;
      final phone = draft['phone'] as String?;
      final notes = draft['notes'] as String?;
      if (name != null && name.isNotEmpty) {
        _nameController.text = name;
      }
      if (phone != null && phone.isNotEmpty) {
        _phoneController.text = phone;
      }
      if (notes != null && notes.isNotEmpty) {
        _notesController.text = notes;
      }
    } on Object {
      // Brouillon facultatif.
    }
  }

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> _enterSlotStep({Slot? initialSlot}) async {
    unawaited(_controller.loadAvailableDatesWindow());
    if (initialSlot != null && initialSlot.startDateTime != null) {
      final dt = initialSlot.startDateTime!.toLocal();
      final day = DateTime(dt.year, dt.month, dt.day);
      setState(() {
        _step = 1;
        _stepError = null;
      });
      await _controller.selectDate(day);
      if (mounted) _controller.selectSlot(initialSlot);
      return;
    }
    final current = ref.read(bookingFlowControllerProvider).selectedDate;
    setState(() {
      _step = 1;
      _stepError = null;
    });
    await _controller.selectDate(current ?? _today);
  }

  Future<void> _confirmBooking() async {
    final flow = ref.read(bookingFlowControllerProvider);
    final slot = flow.selectedSlot;
    final agency = flow.selectedAgency;
    final service = flow.selectedService;
    final orgId = flow.organizationId;
    final l10n = AppLocalizations.of(context);
    if (slot == null || agency == null || service == null || orgId == null) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final orgs = ref.read(organizationsProvider).value ?? const [];
    final orgName = _orgNameFor(orgs, orgId);

    // Garde-fou hors-ligne : brouillon local et notes persistés avant l'envoi.
    await _controller.saveDraft(
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      notes: _notesController.text.trim(),
    );

    var slotToBook = slot;
    try {
      final fresh = await _controller.verifySlotAvailability(slot);
      if (fresh.available && fresh.status == SlotStatus.open) {
        slotToBook = fresh;
      } else if (!flow.slotsFromCache) {
        // Le créneau a été pris entre-temps : on revient à l'étape 2.
        await _controller.selectDate(flow.selectedDate ?? _today);
        if (!mounted) return;
        setState(() {
          _step = 1;
          _stepError = l10n.rdvErrSlotFull;
        });
        return;
      }
    } on Object {
      // Hors ligne au moment de la re-vérification : `book` tente la réservation
      // idempotente et le serveur reste l'autorité finale.
    }

    if (!mounted) return;
    try {
      final booking = await _controller.book(
        slotToBook,
        customerName: _nameController.text.trim().isEmpty
            ? null
            : _nameController.text.trim(),
        customerPhone: _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _confirmedBooking = _enrichBooking(
          booking,
          slot: slotToBook,
          orgName: orgName,
          agency: agency,
          service: service,
        );
        _step = 3;
        _stepError = null;
      });
    } on BookingConflictException catch (e) {
      if (!mounted) return;
      final message = rdvErrorMessage(l10n, e);
      await _controller.selectDate(flow.selectedDate ?? _today);
      if (!mounted) return;
      setState(() {
        _step = 1;
        _stepError = message;
      });
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _stepError = rdvErrorMessage(l10n, e));
      messenger.showSnackBar(SnackBar(content: Text(_stepError!)));
    }
  }

  Booking _enrichBooking(
    Booking booking, {
    required Slot slot,
    required String? orgName,
    required Agency agency,
    required AgencyService service,
  }) {
    final start = booking.slotStartAt != null
        ? DateTime.tryParse(booking.slotStartAt!) ?? slot.startDateTime
        : slot.startDateTime;
    final end = start?.add(Duration(minutes: slot.durationMinutes));
    return Booking(
      id: booking.id,
      organizationId: booking.organizationId,
      agencyId: booking.agencyId,
      serviceId: booking.serviceId,
      slotId: booking.slotId,
      status: booking.status,
      visitorLabel: booking.visitorLabel ?? _nameController.text.trim(),
      slotStartAt: start?.toIso8601String(),
      slotDurationMinutes: booking.slotDurationMinutes ?? slot.durationMinutes,
      reminderSentAt: booking.reminderSentAt,
      cancelledAt: booking.cancelledAt,
      createdAt: booking.createdAt,
      referenceCode: booking.referenceCode ?? 'RDV-${booking.id}',
      organizationName: booking.organizationName ?? orgName,
      branchName: booking.branchName ?? agency.name,
      serviceName: booking.serviceName ?? service.name,
      branchAddress: booking.branchAddress ?? agency.address,
      branchCity: booking.branchCity ?? agency.city,
      branchLatitude: booking.branchLatitude ?? agency.latitude,
      branchLongitude: booking.branchLongitude ?? agency.longitude,
      slotEndAt: booking.slotEndAt ?? end?.toIso8601String(),
      requirements: booking.requirements ?? service.requirements,
      notes: booking.notes ?? _notesController.text.trim(),
      customerPhone: booking.customerPhone ?? _phoneController.text.trim(),
      linkedTicketId: booking.linkedTicketId,
      origin: booking.origin ?? 'self_service',
    );
  }

  Future<void> _subscribeAlert() async {
    final flow = ref.read(bookingFlowControllerProvider);
    final orgId = flow.organizationId;
    final service = flow.selectedService;
    if (orgId == null || service == null) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final alert = await ref
          .read(slotExplorerServiceProvider)
          .subscribeAlert(
            organizationId: orgId,
            serviceId: service.id,
            branchId: flow.selectedAgency?.id,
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
    }
  }

  void _takeOnSiteTicket() {
    final flow = ref.read(bookingFlowControllerProvider);
    final orgId = flow.organizationId;
    final agency = flow.selectedAgency;
    final service = flow.selectedService;
    if (orgId == null || agency == null || service == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TicketPage(
          organizationId: orgId,
          agencyId: agency.id,
          serviceId: service.id,
        ),
      ),
    );
  }

  void _goBack() {
    if (_step == 0) {
      Navigator.of(context).maybePop();
    } else if (_step == 3) {
      _goToMyRdv();
    } else {
      setState(() {
        _step--;
        _stepError = null;
      });
    }
  }

  void _goToMyRdv() {
    ref.read(rdvTabModeProvider.notifier).select(RdvTabModeNotifier.myRdv);
    ref
        .read(dashboardTabProvider.notifier)
        .select(DashboardTabNotifier.rendezvous);
    unawaited(ref.read(bookingsControllerProvider.notifier).refresh());
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(AppRoutes.home);
    } else {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.listen(authControllerProvider, (_, next) {
      if (next.value != null) unawaited(_bootstrap());
    });

    final flow = ref.watch(bookingFlowControllerProvider);
    _prefillContact();

    final titles = [
      l10n.rdvStep1Title,
      l10n.rdvStep2Title,
      l10n.rdvStep3Title,
      l10n.rdvStep4Title,
    ];

    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final stepLabels = [
      l10n.rdvStepShort1,
      l10n.rdvStepShort2,
      l10n.rdvStepShort3,
      l10n.rdvStepShort4,
    ];

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          tooltip: l10n.rdvBack,
          onPressed: _goBack,
          icon: const Icon(CupertinoIcons.chevron_back),
        ),
        // Taille maîtrisée (18 px) + titleSpacing 0 : « Appointment confirmed »
        // tient en entier à l'étape 4 au lieu de « Appointment confi… ».
        title: Text(
          _step == 3 ? l10n.rdvStep4Title : l10n.rdvNewBookingTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.titleLarge?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(TondeRadius.pill),
              ),
              child: Text(
                '${_step + 1}/4',
                style: text.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: scheme.primary,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _BookingStepper(
                currentStep: _step,
                labels: stepLabels,
                onStepSelected: _step == 3
                    ? null
                    : (index) {
                        if (index < _step) {
                          setState(() {
                            _step = index;
                            _stepError = null;
                          });
                        }
                      },
              ),
              const SizedBox(height: 16),
              // Transition d'entrée douce par étape, sans empilement de deux
              // formulaires dans un Stack (zéro chevauchement pendant l'aller).
              FadeSlideIn(
                key: ValueKey<int>(_step),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      titles[_step],
                      style: text.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 21,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_step == 0) ..._buildStep1(flow, l10n),
                    if (_step == 1) ..._buildStep2(flow, l10n),
                    if (_step == 2) ..._buildStep3(flow, l10n),
                    if (_step == 3) ..._buildStep4(l10n),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(flow, l10n),
    );
  }

  List<Widget> _buildStep1(BookingFlowState flow, AppLocalizations l10n) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final showOrgPicker = flow.organizationId == null || _changingOrg;

    if (showOrgPicker) {
      final orgsAsync = ref.watch(organizationsProvider);
      return [
        Text(
          l10n.rdvChooseInstitutionHint,
          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 14),
        ...orgsAsync.when(
          loading: () => const [
            SkeletonList(count: 3, padding: EdgeInsets.zero, shrinkWrap: true),
          ],
          error: (_, _) => [
            Text(l10n.rdvErrorTitle),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => ref.invalidate(organizationsProvider),
              child: Text(l10n.rdvRetry),
            ),
          ],
          data: (orgs) => [
            for (var i = 0; i < orgs.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: FadeSlideIn(
                  order: i,
                  child: RdvTapCard(
                    onTap: () async {
                      setState(() => _changingOrg = false);
                      await _controller.initForOrganization(orgs[i].id);
                    },
                    child: RdvCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          const RdvIconChip(
                            icon: CupertinoIcons.building_2_fill,
                            size: 42,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              orgs[i].name,
                              style: text.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            CupertinoIcons.chevron_forward,
                            size: 18,
                            color: scheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ];
    }

    if (flow.isLoadingAgencies) {
      return const [
        SkeletonList(count: 3, padding: EdgeInsets.zero, shrinkWrap: true),
      ];
    }

    final orgs = ref.watch(organizationsProvider).value ?? const [];
    final orgName = flow.organizationId != null
        ? _orgNameFor(orgs, flow.organizationId!)
        : null;

    return [
      if (_stepError != null) ...[
        _ErrorBanner(message: _stepError!),
        const SizedBox(height: 12),
      ],
      if (orgName != null && orgName.isNotEmpty) ...[
        RdvCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              const RdvIconChip(icon: CupertinoIcons.building_2_fill, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  orgName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (widget.organizationId == null)
                TextButton(
                  onPressed: () => setState(() => _changingOrg = true),
                  child: Text(l10n.rdvChange),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
      ],
      Text(
        l10n.rdvStepAgency,
        style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 10),
      if (flow.agencies.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(l10n.rdvNoAgency),
        )
      else
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final agency in flow.agencies)
              _AgencyOptionPill(
                agency: agency,
                selected: flow.selectedAgency?.id == agency.id,
                onTap: () => _controller.selectAgency(agency),
              ),
          ],
        ),
      const SizedBox(height: 20),
      if (flow.isLoadingServices)
        const Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: CupertinoActivityIndicator(),
          ),
        )
      else if (flow.selectedAgency != null && flow.services.isEmpty)
        Text(l10n.rdvNoService)
      else ...[
        Text(
          l10n.rdvStepService,
          style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        for (final service in flow.services) ...[
          _ServiceOptionCard(
            service: service,
            selected: flow.selectedService?.id == service.id,
            onTap: () => _controller.selectService(service),
          ),
          const SizedBox(height: 10),
        ],
      ],
    ];
  }

  List<Widget> _buildStep2(BookingFlowState flow, AppLocalizations l10n) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final agency = flow.selectedAgency;
    final service = flow.selectedService;
    final selectedDate = flow.selectedDate ?? _today;
    return [
      if (_stepError != null) ...[
        _ErrorBanner(message: _stepError!),
        const SizedBox(height: 12),
      ],
      if (agency != null || service != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(TondeRadius.lg),
            ),
            child: Row(
              children: [
                const RdvIconChip(
                  icon: CupertinoIcons.location_solid,
                  size: 38,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (service != null)
                        Text(
                          service.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (agency != null)
                        Text(
                          agency.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const ValueKey('booking-edit-context'),
                    onTap: () {
                      setState(() {
                        _step = 0;
                        _stepError = null;
                      });
                    },
                    borderRadius: BorderRadius.circular(TondeRadius.md),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.pencil,
                            size: 15,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            l10n.rdvChange,
                            style: TextStyle(
                              color: scheme.primary,
                              fontSize: 12.5,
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
        ),
      SlotDayPicker(
        selectedDate: selectedDate,
        availableDates: flow.availableDatesSet,
        slots: flow.slots,
        isLoading: flow.isLoadingSlots,
        error: flow.slots.isEmpty ? flow.error : null,
        updatedAt: flow.slotsUpdatedAt,
        fromCache: flow.slotsFromCache,
        availabilityUnknown: flow.availabilityUnknown,
        selectedSlotId: flow.selectedSlot?.id,
        alertSubscribed: _alertSubscribed,
        onRetry: () => _controller.selectDate(selectedDate),
        onDateSelected: (day) => _controller.selectDate(day),
        onSlotSelected: (slot) => _controller.selectSlot(slot),
        onTakeOnSiteTicket: _takeOnSiteTicket,
        onSubscribeAlert: _subscribeAlert,
      ),
    ];
  }

  List<Widget> _buildStep3(BookingFlowState flow, AppLocalizations l10n) {
    final locale = Localizations.localeOf(context);
    final slot = flow.selectedSlot;
    final service = flow.selectedService;
    final agency = flow.selectedAgency;
    final dateStr = slot?.startDateTime != null
        ? RdvFormats.day(slot!.startDateTime!.toLocal(), locale)
        : RdvFormats.day(flow.selectedDate ?? _today, locale);
    final timeStr =
        slot?.startTime ??
        (slot?.startDateTime != null
            ? RdvFormats.time(slot!.startDateTime!.toLocal(), locale)
            : '');

    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(TondeRadius.md),
      borderSide: BorderSide(
        color: scheme.outlineVariant.withValues(alpha: 0.6),
      ),
    );

    return [
      Text(
        l10n.rdvConfirmSummary,
        style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
      const SizedBox(height: 12),
      RdvCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const RdvIconChip(
                  icon: CupertinoIcons.calendar_circle_fill,
                  size: 42,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    dateStr,
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (timeStr.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(TondeRadius.pill),
                    ),
                    child: Text(
                      timeStr,
                      style: text.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: scheme.primary,
                      ),
                    ),
                  ),
              ],
            ),
            const Divider(height: 22),
            if (service != null)
              RdvInfoLine(label: l10n.rdvSummaryService, value: service.name),
            if (agency != null) ...[
              const SizedBox(height: 8),
              RdvInfoLine(label: l10n.rdvSummaryAgency, value: agency.name),
            ],
          ],
        ),
      ),
      const SizedBox(height: 16),
      RdvCard(
        child: Column(
          children: [
            TextField(
              key: const ValueKey('booking-name-field'),
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: l10n.rdvFullNameLabel,
                prefixIcon: const Icon(CupertinoIcons.person, size: 20),
                filled: true,
                fillColor: scheme.surface,
                border: inputBorder,
                enabledBorder: inputBorder,
                focusedBorder: inputBorder.copyWith(
                  borderSide: BorderSide(color: scheme.primary, width: 1.6),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('booking-phone-field'),
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: l10n.rdvPhoneLabel,
                prefixIcon: const Icon(CupertinoIcons.phone, size: 20),
                filled: true,
                fillColor: scheme.surface,
                border: inputBorder,
                enabledBorder: inputBorder,
                focusedBorder: inputBorder.copyWith(
                  borderSide: BorderSide(color: scheme.primary, width: 1.6),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('booking-notes-field'),
              controller: _notesController,
              maxLines: 2,
              onChanged: _controller.setNotes,
              decoration: InputDecoration(
                labelText: l10n.rdvNotesLabel,
                alignLabelWithHint: true,
                filled: true,
                fillColor: scheme.surface,
                border: inputBorder,
                enabledBorder: inputBorder,
                focusedBorder: inputBorder.copyWith(
                  borderSide: BorderSide(color: scheme.primary, width: 1.6),
                ),
              ),
            ),
          ],
        ),
      ),
      if (_stepError != null) ...[
        const SizedBox(height: 12),
        _ErrorBanner(message: _stepError!),
      ],
    ];
  }

  List<Widget> _buildStep4(AppLocalizations l10n) {
    final scheme = Theme.of(context).colorScheme;
    final booking = _confirmedBooking;
    if (booking == null) return const [SizedBox.shrink()];
    final pending = booking.status == BookingStatus.pending;
    final locale = Localizations.localeOf(context);
    final start = booking.slotStartAt == null
        ? null
        : DateTime.tryParse(booking.slotStartAt!)?.toLocal();
    final dateLabel = start == null ? '—' : RdvFormats.full(start, locale);

    return [
      const SizedBox(height: 8),
      RdvCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            RdvSuccessMark(
              label: pending ? l10n.rdvBookingPendingTitle : l10n.rdvStep4Title,
              body: pending
                  ? l10n.rdvBookingPendingBody
                  : l10n.rdvBookingConfirmedBody,
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(TondeRadius.lg),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: QrImageView(
                data: booking.qrPayload,
                size: 164,
                backgroundColor: Colors.white,
                padding: EdgeInsets.zero,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.rdvReferenceCode,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              booking.referenceCode ?? booking.id,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            const Divider(height: 26),
            RdvInfoLine(
              label: l10n.rdvSummaryService,
              value: booking.serviceName ?? booking.serviceId,
            ),
            if (booking.branchName != null) ...[
              const SizedBox(height: 8),
              RdvInfoLine(
                label: l10n.rdvSummaryAgency,
                value: booking.branchName!,
              ),
            ],
            const SizedBox(height: 8),
            RdvInfoLine(label: l10n.rdvSummaryDate, value: dateLabel),
          ],
        ),
      ),
      const SizedBox(height: 12),
      RdvCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  CupertinoIcons.info_circle,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.rdvArrivalNotice,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  CupertinoIcons.bell,
                  size: 16,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    pending
                        ? l10n.rdvPendingInfoShort
                        : l10n.rdvReminderScheduled,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      FilledButton.icon(
        key: const ValueKey('rdv-add-calendar'),
        onPressed: () async {
          final messenger = ScaffoldMessenger.of(context);
          final ok = await ref.read(calendarAdderProvider).addBooking(booking);
          if (!mounted) return;
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                ok ? l10n.rdvAddedToCalendar : l10n.rdvCalendarAddFailed,
              ),
            ),
          );
        },
        icon: const Icon(CupertinoIcons.calendar_badge_plus),
        label: Text(l10n.rdvAddToCalendar),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        key: const ValueKey('rdv-share-receipt'),
        onPressed: () => ref
            .read(receiptSharerProvider)
            .shareReceipt(
              buildRdvReceiptText(l10n, booking),
              subject: l10n.rdvReceiptTitle,
            ),
        icon: const Icon(CupertinoIcons.share),
        label: Text(l10n.rdvShareReceipt),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        key: const ValueKey('rdv-view-my-rdv'),
        onPressed: _goToMyRdv,
        icon: const Icon(CupertinoIcons.list_bullet),
        label: Text(l10n.rdvViewMyRdv),
      ),
    ];
  }

  Widget? _buildBottomBar(BookingFlowState flow, AppLocalizations l10n) {
    if (_step == 3) return null;
    final scheme = Theme.of(context).colorScheme;
    final buttonStyle = FilledButton.styleFrom(
      minimumSize: const Size(double.infinity, 52),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TondeRadius.lg),
      ),
    );

    final Widget button;
    switch (_step) {
      case 0:
        button = FilledButton(
          style: buttonStyle,
          onPressed: flow.selectedService == null
              ? null
              : () => _enterSlotStep(),
          child: Text(l10n.rdvContinue),
        );
      case 1:
        final canContinue =
            flow.selectedSlot != null && flow.selectedSlot!.available;
        button = FilledButton(
          style: buttonStyle,
          onPressed: canContinue
              ? () {
                  setState(() {
                    _step = 2;
                    _stepError = null;
                  });
                }
              : null,
          child: Text(l10n.rdvContinue),
        );
      default:
        button = FilledButton(
          style: buttonStyle,
          onPressed: flow.isBooking ? null : _confirmBooking,
          child: flow.isBooking
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CupertinoActivityIndicator(),
                )
              : Text(l10n.rdvConfirmBook),
        );
    }

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.45)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: button,
        ),
      ),
    );
  }

  static String? _orgNameFor(List<Organization> orgs, String orgId) {
    for (final o in orgs) {
      if (o.id == orgId) return o.name;
    }
    return null;
  }
}

class _ServiceOptionCard extends StatelessWidget {
  const _ServiceOptionCard({
    required this.service,
    required this.selected,
    required this.onTap,
  });

  final AgencyService service;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hasMeta =
        service.avgDurationMinutes != null ||
        (service.requirements != null && service.requirements!.isNotEmpty);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(TondeRadius.lg),
      child: PressScale(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(TondeRadius.lg),
          child: AnimatedContainer(
            duration: TondeMotion.medium,
            curve: TondeMotion.enter,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected
                  ? scheme.primaryContainer.withValues(alpha: 0.42)
                  : scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(TondeRadius.lg),
              border: Border.all(
                color: selected
                    ? scheme.primary
                    : scheme.outlineVariant.withValues(alpha: 0.45),
                width: selected ? 1.8 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    RdvIconChip(
                      icon: CupertinoIcons.doc_text,
                      size: 40,
                      color: selected
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        service.name,
                        style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    AnimatedContainer(
                      duration: TondeMotion.fast,
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected ? scheme.primary : Colors.transparent,
                        border: Border.all(
                          color: selected
                              ? scheme.primary
                              : scheme.outlineVariant,
                          width: 1.6,
                        ),
                      ),
                      child: selected
                          ? Icon(
                              CupertinoIcons.checkmark_alt,
                              size: 14,
                              color: scheme.onPrimary,
                            )
                          : null,
                    ),
                  ],
                ),
                if (hasMeta) ...[
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.only(left: 52),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (service.avgDurationMinutes != null)
                          Text(
                            '${l10n.rdvAvgDurationLabel} : ${service.avgDurationMinutes} ${l10n.rdvMinutesUnit}',
                            style: text.bodySmall?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        if (service.requirements != null &&
                            service.requirements!.isNotEmpty) ...[
                          if (service.avgDurationMinutes != null)
                            const SizedBox(height: 4),
                          Text(
                            '${l10n.rdvRequirementsLabel} : ${service.requirements}',
                            style: text.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              height: 1.35,
                            ),
                          ),
                        ],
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

class _AgencyOptionPill extends StatelessWidget {
  const _AgencyOptionPill({
    required this.agency,
    required this.selected,
    required this.onTap,
  });

  final Agency agency;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(TondeRadius.pill),
      child: PressScale(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(TondeRadius.pill),
          child: AnimatedContainer(
            duration: TondeMotion.fast,
            curve: TondeMotion.enter,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? scheme.primaryContainer.withValues(alpha: 0.55)
                  : scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(TondeRadius.pill),
              border: Border.all(
                color: selected
                    ? scheme.primary
                    : scheme.outlineVariant.withValues(alpha: 0.6),
                width: selected ? 1.5 : 1,
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selected
                        ? CupertinoIcons.checkmark_circle_fill
                        : CupertinoIcons.location_solid,
                    size: 15,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      agency.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: selected ? scheme.primary : scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Stepper de progression du parcours en 4 étapes : pastilles numérotées qui
/// deviennent une coche une fois franchies, barres de liaison teintées et
/// libellés courts. Les étapes déjà visitées sont touchables pour revenir
/// en arrière sans repasser par le bouton retour.
class _BookingStepper extends StatelessWidget {
  const _BookingStepper({
    required this.currentStep,
    required this.labels,
    this.onStepSelected,
  });

  final int currentStep;
  final List<String> labels;
  final ValueChanged<int>? onStepSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < 4; i++)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onStepSelected != null && i < currentStep
                  ? () => onStepSelected!(i)
                  : null,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: AnimatedContainer(
                          duration: TondeMotion.medium,
                          height: 2.5,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: i == 0
                                ? Colors.transparent
                                : (i <= currentStep
                                      ? scheme.primary
                                      : scheme.outlineVariant.withValues(
                                          alpha: 0.55,
                                        )),
                            borderRadius: BorderRadius.circular(
                              TondeRadius.pill,
                            ),
                          ),
                        ),
                      ),
                      AnimatedContainer(
                        duration: TondeMotion.medium,
                        curve: TondeMotion.enter,
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i <= currentStep
                              ? scheme.primary
                              : scheme.surfaceContainerLow,
                          border: Border.all(
                            color: i <= currentStep
                                ? scheme.primary
                                : scheme.outlineVariant,
                            width: 1.5,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: i < currentStep
                            ? Icon(
                                CupertinoIcons.checkmark_alt,
                                size: 16,
                                color: scheme.onPrimary,
                              )
                            : Text(
                                '${i + 1}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: i == currentStep
                                      ? scheme.onPrimary
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                      ),
                      Expanded(
                        child: AnimatedContainer(
                          duration: TondeMotion.medium,
                          height: 2.5,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: i == 3
                                ? Colors.transparent
                                : (i < currentStep
                                      ? scheme.primary
                                      : scheme.outlineVariant.withValues(
                                          alpha: 0.55,
                                        )),
                            borderRadius: BorderRadius.circular(
                              TondeRadius.pill,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: i == currentStep
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: i == currentStep
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(TondeRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            CupertinoIcons.exclamationmark_circle_fill,
            size: 18,
            color: scheme.onErrorContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: scheme.onErrorContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
