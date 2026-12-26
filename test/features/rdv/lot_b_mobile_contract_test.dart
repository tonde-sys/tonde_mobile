import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/core/network/api_client.dart';
import 'package:tonde/core/security/auth_token_store.dart';
import 'package:tonde/core/security/secure_key_value_store.dart';
import 'package:tonde/features/notifications/data/push_service.dart';
import 'package:tonde/features/rdv/data/api_booking_service.dart';
import 'package:tonde/features/rdv/data/rdv_device_actions.dart';
import 'package:tonde/features/rdv/domain/booking_service.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/domain/entities/slot.dart';
import 'package:tonde/features/rdv/domain/entities/slot_explorer_item.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

final class _MemorySecureStore implements SecureKeyValueStore {
  final _values = <String, String>{};
  @override
  Future<String?> read({required String key}) async => _values[key];
  @override
  Future<void> write({required String key, required String value}) async {
    _values[key] = value;
  }

  @override
  Future<void> delete({required String key}) async {
    _values.remove(key);
  }
}

final class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final requests = <RequestOptions>[];
  final bodies = <Object?>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (requestStream != null) {
      final chunks = await requestStream.fold<List<int>>(
        [],
        (a, b) => a..addAll(b),
      );
      bodies.add(jsonDecode(utf8.decode(chunks)));
    } else {
      bodies.add(null);
    }
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object? payload, [int status = 200]) =>
    ResponseBody.fromString(
      jsonEncode(payload),
      status,
      headers: const {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

Map<String, dynamic> _bookingJson() => <String, dynamic>{
  'id': 'bk-1',
  'org_id': 'org-1',
  'branch_id': 'br-1',
  'service_id': 'sv-1',
  'slot_id': 'sl-1',
  'status': 'confirmed',
  'customer_name': 'Jospin',
  'customer_phone': '+25779000000',
  'reference_code': 'RDV-77AA',
  'organization_name': 'Banque Horizon',
  'branch_name': 'Agence Centre',
  'service_name': 'Ouverture de compte',
  'branch_address': 'Av. de la Libération',
  'branch_city': 'Bujumbura',
  'branch_latitude': -3.36,
  'branch_longitude': 29.36,
  'slot_start_at': DateTime.now()
      .add(const Duration(hours: 5))
      .toIso8601String(),
  'slot_end_at': DateTime.now()
      .add(const Duration(hours: 5, minutes: 30))
      .toIso8601String(),
  'slot_duration_minutes': 30,
  'requirements': 'Pièce d’identité',
  'notes': 'Rien',
  'origin': 'self_service',
};

void main() {
  group('SlotStatus & Booking entité', () {
    test(
      'SlotStatus.fromServerValue mappe open/available/booked et closed',
      () {
        expect(SlotStatus.fromServerValue('open'), SlotStatus.open);
        expect(SlotStatus.fromServerValue('available'), SlotStatus.open);
        expect(SlotStatus.fromServerValue('booked'), SlotStatus.open);
        expect(SlotStatus.fromServerValue('closed'), SlotStatus.closed);
        expect(SlotStatus.fromServerValue('occupied'), SlotStatus.closed);
        expect(SlotStatus.fromServerValue(null), SlotStatus.closed);
      },
    );

    test('bookingFromBackend lit le contrat superset', () {
      final b = bookingFromBackend(_bookingJson());
      expect(b.agencyId, 'br-1');
      expect(b.referenceCode, 'RDV-77AA');
      expect(b.organizationName, 'Banque Horizon');
      expect(b.branchLatitude, -3.36);
      expect(b.requirements, 'Pièce d’identité');
      expect(b.visitorLabel, 'Jospin');
      expect(b.canConvertToTicket, isTrue);
      expect(b.canReschedule, isTrue);
      expect(b.qrPayload, 'TONDE-RDV:RDV-77AA');
      final converted = b.copyWithStatus(
        BookingStatus.completed,
        linkedTicketId: 't-1',
      );
      expect(converted.canConvertToTicket, isFalse);
      expect(converted.linkedTicketId, 't-1');
    });
  });

  group('ApiBookingService HTTP', () {
    test('bookFull envoie Idempotency-Key et coordonnées', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://tonde.test/api/v1'));
      final adapter = _StubAdapter(
        (_) async => _json({'data': _bookingJson()}, 201),
      );
      dio.httpClientAdapter = adapter;
      final apiService = ApiBookingService(
        client: ApiClient(
          dio: dio,
          tokens: AuthTokenStore(_MemorySecureStore()),
        ),
      );
      await apiService.bookFull(
        organizationId: 'org-1',
        agencyId: 'br-1',
        serviceId: 'sv-1',
        slotId: 'sl-1',
        customerName: 'Jospin Kanani',
        customerPhone: '+25779000000',
        notes: 'Dossier',
        clientActionId: 'idem-key-123',
      );
      final req = adapter.requests.single;
      expect(
        req.path,
        '/organizations/org-1/agencies/br-1/services/sv-1/slots/sl-1/bookings',
      );
      expect(req.headers['Idempotency-Key'], 'idem-key-123');
      final body = adapter.bodies.single as Map<String, dynamic>;
      expect(body['client_action_id'], 'idem-key-123');
      expect(body['customer_name'], 'Jospin Kanani');
      expect(body['customer_phone'], '+25779000000');
      expect(body['notes'], 'Dossier');
    });

    test(
      '409 SLOT_FULL et BOOKING_ALREADY_ACTIVE deviennent BookingConflictException',
      () async {
        for (final code in ['SLOT_FULL', 'BOOKING_ALREADY_ACTIVE']) {
          final dio = Dio(BaseOptions(baseUrl: 'https://tonde.test/api/v1'));
          dio.httpClientAdapter = _StubAdapter(
            (_) async => _json({
              'detail': {'code': code, 'message': 'refus'},
            }, 409),
          );
          final service = ApiBookingService(
            client: ApiClient(
              dio: dio,
              tokens: AuthTokenStore(_MemorySecureStore()),
            ),
          );
          await expectLater(
            service.bookFull(
              organizationId: 'o',
              agencyId: 'b',
              serviceId: 's',
              slotId: 'sl',
            ),
            throwsA(
              isA<BookingConflictException>().having(
                (e) => e.code,
                'code',
                code,
              ),
            ),
          );
        }
      },
    );

    test(
      'convertToTicket lit le ticket créé et reschedule poste le nouveau créneau',
      () async {
        final dio = Dio(BaseOptions(baseUrl: 'https://tonde.test/api/v1'));
        final adapter = _StubAdapter((options) async {
          if (options.path.endsWith('/convert-ticket')) {
            return _json({
              'data': <String, dynamic>{
                ..._bookingJson(),
                'status': 'completed',
                'linked_ticket_id': 'tkt-9',
                'ticket': {
                  'id': 'tkt-9',
                  'number': 'B-312',
                  'qr_token': 'qr-xyz',
                },
              },
            });
          }
          return _json({'data': _bookingJson()});
        });
        dio.httpClientAdapter = adapter;
        final service = ApiBookingService(
          client: ApiClient(
            dio: dio,
            tokens: AuthTokenStore(_MemorySecureStore()),
          ),
        );
        final conv = await service.convertToTicket(
          organizationId: 'org-1',
          bookingId: 'bk-1',
        );
        expect(conv.ticketId, 'tkt-9');
        expect(conv.ticketNumber, 'B-312');
        expect(conv.qrToken, 'qr-xyz');
        expect(conv.booking.linkedTicketId, 'tkt-9');

        await service.reschedule(
          organizationId: 'org-1',
          bookingId: 'bk-1',
          newSlotId: 'slot-new',
        );
        expect(
          adapter.requests.last.path,
          '/organizations/org-1/bookings/bk-1/reschedule',
        );
      },
    );
  });

  group('Explorateur, GPS et outils RDV', () {
    test('SlotExplorerItem.fromJson, haversineKm et withDistance', () {
      final item = SlotExplorerItem.fromJson({
        'org_id': 'o1',
        'organization_name': 'Banque X',
        'sector': 'bank',
        'branch_id': 'b1',
        'branch_name': 'Agence 1',
        'service_id': 's1',
        'service_name': 'Compte',
        'today_count': 2,
        'tomorrow_count': 1,
        'week_count': 5,
        'badge': 'open_today',
        'badge_label': 'Créneaux ouverts aujourd’hui',
        'latitude': -3.36,
        'longitude': 29.36,
        'next_available': {
          'slot_id': 'sl1',
          'date': '2026-12-24',
          'start_time': '09:30',
          'end_time': '10:00',
          'start_at': '2026-12-24T09:30:00+02:00',
          'remaining': 2,
        },
      });
      expect(item.hasOpenWeek, isTrue);
      expect(item.nextAvailable?.startTime, '09:30');
      final km = haversineKm(-3.36, 29.36, -3.36, 29.37);
      expect(km, closeTo(1.11, 0.03));
      expect(item.withDistance(2.5).distanceKm, 2.5);

      final alert = SlotAlert.fromJson({
        'id': 'a1',
        'org_id': 'o1',
        'branch_id': 'b1',
        'service_id': 's1',
        'active': true,
        'available_now': true,
      });
      expect(alert.availableNow, isTrue);
    });

    test('directionsUriForBooking et buildRdvReceiptText', () async {
      final booking = bookingFromBackend(_bookingJson());
      final uri = directionsUriForBooking(booking);
      expect(uri.toString(), contains('destination=-3.36,29.36'));

      final l10n = await AppLocalizations.delegate.load(const Locale('fr'));
      final text = buildRdvReceiptText(l10n, booking);
      expect(text, contains('RDV-77AA'));
      expect(text, contains('Présentez-vous 10 min'));

      final noCoords = bookingFromBackend({
        ..._bookingJson(),
        'branch_latitude': null,
        'branch_longitude': null,
      });
      expect(
        directionsUriForBooking(noCoords).toString(),
        contains('Av.%20de%20la'),
      );
    });

    test('PushTap.fromData couvre slot_available, booking_id et ticket_id', () {
      final slotTap = PushTap.fromData({
        'type': 'slot_available',
        'slot_id': 's1',
      });
      expect(slotTap, isNotNull);
      expect(slotTap!.isSlotAvailable, isTrue);
      expect(slotTap.isBookingEvent, isTrue);

      final bookingTap = PushTap.fromData({
        'type': 'booking_created',
        'booking_id': 'bk-1',
      });
      expect(bookingTap?.bookingId, 'bk-1');
      expect(bookingTap?.isBookingEvent, isTrue);

      final ticketTap = PushTap.fromData({'ticket_id': 't-1'});
      expect(ticketTap?.ticketId, 't-1');
      expect(PushTap.fromData({'foo': 'bar'}), isNull);
    });
  });
}
