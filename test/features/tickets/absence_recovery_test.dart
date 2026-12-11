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
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';
import 'package:tonde/features/tickets/presentation/widgets/absent_recovery_notice.dart';
import 'package:tonde/features/tracking/data/websocket_queue_tracking_service.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';
import 'package:tonde/features/tracking/domain/queue_tracking_service.dart';

const _ticket = Ticket(
  id: 't-9999',
  number: 'T-9999',
  position: 3,
  estimatedMinutes: 6,
  organizationId: 'org-4',
  organizationName: 'Clinique Espoir',
  agencyId: 'ag-4',
  agencyName: 'Agence Rohero',
);

Ticket _absent({
  int missedCount = 1,
  int missedLimit = 2,
  bool? recoveryAllowed = true,
  DateTime? recoveryExpiresAt,
}) => _ticket.copyWith(
  status: TicketStatus.absent,
  missedCount: missedCount,
  missedLimit: missedLimit,
  recoveryAllowed: recoveryAllowed,
  recoveryExpiresAt: recoveryExpiresAt,
);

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

  void push(Object payload) => _controller.add(payload);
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

ApiClient _client() {
  final tokens = AuthTokenStore(_MemorySecureStore())
    ..setAccessToken('jeton-de-test');
  return ApiClient(dio: Dio(), tokens: tokens);
}

AppConfig _config() => AppConfig.parse(
  environmentName: 'dev',
  apiBaseUrlRaw: 'https://api.tonde.app',
  enableHttpLogging: false,
);

void main() {
  group('Droit de reprise', () {
    test('le serveur qui refuse le retour ferme la reprise', () {
      final refused = _absent(missedCount: 2, recoveryAllowed: false);
      expect(refused.canResume, isFalse);
      expect(refused.recoveryRefused, isTrue);
      expect(refused.isLastChance, isFalse);
    });

    test('dernière chance : une absence de plus atteindrait le plafond', () {
      expect(_absent().isLastChance, isTrue);
      expect(_absent(missedCount: 0, missedLimit: 3).isLastChance, isFalse);
      // Plafond inconnu (serveur antérieur) : rien n'est annoncé.
      expect(_absent(missedLimit: 0).isLastChance, isFalse);
      expect(_absent(recoveryAllowed: null).canResume, isTrue);
    });

    test('le ticket serveur et le cache portent le droit de reprise', () {
      final ticket = ticketFromBackend({
        'id': 't-1',
        'number': 'A-001',
        'status': 'absent',
        'missed_count': 1,
        'missed_limit': 2,
        'recovery_allowed': true,
        'recovery_expires_at': '2026-12-08T10:30:00+00:00',
      })!;
      expect(ticket.recoveryAllowed, isTrue);
      expect(ticket.missedLimit, 2);

      final reread = ticketFromJson(ticketToJson(ticket))!;
      expect(reread.recoveryAllowed, isTrue);
      expect(reread.missedLimit, 2);
      expect(reread, ticket);
    });
  });

  group('Flux en direct', () {
    test('ticket_absent transporte la fenêtre et le droit de reprise', () async {
      final socket = _FakeSocket();
      final service = WebSocketQueueTrackingService(
        config: _config(),
        client: _client(),
        connect: (_) => socket,
      );
      final update = service.watch(_ticket).first;

      socket.push(
        jsonEncode({
          'type': 'ticket_absent',
          'ticket_id': 't-9999',
          'missed_count': 1,
          'missed_limit': 2,
          'recovery_allowed': true,
          'recovery_expires_at': '2026-12-08T10:30:00+00:00',
        }),
      );

      final snapshot = (await update).snapshot;
      expect(snapshot.status, QueueStatus.absent);
      expect(snapshot.recoveryExpiresAt, DateTime.utc(2026, 12, 8, 10, 30));
      expect(snapshot.recoveryAllowed, isTrue);
      expect(snapshot.missedCount, 1);
      expect(snapshot.missedLimit, 2);
    });

    test(
      'remis en file au guichet : le rang poussé repasse le ticket en attente',
      () async {
        final socket = _FakeSocket();
        final service = WebSocketQueueTrackingService(
          config: _config(),
          client: _client(),
          connect: (_) => socket,
        );
        final updates = service.watch(_ticket).take(3).toList();

        socket
          ..push(jsonEncode({'type': 'ticket_absent', 'ticket_id': 't-9999'}))
          // Serveur antérieur : le rang arrive sans statut.
          ..push(
            jsonEncode({
              'type': 'queue_update',
              'ticket_id': 't-9999',
              'position': 4,
              'total_in_queue': 9,
            }),
          )
          ..push(
            jsonEncode({
              'type': 'your_turn',
              'ticket_id': 't-9999',
              'counter_name': 'Guichet 2',
              'timeout_seconds': 180,
            }),
          );

        final statuses = (await updates).map((u) => u.snapshot.status).toList();
        expect(statuses, [
          QueueStatus.absent,
          QueueStatus.waiting,
          QueueStatus.called,
        ]);
      },
    );

    test('un transfert relit le ticket tout de suite', () async {
      final socket = _FakeSocket();
      var polls = 0;
      final service = WebSocketQueueTrackingService(
        config: _config(),
        client: _client(),
        connect: (_) => socket,
        pollOverride: (ticket) async {
          polls++;
          return {
            'number': 'C-012',
            'status': 'waiting',
            'position': 4,
          };
        },
      );
      final updates = <QueueUpdate>[];
      final subscription = service.watch(_ticket).listen(updates.add);

      socket.push(
        jsonEncode({
          'type': 'ticket_transferred',
          'ticket_id': 't-9999',
          'ticket_number': 'C-012',
          'service_name': 'Caisse',
          'position': 4,
        }),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(polls, 1);
      expect(updates.last.snapshot.ticketNumber, 'C-012');
      expect(updates.last.snapshot.position, 4);
      expect(updates.last.source, QueueFeedSource.live);
      await subscription.cancel();
    });

    test('une annulation serveur n est pas un service rendu', () {
      final cancelled = QueueSnapshot.fromJson({
        'number': 'T-9999',
        'status': 'cancelled',
      });
      expect(cancelled.status, QueueStatus.done);
      expect(cancelled.cancelled, isTrue);

      final served = QueueSnapshot.fromJson({
        'number': 'T-9999',
        'status': 'done',
      });
      expect(served.cancelled, isFalse);
    });

    test('la fenêtre de reprise disparaît hors de l absence', () {
      final absent = QueueSnapshot.fromJson({
        'ticket_number': 'T-9999',
        'status': 'absent',
        'recovery_expires_at': '2026-12-08T10:30:00Z',
        'recovery_allowed': true,
      });
      final back = QueueSnapshot.fromJson({
        'ticket_number': 'T-9999',
        'status': 'waiting',
      }, previous: absent);
      expect(absent.recoveryExpiresAt, isNotNull);
      expect(back.recoveryExpiresAt, isNull);
      expect(back.recoveryAllowed, isNull);
    });
  });

  group('Encart d absence', () {
    Future<void> pump(WidgetTester tester, Widget child) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: appSupportedLocales,
          home: Scaffold(body: child),
        ),
      );
      await tester.pump();
    }

    testWidgets('compte à rebours à la seconde et dernière chance',
        (tester) async {
      final now = DateTime(2026, 12, 8, 10);
      await pump(
        tester,
        AbsentRecoveryNotice(
          ticket: _absent(
            recoveryExpiresAt: now.add(const Duration(minutes: 12, seconds: 4)),
          ),
          now: () => now,
        ),
      );

      expect(
        find.text('Encore 12:04 pour reprendre votre place'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Dernière chance : une nouvelle absence annulera votre ticket.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('retour refusé : il ne reste qu à annuler', (tester) async {
      await pump(
        tester,
        AbsentRecoveryNotice(
          ticket: _absent(missedCount: 2, recoveryAllowed: false),
        ),
      );

      expect(find.textContaining('Absences répétées'), findsOneWidget);
      expect(find.textContaining('Encore'), findsNothing);
    });
  });
}
