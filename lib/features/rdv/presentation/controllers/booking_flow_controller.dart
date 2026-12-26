/// Contrôleur du flux de réservation visiteur — lot B (RDV & créneaux).
///
/// Orchestre le Parcours A : institution / agence / service (avec prérequis et
/// durée moyenne) → date + créneaux Matin / Après-midi → coordonnées et résumé →
/// confirmation.
///
/// L'organisation cible est `state.organizationId`, qui peut être choisie librement
/// (explorateur, fiche institution, service) même si le profil n'a pas
/// d'`organization` rattachée. À défaut, on retombe sur l'organisation du compte.
///
/// Robustesse hors ligne et rebuilds :
/// - `build()` lit les dépendances via `ref.read` : il ne se réexécute PAS quand
///   l'authentification change, donc l'état du formulaire n'est jamais effacé.
/// - Les créneaux d'un jour consulté et les dates ouvertes sont mis en cache
///   local (`LocalCache` / Hive) ; hors réseau, la grille s'affiche avec son
///   horodatage « mis à jour il y a … » et une re-vérification serveur a lieu à
///   la confirmation.
library;

import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/core/offline/local_cache.dart';
import 'package:tonde/core/offline/local_cache_provider.dart';
import 'package:tonde/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/organizations/domain/repositories/organization_repository.dart';
import 'package:tonde/features/organizations/data/repositories/organization_repository_provider.dart';
import 'package:tonde/features/rdv/data/booking_service_provider.dart';
import 'package:tonde/features/rdv/data/slot_service_provider.dart';
import 'package:tonde/features/rdv/domain/booking_service.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/domain/entities/slot.dart';
import 'package:tonde/features/rdv/domain/slot_service.dart';
import 'package:tonde/features/rdv/presentation/controllers/booking_controller.dart';

const String kBookingDraftCacheKey = 'rdv_booking_draft_v1';

/// État du flux de réservation en cours.
class BookingFlowState {
  const BookingFlowState({
    this.organizationId,
    this.agencies = const <Agency>[],
    this.selectedAgency,
    this.services = const <AgencyService>[],
    this.selectedService,
    this.slots = const <Slot>[],
    this.selectedDate,
    this.selectedSlot,
    this.isLoadingAgencies = false,
    this.isLoadingServices = false,
    this.isLoadingSlots = false,
    this.isBooking = false,
    this.error,
    this.availableDays = const <int>{},
    this.availableDatesSet = const <DateTime>{},
    this.availabilityMonth,
    this.availabilityUnknown = false,
    this.isLoadingAvailability = false,
    this.availabilityError,
    this.notes,
    this.slotsUpdatedAt,
    this.slotsFromCache = false,
  });

  final String? organizationId;
  final List<Agency> agencies;
  final Agency? selectedAgency;
  final List<AgencyService> services;
  final AgencyService? selectedService;
  final List<Slot> slots;
  final DateTime? selectedDate;
  final Slot? selectedSlot;
  final bool isLoadingAgencies;
  final bool isLoadingServices;
  final bool isLoadingSlots;
  final bool isBooking;
  final String? error;

  /// Jours du mois affiché qui ont au moins un créneau (`day` entier).
  final Set<int> availableDays;

  /// Dates complètes des jours ouverts du mois (bandeau horizontal).
  final Set<DateTime> availableDatesSet;
  final DateTime? availabilityMonth;
  final bool availabilityUnknown;
  final bool isLoadingAvailability;
  final String? availabilityError;

  /// Notes / motif optionnel saisi à l'étape 3.
  final String? notes;

  /// Horodatage de fraîcheur des créneaux affichés (« mis à jour il y a … »).
  final DateTime? slotsUpdatedAt;

  /// `true` quand les créneaux affichés proviennent du cache local hors ligne.
  final bool slotsFromCache;

  bool get hasAgency => selectedAgency != null;
  bool get hasService => selectedService != null;

  BookingFlowState copyWith({
    String? organizationId,
    List<Agency>? agencies,
    Agency? selectedAgency,
    bool clearSelectedAgency = false,
    List<AgencyService>? services,
    AgencyService? selectedService,
    bool clearSelectedService = false,
    List<Slot>? slots,
    DateTime? selectedDate,
    bool clearSelectedDate = false,
    Slot? selectedSlot,
    bool clearSelectedSlot = false,
    bool? isLoadingAgencies,
    bool? isLoadingServices,
    bool? isLoadingSlots,
    bool? isBooking,
    String? error,
    bool clearError = false,
    Set<int>? availableDays,
    Set<DateTime>? availableDatesSet,
    DateTime? availabilityMonth,
    bool? availabilityUnknown,
    bool? isLoadingAvailability,
    String? availabilityError,
    bool clearAvailabilityError = false,
    String? notes,
    bool clearNotes = false,
    DateTime? slotsUpdatedAt,
    bool? slotsFromCache,
  }) {
    return BookingFlowState(
      organizationId: organizationId ?? this.organizationId,
      agencies: agencies ?? this.agencies,
      selectedAgency: clearSelectedAgency
          ? null
          : (selectedAgency ?? this.selectedAgency),
      services: services ?? this.services,
      selectedService: clearSelectedService
          ? null
          : (selectedService ?? this.selectedService),
      slots: slots ?? this.slots,
      selectedDate: clearSelectedDate
          ? null
          : (selectedDate ?? this.selectedDate),
      selectedSlot: clearSelectedSlot
          ? null
          : (selectedSlot ?? this.selectedSlot),
      isLoadingAgencies: isLoadingAgencies ?? this.isLoadingAgencies,
      isLoadingServices: isLoadingServices ?? this.isLoadingServices,
      isLoadingSlots: isLoadingSlots ?? this.isLoadingSlots,
      isBooking: isBooking ?? this.isBooking,
      error: clearError ? null : (error ?? this.error),
      availableDays: availableDays ?? this.availableDays,
      availableDatesSet: availableDatesSet ?? this.availableDatesSet,
      availabilityMonth: availabilityMonth ?? this.availabilityMonth,
      availabilityUnknown: availabilityUnknown ?? this.availabilityUnknown,
      isLoadingAvailability:
          isLoadingAvailability ?? this.isLoadingAvailability,
      availabilityError: clearAvailabilityError
          ? null
          : (availabilityError ?? this.availabilityError),
      notes: clearNotes ? null : (notes ?? this.notes),
      slotsUpdatedAt: slotsUpdatedAt ?? this.slotsUpdatedAt,
      slotsFromCache: slotsFromCache ?? this.slotsFromCache,
    );
  }
}

final bookingFlowControllerProvider =
    NotifierProvider<BookingFlowController, BookingFlowState>(
      BookingFlowController.new,
    );

class BookingFlowController extends Notifier<BookingFlowState> {
  static final Random _rng = Random();

  late OrganizationRepository _orgRepo;
  late SlotService _slotService;
  late BookingService _bookingService;
  late LocalCache _cache;
  String? _clientActionId;
  String? _clientActionSlotId;

  @override
  BookingFlowState build() {
    // `ref.read` : aucun rebuild sur changement de l'authentification → l'état
    // saisi par l'utilisateur (étape, brouillon, créneau choisi) survit.
    _orgRepo = ref.read(organizationRepositoryProvider);
    _slotService = ref.read(slotServiceProvider);
    _bookingService = ref.read(bookingServiceProvider);
    _cache = ref.read(localCacheProvider);
    return const BookingFlowState();
  }

  Future<String?> _currentOrgId() async {
    if (state.organizationId != null && state.organizationId!.isNotEmpty) {
      return state.organizationId;
    }
    final user = await ref.read(authServiceProvider).currentUser();
    return user?.organization;
  }

  /// Prépare le flux pour une institution donnée (et éventuellement une agence
  /// et un service pré-sélectionnés — variante B2 ou carte service).
  Future<void> initForOrganization(
    String organizationId, {
    Agency? agency,
    AgencyService? service,
  }) async {
    _resetFlowSelection(clearOrganization: false);
    state = state.copyWith(
      organizationId: organizationId,
      isLoadingAgencies: true,
      clearError: true,
    );
    try {
      final agencies = await _orgRepo.fetchAgencies(organizationId);
      final targetAgency =
          agency ?? (agencies.isNotEmpty ? agencies.first : null);
      if (targetAgency == null) {
        state = state.copyWith(agencies: agencies, isLoadingAgencies: false);
        return;
      }
      final chosen =
          agencies.where((a) => a.id == targetAgency.id).firstOrNull ??
          targetAgency;
      state = state.copyWith(
        agencies: agencies,
        selectedAgency: chosen,
        isLoadingAgencies: false,
      );
      await _loadServicesFor(chosen, organizationId);
      if (service != null) {
        final match =
            state.services.where((s) => s.id == service.id).firstOrNull ??
            service;
        selectService(match);
      }
    } on Object catch (e) {
      state = state.copyWith(isLoadingAgencies: false, error: e.toString());
    }
  }

  /// Charge la liste des agences d'une organisation (celle passée, celle du flux
  /// ou celle du compte, dans cet ordre).
  Future<void> loadAgencies({String? organizationId}) async {
    final org = organizationId ?? await _currentOrgId();
    if (org == null) return;
    state = state.copyWith(
      organizationId: org,
      isLoadingAgencies: true,
      clearError: true,
    );
    try {
      final agencies = await _orgRepo.fetchAgencies(org);
      state = state.copyWith(
        agencies: agencies,
        isLoadingAgencies: false,
        clearSelectedAgency: true,
      );
    } on Object catch (e) {
      state = state.copyWith(isLoadingAgencies: false, error: e.toString());
    }
  }

  /// Sélectionne une agence et charge ses services.
  Future<void> selectAgency(Agency agency) async {
    final org = await _currentOrgId();
    if (org == null) return;
    await _loadServicesFor(agency, org);
  }

  Future<void> _loadServicesFor(Agency agency, String org) async {
    state = state.copyWith(
      selectedAgency: agency,
      clearSelectedService: true,
      slots: const <Slot>[],
      clearSelectedSlot: true,
      clearSelectedDate: true,
      isLoadingServices: true,
      clearError: true,
    );
    try {
      final services = await _orgRepo.fetchServices(
        organizationId: org,
        agencyId: agency.id,
      );
      state = state.copyWith(services: services, isLoadingServices: false);
    } on Object catch (e) {
      state = state.copyWith(isLoadingServices: false, error: e.toString());
    }
  }

  /// Choisit le service. Les créneaux sont chargés après choix de la date.
  void selectService(AgencyService service) {
    state = state.copyWith(
      selectedService: service,
      selectedDate: null,
      clearSelectedDate: true,
      slots: const <Slot>[],
      clearSelectedSlot: true,
      clearError: true,
    );
  }

  /// Choisit le jour et charge les créneaux du service pour ce jour (avec repli
  /// sur le cache local si le réseau échoue).
  Future<void> selectDate(DateTime date) async {
    final org = await _currentOrgId();
    final agency = state.selectedAgency;
    final service = state.selectedService;
    if (org == null || agency == null || service == null) return;
    state = state.copyWith(
      selectedDate: DateTime(date.year, date.month, date.day),
      isLoadingSlots: true,
      clearSelectedSlot: true,
      clearError: true,
    );
    final key = _slotsCacheKey(org, agency.id, service.id, date);
    try {
      final slots = await _slotService.availableSlots(
        organizationId: org,
        agencyId: agency.id,
        serviceId: service.id,
        date: date,
      );
      final published = slots.toList()
        ..sort((a, b) => _compareStart(a.startAt, b.startAt));
      final now = DateTime.now();
      unawaited(
        _cache.write(key, <String, Object?>{
          'updated_at': now.toIso8601String(),
          'slots': published.map(_slotToCache).toList(),
        }),
      );
      state = state.copyWith(
        slots: published,
        isLoadingSlots: false,
        slotsUpdatedAt: now,
        slotsFromCache: false,
      );
    } on Object catch (e) {
      final cached = await _readCachedSlots(key);
      if (cached != null) {
        state = state.copyWith(
          slots: cached.slots,
          isLoadingSlots: false,
          slotsUpdatedAt: cached.updatedAt,
          slotsFromCache: true,
          clearError: true,
        );
        return;
      }
      state = state.copyWith(isLoadingSlots: false, error: e.toString());
    }
  }

  /// Re-vérifie la disponibilité réelle du créneau avant confirmation (serveur).
  /// Renvoie le [Slot] frais (réservable ou non) ou lève en cas d'erreur réseau.
  Future<Slot> verifySlotAvailability(Slot slot) async {
    final org = await _currentOrgId();
    final service = state.selectedService;
    final agency = state.selectedAgency;
    if (org == null || service == null || agency == null) return slot;
    final day = state.selectedDate ?? slot.startDateTime ?? DateTime.now();
    final fresh = await _slotService.availableSlots(
      organizationId: org,
      agencyId: agency.id,
      serviceId: service.id,
      date: day,
    );
    for (final candidate in fresh) {
      if (candidate.id == slot.id) return candidate;
    }
    return Slot(
      id: slot.id,
      agencyId: slot.agencyId,
      serviceId: slot.serviceId,
      startAt: slot.startAt,
      durationMinutes: slot.durationMinutes,
      capacity: slot.capacity,
      status: SlotStatus.closed,
      remaining: 0,
      available: false,
    );
  }

  Future<void> loadAvailableDates(DateTime month) async {
    final org = await _currentOrgId();
    final agency = state.selectedAgency;
    final service = state.selectedService;
    if (org == null || agency == null || service == null) return;
    state = state.copyWith(
      availableDays: const <int>{},
      availableDatesSet: const <DateTime>{},
      availabilityMonth: DateTime(month.year, month.month),
      isLoadingAvailability: true,
      clearAvailabilityError: true,
    );
    try {
      final days = await _slotService.availableDates(
        organizationId: org,
        agencyId: agency.id,
        serviceId: service.id,
        month: month,
      );
      if (days != null) {
        final key = _datesCacheKey(org, agency.id, service.id, month);
        unawaited(
          _cache.write(key, days.map((d) => d.toIso8601String()).toList()),
        );
      }
      state = state.copyWith(
        availableDatesSet: days ?? const <DateTime>{},
        availableDays: days == null
            ? const <int>{}
            : days.map((d) => d.day).toSet(),
        availabilityUnknown: days == null,
        isLoadingAvailability: false,
      );
    } on Object catch (e) {
      final cached = await _readCachedDates(org, agency.id, service.id, month);
      if (cached != null) {
        state = state.copyWith(
          availableDatesSet: cached,
          availableDays: cached.map((d) => d.day).toSet(),
          availabilityUnknown: false,
          isLoadingAvailability: false,
        );
        return;
      }
      state = state.copyWith(
        isLoadingAvailability: false,
        availabilityError: e.toString(),
      );
    }
  }

  /// Charge les dates ouvertes du mois courant ET du mois suivant pour le
  /// bandeau horizontal de 14 jours (qui traverse la fin de mois).
  Future<void> loadAvailableDatesWindow({DateTime? reference}) async {
    final refDate = reference ?? DateTime.now();
    await loadAvailableDates(DateTime(refDate.year, refDate.month));
    final nextMonth = DateTime(refDate.year, refDate.month + 1);
    try {
      final org = await _currentOrgId();
      final agency = state.selectedAgency;
      final service = state.selectedService;
      if (org == null || agency == null || service == null) return;
      final extra = await _slotService.availableDates(
        organizationId: org,
        agencyId: agency.id,
        serviceId: service.id,
        month: nextMonth,
      );
      if (extra != null && extra.isNotEmpty) {
        final merged = {...state.availableDatesSet, ...extra};
        state = state.copyWith(
          availableDatesSet: merged,
          availableDays: merged.map((d) => d.day).toSet(),
        );
      }
    } on Object {
      // Les pastilles du mois suivant sont facultatives : on conserve celles du mois courant.
    }
  }

  /// Retient un créneau sans réserver.
  void selectSlot(Slot slot) {
    state = state.copyWith(selectedSlot: slot, clearError: true);
  }

  void setNotes(String? notes) {
    state = state.copyWith(notes: notes);
  }

  /// Persiste le brouillon de l'étape 3 (nom, téléphone, notes) hors ligne.
  Future<void> saveDraft({
    required String name,
    required String phone,
    String? notes,
  }) {
    return _cache.write(kBookingDraftCacheKey, <String, Object?>{
      'name': name,
      'phone': phone,
      'notes': notes,
    });
  }

  Future<Map<String, dynamic>?> loadDraft() async {
    final raw = await _cache.read(kBookingDraftCacheKey);
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  Future<void> clearDraft() => _cache.write(kBookingDraftCacheKey, null);

  void resetFlow() {
    _resetFlowSelection(clearOrganization: false);
  }

  void _resetFlowSelection({required bool clearOrganization}) {
    _clientActionId = null;
    _clientActionSlotId = null;
    state = clearOrganization
        ? const BookingFlowState()
        : BookingFlowState(organizationId: state.organizationId);
  }

  /// Réserve le créneau [slot]. Lève [BookingConflictException] si refusé.
  ///
  /// Après la réservation, le flux est réinitialisé et les rendez-vous de
  /// l'onglet sont rafraîchis (le nouveau rendez-vous apparaît immédiatement).
  Future<Booking> book(
    Slot slot, {
    String? customerName,
    String? customerPhone,
    String? notes,
  }) async {
    final org = await _currentOrgId();
    final agency = state.selectedAgency;
    final service = state.selectedService;
    if (org == null || agency == null || service == null) {
      throw const BookingConflictException('Aucune organisation sélectionnée');
    }
    state = state.copyWith(isBooking: true, clearError: true);
    try {
      final visitor = ref.read(authControllerProvider).value;
      if (_clientActionId == null || _clientActionSlotId != slot.id) {
        _clientActionSlotId = slot.id;
        _clientActionId =
            'rdv-${DateTime.now().microsecondsSinceEpoch}-${_rng.nextInt(1 << 32).toRadixString(16)}';
      }
      final booking = await _bookingService.bookFull(
        organizationId: org,
        agencyId: agency.id,
        serviceId: service.id,
        slotId: slot.id,
        visitorLabel: customerName ?? visitor?.name,
        customerName: customerName,
        customerPhone: customerPhone,
        notes: notes ?? state.notes,
        clientActionId: _clientActionId,
      );
      _clientActionId = null;
      unawaited(clearDraft());
      // Rafraîchir l'onglet « Mes RDV » pour afficher la nouvelle réservation.
      unawaited(ref.read(bookingsControllerProvider.notifier).refresh());
      state = state.copyWith(
        isBooking: false,
        clearSelectedService: true,
        clearSelectedSlot: true,
        slots: const <Slot>[],
      );
      return booking;
    } on BookingConflictException {
      state = state.copyWith(isBooking: false);
      rethrow;
    } on Object catch (e) {
      state = state.copyWith(isBooking: false, error: e.toString());
      rethrow;
    }
  }

  String _slotsCacheKey(
    String org,
    String agency,
    String service,
    DateTime day,
  ) =>
      'rdv_slots_${org}_${agency}_${service}_${day.year}-${day.month}-${day.day}';

  String _datesCacheKey(
    String org,
    String agency,
    String service,
    DateTime month,
  ) => 'rdv_dates_${org}_${agency}_${service}_${month.year}-${month.month}';

  Future<({List<Slot> slots, DateTime? updatedAt})?> _readCachedSlots(
    String key,
  ) async {
    final raw = await _cache.read(key);
    if (raw is! Map || raw['slots'] is! List) return null;
    final slots = <Slot>[
      for (final item in raw['slots'] as List)
        if (item is Map) _slotFromCache(Map<String, dynamic>.from(item)),
    ];
    return (
      slots: slots,
      updatedAt: DateTime.tryParse('${raw['updated_at'] ?? ''}'),
    );
  }

  Future<Set<DateTime>?> _readCachedDates(
    String org,
    String agency,
    String service,
    DateTime month,
  ) async {
    final raw = await _cache.read(_datesCacheKey(org, agency, service, month));
    if (raw is! List) return null;
    return raw
        .map((e) => DateTime.tryParse('$e'))
        .whereType<DateTime>()
        .toSet();
  }
}

Map<String, Object?> _slotToCache(Slot s) => <String, Object?>{
  'id': s.id,
  'agency_id': s.agencyId,
  'service_id': s.serviceId,
  'start_at': s.startAt,
  'duration_minutes': s.durationMinutes,
  'capacity': s.capacity,
  'status': s.status.serverValue,
  'remaining': s.remaining,
  'available': s.available,
  'date': s.date,
  'start_time': s.startTime,
  'end_time': s.endTime,
  'service_name': s.serviceName,
  'branch_name': s.branchName,
  'timezone': s.timezone,
  'resource_id': s.resourceId,
};

Slot _slotFromCache(Map<String, dynamic> m) => Slot(
  id: m['id'] as String,
  agencyId: m['agency_id'] as String? ?? '',
  serviceId: m['service_id'] as String? ?? '',
  startAt: m['start_at'] as String? ?? '',
  durationMinutes: (m['duration_minutes'] as num?)?.toInt() ?? 0,
  capacity: (m['capacity'] as num?)?.toInt() ?? 0,
  status: SlotStatus.fromServerValue(m['status'] as String?),
  remaining: (m['remaining'] as num?)?.toInt() ?? 0,
  available: m['available'] as bool? ?? false,
  date: m['date'] as String?,
  startTime: m['start_time'] as String?,
  endTime: m['end_time'] as String?,
  serviceName: m['service_name'] as String?,
  branchName: m['branch_name'] as String?,
  timezone: m['timezone'] as String?,
  resourceId: m['resource_id'] as String?,
);

/// Compare deux horaires ISO 8601.
int _compareStart(String? a, String? b) {
  final aStart = DateTime.tryParse(a ?? '');
  final bStart = DateTime.tryParse(b ?? '');
  if (aStart != null && bStart != null) return aStart.compareTo(bStart);
  return (a ?? '').compareTo(b ?? '');
}
