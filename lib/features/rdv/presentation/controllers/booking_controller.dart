/// Contrôleur des réservations — lot B (RDV & créneaux).
///
/// Charge les rendez-vous de l'utilisateur TOUTES institutions confondues
/// (`GET /bookings/mine`) : un visiteur peut avoir des RDV dans plusieurs
/// banques ou cliniques et ne pas avoir d'`organization` rattachée au profil.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/core/errors/app_exception.dart';
import 'package:tonde/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tonde/features/rdv/data/booking_service_provider.dart';
import 'package:tonde/features/rdv/domain/booking_service.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';

/// État des rendez-vous de l'utilisateur.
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
  late BookingService _service;
  String? _organizationId;

  @override
  BookingsState build() {
    // `ref.read` + `ref.listen` : l'état n'est PAS réinitialisé quand le compte
    // ou le service se reconstruit, seule la source change.
    _service = ref.read(bookingServiceProvider);
    ref.listen(bookingServiceProvider, (_, next) => _service = next);
    ref.listen(authControllerProvider, (_, next) {
      _organizationId = next.value?.organization;
      unawaited(Future<void>.microtask(refresh));
    });
    _organizationId = ref.read(authControllerProvider).value?.organization;
    // Après `build()` : `refresh()` lit `state`, pas encore initialisé pendant build.
    unawaited(Future<void>.microtask(refresh));
    return const BookingsState(isLoading: true);
  }

  /// Recharge les rendez-vous depuis le service (toutes institutions).
  Future<void> refresh() async {
    if (state.isRefreshing) return;
    state = state.copyWith(
      isLoading: state.bookings.isEmpty,
      isRefreshing: state.bookings.isNotEmpty,
      clearError: true,
    );
    try {
      List<Booking> bookings;
      try {
        bookings = await _service.myBookingsEverywhere();
      } on ApiException catch (e) {
        // Repli sur l'organisation du compte si un serveur ancien n'a pas `/bookings/mine`.
        if (e.statusCode == 404 && _organizationId != null) {
          bookings = await _service.myBookings(_organizationId!);
        } else {
          rethrow;
        }
      }
      state = BookingsState(bookings: bookings);
    } on Object catch (e) {
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        error: e.toString(),
      );
    }
  }

  /// Réserve un créneau (utilisé pour un test ciblé ou un appel direct).
  Future<Booking> book({
    required String agencyId,
    required String serviceId,
    required String slotId,
    String? visitorLabel,
    String? organizationId,
  }) async {
    final org = organizationId ?? _organizationId;
    if (org == null) {
      throw const BookingConflictException('Aucune organisation sélectionnée');
    }
    final booking = await _service.book(
      organizationId: org,
      agencyId: agencyId,
      serviceId: serviceId,
      slotId: slotId,
      visitorLabel: visitorLabel,
    );
    await refresh();
    return booking;
  }

  /// Annule un rendez-vous (libère la place du créneau).
  Future<void> cancel(
    String bookingId, {
    String? reason,
    String? organizationId,
  }) async {
    final org = organizationId ?? _organizationId;
    if (org == null) return;
    await _service.cancel(org, bookingId, reason: reason);
    await refresh();
  }

  /// Reprogrammation légère (même service, nouveau créneau).
  Future<Booking> reschedule(
    Booking booking,
    String newSlotId, {
    String? reason,
  }) async {
    final updated = await _service.reschedule(
      organizationId: booking.organizationId,
      bookingId: booking.id,
      newSlotId: newSlotId,
      reason: reason,
    );
    await refresh();
    return updated;
  }

  /// Transforme un RDV confirmé en ticket réel dans la file d'attente.
  Future<BookingConversion> convertToTicket(Booking booking) async {
    final result = await _service.convertToTicket(
      organizationId: booking.organizationId,
      bookingId: booking.id,
    );
    await refresh();
    return result;
  }
}
