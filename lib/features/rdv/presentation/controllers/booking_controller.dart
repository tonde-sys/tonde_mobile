/// Contrôleur des réservations — lot B (RDV & créneaux).
///
/// Expose la liste de mes rendez-vous et les actions (réserver / annuler).
/// L'[organizationId] courante vient du compte connecté (`User.organization`).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tonde/features/rdv/data/booking_service_provider.dart';
import 'package:tonde/features/rdv/domain/booking_service.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';

/// État des rendez-vous de l'utilisateur.
///
/// `isLoading` pendant le premier chargement et chaque refresh ;
/// `error` non null si le chargement a échoué.
class BookingsState {
  const BookingsState({
    this.bookings = const <Booking>[],
    this.isLoading = false,
    this.isRefreshing = false,
    this.error,
  });

  final List<Booking> bookings;
  final bool isLoading;
  final bool isRefreshing;
  final String? error;

  /// Rendez-vous à venir (créneau non écoulé, actif).
  List<Booking> get upcoming =>
      bookings.where((b) => b.isUpcoming).toList(growable: false);

  List<Booking> get past =>
      bookings.where((b) => !b.isUpcoming).toList(growable: false);

  BookingsState copyWith({
    List<Booking>? bookings,
    bool? isLoading,
    bool? isRefreshing,
    String? error,
    bool clearError = false,
  }) {
    return BookingsState(
      bookings: bookings ?? this.bookings,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Contrôleur des réservations.
final bookingsControllerProvider =
    NotifierProvider<BookingsController, BookingsState>(BookingsController.new);

class BookingsController extends Notifier<BookingsState> {
  BookingsController(this.ref);

  final Ref ref;
  late BookingService _service;
  String? _organizationId;

  @override
  BookingsState build() {
    _service = ref.watch(bookingServiceProvider);
    // État initial vide : l'onglet affiche son vide (ou un état vide) tant
    // que le compte ne fournit pas d'organisation rattachée.
    state = const BookingsState();
    // Le compte peut ne pas être chargé au build : on observe l'identité.
    final user = ref.watch(authControllerProvider).value;
    _organizationId = user?.organization;
    ref.listen(authControllerProvider, (_, next) {
      _organizationId = next.value?.organization;
      if (_organizationId != null && state.bookings.isEmpty) {
        unawaited(refresh());
      }
    });
    if (_organizationId != null) {
      state = const BookingsState(isLoading: true);
      unawaited(refresh());
    }
    return state;
  }

  /// Recharge les rendez-vous depuis le service.
  Future<void> refresh() async {
    final org = _organizationId;
    if (org == null) return;
    if (state.bookings.isEmpty) {
      state = state.copyWith(isLoading: true);
    } else {
      state = state.copyWith(isRefreshing: true);
    }
    try {
      final bookings = await _service.myBookings(org);
      state = BookingsState(
        bookings: bookings,
        isRefreshing: false,
      );
    } on Object catch (e) {
      state = state.copyWith(isRefreshing: false, error: e.toString());
    }
  }

  /// Réserve un créneau. Lève [BookingConflictException] si refusé.
  Future<Booking> book({
    required String agencyId,
    required String serviceId,
    required String slotId,
    String? visitorLabel,
  }) async {
    final org = _organizationId;
    if (org == null) {
      throw const BookingConflictException('Aucune organisation sélectionnée');
    }
    try {
      final booking = await _service.book(
        organizationId: org,
        agencyId: agencyId,
        serviceId: serviceId,
        slotId: slotId,
        visitorLabel: visitorLabel,
      );
      await refresh();
      return booking;
    } on BookingConflictException {
      rethrow;
    } on Object catch (e) {
      state = state.copyWith(error: e.toString());
      throw e;
    }
  }

  /// Annule un rendez-vous (libère la place du créneau).
  Future<void> cancel(String bookingId, {String? reason}) async {
    final org = _organizationId;
    if (org == null) return;
    try {
      await _service.cancel(org, bookingId, reason: reason);
      await refresh();
    } on Object catch (e) {
      state = state.copyWith(error: e.toString());
      rethrow;
    }
  }
}
