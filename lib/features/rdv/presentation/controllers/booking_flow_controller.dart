/// Contrôleur du flux de réservation visiteur — lot B (RDV & créneaux).
///
/// Orchestre la découverte agence → service → créneaux d'un jour, puis la
/// réservation. La liste des agences et des services est fournie par le
/// repository des organisations (déjà utilisé par le flux ticket) ; la liste
/// des créneaux par [SlotService] ; la réservation par [BookingService].
///
/// L'[organizationId] courante vient du compte connecté (`User.organization`).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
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

/// État du flux de réservation en cours.
class BookingFlowState {
  const BookingFlowState({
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
    this.availabilityMonth,
    this.availabilityUnknown = false,
    this.isLoadingAvailability = false,
    this.availabilityError,
  });

  final List<Agency> agencies;
  final Agency? selectedAgency;
  final List<AgencyService> services;
  final AgencyService? selectedService;
  final List<Slot> slots;
  final DateTime? selectedDate;

  /// Créneau choisi par le visiteur, en attente de confirmation.
  final Slot? selectedSlot;
  final bool isLoadingAgencies;
  final bool isLoadingServices;
  final bool isLoadingSlots;
  final bool isBooking;
  final String? error;

  /// Jours du mois affiché par le calendrier qui ont au moins un créneau.
  final Set<int> availableDays;

  /// Mois auquel [availableDays] se rapporte.
  final DateTime? availabilityMonth;

  /// `true` quand le backend ne communique pas la disponibilité par mois :
  /// aucun jour n'est grisé, la légende le dit.
  final bool availabilityUnknown;
  final bool isLoadingAvailability;
  final String? availabilityError;

  bool get hasAgency => selectedAgency != null;
  bool get hasService => selectedService != null;

  BookingFlowState copyWith({
    List<Agency>? agencies,
    Agency? selectedAgency,
    bool clearSelectedAgency = false,
    List<AgencyService>? services,
    AgencyService? selectedService,
    bool clearSelectedService = false,
    List<Slot>? slots,
    DateTime? selectedDate,
    Slot? selectedSlot,
    bool clearSelectedSlot = false,
    bool? isLoadingAgencies,
    bool? isLoadingServices,
    bool? isLoadingSlots,
    bool? isBooking,
    String? error,
    bool clearError = false,
    Set<int>? availableDays,
    DateTime? availabilityMonth,
    bool? availabilityUnknown,
    bool? isLoadingAvailability,
    String? availabilityError,
    bool clearAvailabilityError = false,
  }) {
    return BookingFlowState(
      agencies: agencies ?? this.agencies,
      selectedAgency: clearSelectedAgency
          ? null
          : (selectedAgency ?? this.selectedAgency),
      services: services ?? this.services,
      selectedService: clearSelectedService
          ? null
          : (selectedService ?? this.selectedService),
      slots: slots ?? this.slots,
      selectedDate: selectedDate ?? this.selectedDate,
      selectedSlot:
          clearSelectedSlot ? null : (selectedSlot ?? this.selectedSlot),
      isLoadingAgencies: isLoadingAgencies ?? this.isLoadingAgencies,
      isLoadingServices: isLoadingServices ?? this.isLoadingServices,
      isLoadingSlots: isLoadingSlots ?? this.isLoadingSlots,
      isBooking: isBooking ?? this.isBooking,
      error: clearError ? null : (error ?? this.error),
      availableDays: availableDays ?? this.availableDays,
      availabilityMonth: availabilityMonth ?? this.availabilityMonth,
      availabilityUnknown:
          availabilityUnknown ?? this.availabilityUnknown,
      isLoadingAvailability:
          isLoadingAvailability ?? this.isLoadingAvailability,
      availabilityError: clearAvailabilityError
          ? null
          : (availabilityError ?? this.availabilityError),
    );
  }
}

final bookingFlowControllerProvider =
    NotifierProvider<BookingFlowController, BookingFlowState>(
  BookingFlowController.new,
);

class BookingFlowController extends Notifier<BookingFlowState> {
  late OrganizationRepository _orgRepo;
  late SlotService _slotService;
  late BookingService _bookingService;
  bool _servicesInitialized = false;

  @override
  BookingFlowState build() {
    // build() peut être appelé plusieurs fois (Riverpod rebuild) : ne pas
    // réinitialiser les champs late déjà initialisés.
    if (!_servicesInitialized) {
      _orgRepo = ref.watch(organizationRepositoryProvider);
      _slotService = ref.watch(slotServiceProvider);
      _bookingService = ref.watch(bookingServiceProvider);
      _servicesInitialized = true;
    }
    // État initial : pas d'agence chargée, date courante comme jour default.
    return const BookingFlowState(selectedDate: null);
  }

  /// Organisation courante du compte connecté, lue au moment de l'appel
  /// via authServiceProvider (indépendamment du cycle de build et sans
  /// circularité avec authControllerProvider).
  Future<String?> _currentOrgId() async {
    final user = await ref.read(authServiceProvider).currentUser();
    return user?.organization;
  }

  /// Charge la liste des agences de l'organisation.
  Future<void> loadAgencies() async {
    final org = await _currentOrgId();
    if (org == null) return;
    state = state.copyWith(isLoadingAgencies: true, clearError: true);
    try {
      final agencies = await _orgRepo.fetchAgencies(org);
      state = state.copyWith(
        agencies: agencies,
        isLoadingAgencies: false,
        // Une nouvelle liste d'agences invalide la sélection précédente.
        clearSelectedAgency: true,
      );
    } on Object catch (e) {
      state = state.copyWith(
        isLoadingAgencies: false,
        error: e.toString(),
      );
    }
  }

  /// Sélectionne une agence et charge ses services.
  Future<void> selectAgency(Agency agency) async {
    final org = await _currentOrgId();
    if (org == null) return;
    state = state.copyWith(
      selectedAgency: agency,
      clearSelectedService: true,
      isLoadingServices: true,
      clearError: true,
    );
    try {
      final services = await _orgRepo.fetchServices(
        organizationId: org,
        agencyId: agency.id,
      );
      state = state.copyWith(
        services: services,
        isLoadingServices: false,
      );
    } on Object catch (e) {
      state = state.copyWith(
        isLoadingServices: false,
        error: e.toString(),
      );
    }
  }

  /// Choisit le service de l'agence. Les créneaux ne sont chargés qu'une
  /// fois la date choisie : c'est le parcours agence → service → date →
  /// créneau.
  void selectService(AgencyService service) {
    state = state.copyWith(
      selectedService: service,
      selectedDate: null,
      slots: const <Slot>[],
      clearSelectedSlot: true,
      clearError: true,
    );
  }

  /// Choisit le jour et charge les créneaux du service pour ce jour.
  Future<void> selectDate(DateTime date) async {
    final org = await _currentOrgId();
    final agency = state.selectedAgency;
    final service = state.selectedService;
    if (org == null || agency == null || service == null) return;
    state = state.copyWith(
      selectedDate: date,
      isLoadingSlots: true,
      clearSelectedSlot: true,
      clearError: true,
    );
    try {
      final slots = await _slotService.availableSlots(
        organizationId: org,
        agencyId: agency.id,
        serviceId: service.id,
        date: date,
      );
      // Le contrat ne garantit pas l'ordre de la réponse : la journée se
      // lit dans l'ordre horaire, quel que soit le service de listing.
      // Seuls les créneaux **publiés** sont proposés — l'endpoint visiteur
      // n'expose que des créneaux ouverts ou fermés, jamais un brouillon.
      final published = slots.toList()
        ..sort((a, b) => _compareStart(a.startAt, b.startAt));
      state = state.copyWith(
        slots: published,
        isLoadingSlots: false,
      );
    } on Object catch (e) {
      state = state.copyWith(
        isLoadingSlots: false,
        error: e.toString(),
      );
    }
  }

  /// Charge les jours disponibles du mois affiché par le calendrier.
  ///
  /// `null` côté service = information non communiquée : on conserve alors
  /// tous les jours futurs sélectionnables, sans pastille.
  Future<void> loadAvailableDates(DateTime month) async {
    final org = await _currentOrgId();
    final agency = state.selectedAgency;
    final service = state.selectedService;
    if (org == null || agency == null || service == null) return;
    state = state.copyWith(
      availableDays: const <int>{},
      availabilityMonth: null,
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
      state = state.copyWith(
        availabilityMonth: DateTime(month.year, month.month),
        availableDays: days == null
            ? const <int>{}
            : days.map((d) => d.day).toSet(),
        availabilityUnknown: days == null,
        isLoadingAvailability: false,
      );
    } on Object catch (e) {
      state = state.copyWith(
        isLoadingAvailability: false,
        availabilityError: e.toString(),
      );
    }
  }

  /// Retient un créneau sans réserver : la réservation n'est créée qu'à
  /// l'étape de confirmation.
  void selectSlot(Slot slot) {
    state = state.copyWith(
      selectedSlot: slot,
      clearError: true,
    );
  }

  /// Réserve le créneau [slot]. Lève [BookingConflictException] si refusé.
  ///
  /// Après la réservation, le flux est réinitialisé et les rendez-vous de
  /// l'onglet sont rafraîchis (le nouveau rendez-vous apparaît immédiatement).
  Future<Booking> book(Slot slot) async {
    final org = await _currentOrgId();
    final agency = state.selectedAgency;
    final service = state.selectedService;
    if (org == null || agency == null || service == null) {
      throw const BookingConflictException('Aucune organisation sélectionnée');
    }
    state = state.copyWith(isBooking: true, clearError: true);
    try {
      // Le libellé visiteur est le nom du compte connecté ; le service est
      // déjà identifié par l'agence et le service sélectionnés.
      final visitor = ref.read(authControllerProvider).value;
      final booking = await _bookingService.book(
        organizationId: org,
        agencyId: agency.id,
        serviceId: service.id,
        slotId: slot.id,
        visitorLabel: visitor?.name,
      );
      // Rafraîchir l'onglet Rendez-vous pour afficher la nouvelle réservation.
      unawaited(ref.read(bookingsControllerProvider.notifier).refresh());
      // Réinitialiser le flux (l'agence reste pour une nouvelle réservation).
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
}

/// Compare deux horaires ISO 8601. Le tri lexicographique suffit pour un
/// `ISO 8601` homogène ; si l'un des deux ne se parse pas, on retombe sur la
/// comparaison des chaînes plutôt que de perdre la liste.
int _compareStart(String? a, String? b) {
  final aStart = DateTime.tryParse(a ?? '');
  final bStart = DateTime.tryParse(b ?? '');
  if (aStart != null && bStart != null) return aStart.compareTo(bStart);
  return (a ?? '').compareTo(b ?? '');
}
