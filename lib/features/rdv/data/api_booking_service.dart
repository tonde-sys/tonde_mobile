/// Client de réservations adossé au backend — lot B (RDV & créneaux).
///
/// Ne conserve aucun état : le serveur est la source de vérité. Les routes
/// serveur sont `/organizations/{org_id}/...` (le `apiRoot` du client inclut
/// déjà le préfixe `/api/v1`).
library;

import 'package:tonde/core/network/api_client.dart';
import 'package:tonde/features/rdv/domain/booking_service.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';

final class ApiBookingService implements BookingService {
  ApiBookingService({required ApiClient client}) : _client = client;

  final ApiClient _client;

  @override
  Future<List<Booking>> myBookings(String organizationId) async {
    final payload = await _client.get('/organizations/$organizationId/bookings/mine');
    final data = payload['data'];
    if (data is! List) {
      return const <Booking>[];
    }
    return data
        .map((e) => bookingFromBackend(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<Booking> book({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required String slotId,
    String? visitorLabel,
  }) async {
    try {
      final payload = await _client.post(
        '/organizations/$organizationId/agencies/$agencyId/services/$serviceId/slots/$slotId/bookings',
        body: <String, Object?>{
          'visitor_label': visitorLabel,
        },
      );
      return bookingFromBackend(payload['data'] as Map<String, dynamic>);
    } on Object catch (e) {
      throw _asConflict(e);
    }
  }

  @override
  Future<void> cancel(String organizationId, String bookingId, {String? reason}) async {
    await _client.post(
      '/organizations/$organizationId/bookings/$bookingId/cancel',
      body: reason == null ? null : <String, Object?>{'reason': reason},
    );
  }

  /// Transforme une erreur serveur en [BookingConflictException] lorsque le
  /// serveur répond 409 (créneau complet / conflit de rendez-vous).
  Object _asConflict(Object error) {
    final message = error.toString();
    if (message.contains('409') || message.contains('CONFLICT')) {
      return BookingConflictException('Créneau indisponible ou conflit de rendez-vous');
    }
    return error;
  }
}

/// Construit un [Booking] depuis la réponse serveur.
Booking bookingFromBackend(Map<String, dynamic> data) {
  return Booking(
    id: data['id'] as String,
    organizationId: data['org_id'] as String,
    agencyId: data['agency_id'] as String,
    serviceId: data['service_id'] as String,
    slotId: data['slot_id'] as String,
    status: BookingStatus.fromServerValue(data['status'] as String?),
    visitorLabel: data['visitor_label'] as String?,
    slotStartAt: data['slot_start_at'] as String?,
    slotDurationMinutes: (data['slot_duration_minutes'] as num?)?.toInt(),
    reminderSentAt: data['reminder_sent_at'] as String?,
    cancelledAt: data['cancelled_at'] as String?,
    createdAt: data['created_at'] as String?,
  );
}
