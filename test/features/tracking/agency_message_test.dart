import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/core/config/app_config.dart';
import 'package:tonde/core/network/api_client.dart';
import 'package:tonde/core/security/auth_token_store.dart';
import 'package:tonde/core/security/secure_key_value_store.dart';
import 'package:tonde/features/tickets/data/api_ticket_service.dart';
import 'package:tonde/features/tickets/data/ticket_codec.dart';
import 'package:tonde/features/tickets/domain/entities/agency_message.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';
import 'package:tonde/features/tickets/presentation/widgets/agency_message_banner.dart';
import 'package:tonde/features/tracking/data/websocket_queue_tracking_service.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';
import 'package:tonde/features/tracking/domain/queue_tracking_service.dart';

const _ticket = Ticket(
  id: 't-1',
  number: 'A-003',
  position: 3,
  estimatedMinutes: 9,
  organizationId: 'org-1',
  organizationName: 'Banque Horizon',
  agencyId: 'ag-1',
  agencyName: 'Agence Centre',
);

Map<String, Object?> _broadcast({
  String? message = 'Le guichet 2 ferme à 15 h.',
  String level = 'warning',
  Duration expiresIn = const Duration(hours: 1),
}) => <String, Object?>{
  'type': 'broadcast_message',
  'id': 'b-1',
  'agency_id': 'ag-1',
  'message': message,
  'level': level,
  'sent_at': DateTime.now().toUtc().toIso8601String(),
  'expires_at': DateTime.now().add(expiresIn).toUtc().toIso8601String(),
};

class _FakeSocket implements QueueSocket {
  final _controller = StreamController<dynamic>();

  @override
  Stream<dynamic> get messages => _controller.stream;

  @override
  void send(String message) {}

  @override
  Future<void> close() async {
    if (!_controller.isClosed) {
      await _controller.close();
    }
  }

  void push(Object payload) => _controller.add(jsonEncode(payload));
}

final class _MemorySecureStore implements SecureKeyValueStore {
  final _values = <String, String>{};

  @override
  Future<String?> read({required String key}) async => _values[key];

  @override
  Future<void> write({required String key, required String value}) async {
    _values[key] = value;
  }

  @override
  Future<void> delete({required String key}) async => _values.remove(key);
}

WebSocketQueueTrackingService _service(_FakeSocket socket) {
  final tokens = AuthTokenStore(_MemorySecureStore())
    ..setAccessToken('jeton-de-test');
  return WebSocketQueueTrackingService(
    config: AppConfig.parse(
      environmentName: 'dev',
      apiBaseUrlRaw: 'https://api.tonde.app',
      enableHttpLogging: false,
    ),
    client: ApiClient(dio: Dio(), tokens: tokens),
    connect: (_) => socket,
  );
}

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 10));

void main() {
  group('AgencyMessage', () {
    test('lit la charge du serveur et respecte son expiration', () {
      final message = AgencyMessage.fromJson(_broadcast())!;
      expect(message.text, 'Le guichet 2 ferme à 15 h.');
      expect(message.level, AgencyMessageLevel.warning);
      expect(message.isActiveAt(DateTime.now()), isTrue);
      expect(
        message.isActiveAt(DateTime.now().add(const Duration(hours: 2))),
        isFalse,
      );
    });

    test('un message retiré (message: null) ne donne rien', () {
      expect(AgencyMessage.fromJson(_broadcast(message: null)), isNull);
      expect(AgencyMessage.fromJson(null), isNull);
    });

    test('survit au cache du ticket, sur le téléphone', () {
      final message = AgencyMessage.fromJson(_broadcast(level: 'urgent'))!;
      final restored = ticketFromJson(
        ticketToJson(_ticket.copyWith(agencyMessage: message)),
      )!;
      expect(restored.agencyMessage, message);
    });

    test('le ticket du serveur porte agency_message et source', () {
      final ticket = ticketFromBackend(<String, Object?>{
        'id': 't-1',
        'number': 'P-042',
        'status': 'waiting',
        'agency_id': 'ag-1',
        'source': 'paper',
        'agency_message': _broadcast(level: 'info'),
      })!;
      expect(ticket.issuedOnPaper, isTrue);
      expect(ticket.agencyMessage?.level, AgencyMessageLevel.info);
    });
  });

  group('Flux temps réel', () {
    test('le snapshot de connexion apporte le message en cours', () async {
      final socket = _FakeSocket();
      final updates = <QueueUpdate>[];
      final subscription = _service(socket).watch(_ticket).listen(updates.add);

      socket.push({
        'type': 'queue_update',
        'ticket_number': 'A-003',
        'status': 'waiting',
        'position': 3,
        'agency_message': _broadcast(),
      });
      await _settle();

      expect(updates.last.snapshot.agencyMessage?.text, contains('guichet 2'));
      expect(updates.last.snapshot.agencyMessageKnown, isTrue);
      await subscription.cancel();
    });

    test('broadcast_message arrive en direct, puis son retrait l\'efface', () async {
      final socket = _FakeSocket();
      final updates = <QueueUpdate>[];
      final subscription = _service(socket).watch(_ticket).listen(updates.add);

      socket.push({
        'type': 'queue_update',
        'ticket_number': 'A-003',
        'status': 'waiting',
        'position': 3,
        'agency_message': null,
      });
      await _settle();
      expect(updates.last.snapshot.agencyMessage, isNull);

      socket.push(_broadcast(message: 'Coupure réseau, patientez.'));
      await _settle();
      expect(updates.last.snapshot.agencyMessage?.text, 'Coupure réseau, patientez.');
      // Le statut et la position ne bougent pas pour une annonce de salle.
      expect(updates.last.snapshot.position, 3);
      expect(updates.last.snapshot.status, QueueStatus.waiting);

      // Un `queue_update` partiel ne fait pas disparaître le message.
      socket.push({'type': 'queue_update', 'position': 2});
      await _settle();
      expect(updates.last.snapshot.agencyMessage, isNotNull);

      socket.push(_broadcast(message: null));
      await _settle();
      expect(updates.last.snapshot.agencyMessage, isNull);
      expect(updates.last.snapshot.agencyMessageKnown, isTrue);

      await subscription.cancel();
    });
  });

  group('agencyMessageFor', () {
    final message = AgencyMessage.fromJson(_broadcast())!;

    test('lit la copie locale tant que le flux ne s\'est pas prononcé', () {
      final ticket = _ticket.copyWith(agencyMessage: message);
      expect(agencyMessageFor(ticket, null), message);
      final silent = QueueSnapshot(
        ticketNumber: 'A-003',
        position: 3,
        estimatedMinutes: 9,
        status: QueueStatus.waiting,
        updatedAt: DateTime.now(),
      );
      expect(agencyMessageFor(ticket, silent), message);
    });

    test('le flux qui dit « aucun message » l\'emporte sur le cache', () {
      final ticket = _ticket.copyWith(agencyMessage: message);
      final cleared = QueueSnapshot(
        ticketNumber: 'A-003',
        position: 3,
        estimatedMinutes: 9,
        status: QueueStatus.waiting,
        updatedAt: DateTime.now(),
        agencyMessageKnown: true,
      );
      expect(agencyMessageFor(ticket, cleared), isNull);
    });

    test('un message expiré ou un ticket clos ne montrent rien', () {
      final expired = AgencyMessage.fromJson(
        _broadcast(expiresIn: const Duration(minutes: -1)),
      );
      expect(agencyMessageFor(_ticket.copyWith(agencyMessage: expired), null),
          isNull);
      expect(
        agencyMessageFor(
          _ticket.copyWith(agencyMessage: message, status: TicketStatus.done),
          null,
        ),
        isNull,
      );
    });
  });

  testWidgets('le bandeau affiche le message et l\'agence', (tester) async {
    final message = AgencyMessage.fromJson(_broadcast(level: 'urgent'))!;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: appSupportedLocales,
        home: Scaffold(
          body: AgencyMessageBanner(
            message: message,
            agencyName: 'Agence Centre',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Le guichet 2 ferme à 15 h.'), findsOneWidget);
    expect(find.textContaining('Message · Agence Centre'), findsOneWidget);
    expect(find.byIcon(Icons.priority_high_rounded), findsOneWidget);
    // Le minuteur d'expiration est annulé avec le widget.
    await tester.pumpWidget(const SizedBox());
  });
}
