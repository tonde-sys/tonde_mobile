/// Client de réservations adossé au backend — lot B (RDV & créneaux).
///
/// Ne conserve aucun état : le serveur est la source de vérité. Les routes
/// serveur sont `/organizations/{org_id}/...` (le `apiRoot` du client inclut
/// déjà le préfixe `/api/v1`), plus `GET /bookings/mine` cross-institutions.
library;

import 'package:tonde/core/errors/app_exception.dart';
import 'package:tonde/core/network/api_client.dart';
import 'package:tonde/features/rdv/domain/booking_service.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';

final class ApiBookingService implements BookingService {
  ApiBookingService({required ApiClient client}) : _client = client;

  final ApiClient _client;

  @override
  Future<List<Booking>> myBookings(String organizationId) async {
    final payload = await _client.get(
      '/organizations/$organizationId/bookings/mine',
    );
    return _parseList(payload['data']);
  }

  @override
  Future<List<Booking>> myBookingsEverywhere() async {
    final payload = await _client.get('/bookings/mine');
    return _parseList(payload['data']);
  }

  List<Booking> _parseList(Object? data) {
    if (data is! List) return const <Booking>[];
    return data
        .map((e) => bookingFromBackend(Map<String, dynamic>.from(e as Map)))
        .toList(growable: false);
  }

  @override
  Future<Booking> book({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required String slotId,
    String? visitorLabel,
  }) {
    return bookFull(
      organizationId: organizationId,
      agencyId: agencyId,
      serviceId: serviceId,
      slotId: slotId,
      visitorLabel: visitorLabel,
    );
  }

  @override
  Future<Booking> bookFull({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required String slotId,
    String? visitorLabel,
    String? customerName,
    String? customerPhone,
    String? notes,
    String? clientActionId,
  }) async {
    final trimmedName = (customerName ?? visitorLabel)?.trim();
    try {
      final payload = await _client.post(
        '/organizations/$organizationId/agencies/$agencyId/services/$serviceId/slots/$slotId/bookings',
        body: <String, Object?>{
          if (trimmedName != null && trimmedName.isNotEmpty)
            'visitor_label': trimmedName,
          if (trimmedName != null && trimmedName.isNotEmpty)
            'customer_name': trimmedName,
          if (customerPhone != null && customerPhone.trim().isNotEmpty)
            'customer_phone': customerPhone.trim(),
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
          if (clientActionId != null && clientActionId.isNotEmpty)
            'client_action_id': clientActionId,
        },
        extraHeaders: <String, String>{
          if (clientActionId != null && clientActionId.isNotEmpty)
            'Idempotency-Key': clientActionId,
        },
      );
      return bookingFromBackend(
        Map<String, dynamic>.from(payload['data'] as Map),
      );
    } on Object catch (e) {
      throw _asConflict(e);
    }
  }

  @override
  Future<void> cancel(
    String organizationId,
    String bookingId, {
    String? reason,
  }) async {
    try {
      await _client.post(
        '/organizations/$organizationId/bookings/$bookingId/cancel',
        body: reason == null
            ? <String, Object?>{}
            : <String, Object?>{'reason': reason},
      );
    } on Object catch (e) {
      throw _asConflict(e);
    }
  }

  @override
  Future<Booking> reschedule({
    required String organizationId,
    required String bookingId,
    required String newSlotId,
    String? reason,
  }) async {
    try {
      final payload = await _client.post(
        '/organizations/$organizationId/bookings/$bookingId/reschedule',
        body: <String, Object?>{
          'slot_id': newSlotId,
          if (reason != null && reason.trim().isNotEmpty)
            'reason': reason.trim(),
        },
      );
      return bookingFromBackend(
        Map<String, dynamic>.from(payload['data'] as Map),
      );
    } on Object catch (e) {
      throw _asConflict(e);
    }
  }

  @override
  Future<BookingConversion> convertToTicket({
    required String organizationId,
    required String bookingId,
  }) async {
    try {
      final payload = await _client.post(
        '/organizations/$organizationId/bookings/$bookingId/convert-ticket',
        body: const <String, Object?>{},
      );
      final raw = Map<String, dynamic>.from(payload['data'] as Map);
      final booking = bookingFromBackend(raw);
      final ticketRaw = raw['ticket'];
      final ticket = ticketRaw is Map
          ? Map<String, dynamic>.from(ticketRaw)
          : null;
      return BookingConversion(
        booking: booking,
        ticketId: ticket?['id'] as String? ?? booking.linkedTicketId,
        ticketNumber: (ticket?['number'] ?? ticket?['ticket_number'])
            ?.toString(),
        qrToken: ticket?['qr_token'] as String?,
      );
    } on Object catch (e) {
      throw _asConflict(e);
    }
  }

  /// Transforme une erreur serveur 409 en [BookingConflictException] avec son
  /// code métier (pour un message traduit côté écran).
  Object _asConflict(Object error) {
    if (error is ApiException) {
      final isConflict =
          error.statusCode == 409 ||
          error.code == 'SLOT_FULL' ||
          error.code == 'BOOKING_ALREADY_ACTIVE';
      if (isConflict) {
        return BookingConflictException(
          'Créneau indisponible ou conflit de rendez-vous',
          code: error.code,
        );
      }
    }
    return error;
  }
}

/// Construit un [Booking] depuis la réponse serveur (contrat superset unifié).
Booking bookingFromBackend(Map<String, dynamic> data) {
  double? toDouble(Object? v) => v is num ? v.toDouble() : null;
  return Booking(
    id: data['id'] as String,
    organizationId: data['org_id'] as String? ?? '',
    agencyId:
        data['agency_id'] as String? ?? data['branch_id'] as String? ?? '',
    serviceId: data['service_id'] as String? ?? '',
    slotId: data['slot_id'] as String? ?? '',
    status: BookingStatus.fromServerValue(data['status'] as String?),
    visitorLabel:
        data['visitor_label'] as String? ?? data['customer_name'] as String?,
    slotStartAt:
        data['slot_start_at'] as String? ?? data['start_at'] as String?,
    slotEndAt: data['slot_end_at'] as String? ?? data['end_at'] as String?,
    slotDurationMinutes: (data['slot_duration_minutes'] as num?)?.toInt(),
    reminderSentAt: data['reminder_sent_at'] as String?,
    cancelledAt: data['cancelled_at'] as String?,
    createdAt: data['created_at'] as String?,
    referenceCode: data['reference_code'] as String?,
    organizationName: data['organization_name'] as String?,
    branchName: data['branch_name'] as String?,
    serviceName: data['service_name'] as String?,
    branchAddress: data['branch_address'] as String?,
    branchCity: data['branch_city'] as String?,
    branchLatitude: toDouble(data['branch_latitude']),
    branchLongitude: toDouble(data['branch_longitude']),
    requirements: data['requirements'] as String?,
    notes: data['notes'] as String?,
    customerPhone: data['customer_phone'] as String?,
    linkedTicketId: data['linked_ticket_id'] as String?,
    origin: data['origin'] as String?,
  );
}
