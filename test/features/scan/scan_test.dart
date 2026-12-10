import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/features/scan/data/ticket_lookup_service.dart';
import 'package:tonde/features/scan/domain/qr_token.dart';
import 'package:tonde/features/scan/domain/scanned_ticket.dart';
import 'package:tonde/features/scan/presentation/scanned_ticket_page.dart';
import 'package:go_router/go_router.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/features/tickets/data/ticket_service_provider.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';
import 'package:tonde/features/tickets/domain/ticket_service.dart';
import 'package:tonde/features/tracking/data/queue_tracking_service_provider.dart';

import '../../helpers/fakes.dart';

const _uuid = '3f2b8c1e-9a4d-4e6f-8b7a-1c2d3e4f5a6b';

final class _FakeLookup implements TicketLookupService {
  _FakeLookup(this.result);

  final Object result;
  int calls = 0;

  @override
  Future<ScannedTicket> lookup(String qrToken) async {
    calls++;
    final value = result;
    if (value is ScannedTicket) {
      return value;
    }
    throw value;
  }
}

Widget _app(TicketLookupService lookup, {FakeTicketService? tickets}) =>
    ProviderScope(
  overrides: [
    ticketLookupServiceProvider.overrideWithValue(lookup),
    ticketServiceProvider.overrideWithValue(tickets ?? FakeTicketService()),
    queueTrackingServiceProvider.overrideWithValue(
      StaticQueueTrackingService(),
    ),
  ],
  child: const MaterialApp(
    locale: Locale('en'),
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: appSupportedLocales,
    home: ScannedTicketPage(token: _uuid),
  ),
);

void main() {
  group('extractQrToken', () {
    test('accepte le jeton nu, en minuscules', () {
      expect(extractQrToken(_uuid.toUpperCase()), _uuid);
      expect(extractQrToken('  $_uuid\n'), _uuid);
    });

    test('retrouve le jeton dans une adresse', () {
      expect(
        extractQrToken('https://api.tonde.bi/api/v1/tickets/qr/$_uuid'),
        _uuid,
      );
      expect(
        extractQrToken('https://tonde.bi/t?token=abcdefghijklmnop1234'),
        'abcdefghijklmnop1234',
      );
    });

    test("refuse ce qui n'est pas un ticket", () {
      expect(extractQrToken(null), isNull);
      expect(extractQrToken(''), isNull);
      expect(extractQrToken('https://example.com/menu'), isNull);
      expect(extractQrToken('BEGIN:VCARD Jean'), isNull);
      expect(extractQrToken('court'), isNull);
    });
  });

  group('ScannedTicket.fromJson', () {
    test('lit la réponse publique du backend', () {
      final ticket = ScannedTicket.fromJson({
        'number': 'B-145',
        'status': 'waiting',
        'position': 5,
        'total_in_queue': 12,
        'estimated_wait_minutes': 18,
        'service_name': 'Dépôts',
        'branch_name': 'Agence Rohero',
        'counter_name': null,
      })!;
      expect(ticket.number, 'B-145');
      expect(ticket.status, TicketStatus.waiting);
      expect(ticket.peopleAhead, 4);
      expect(ticket.estimatedMinutes, 18);
      expect(ticket.counterName, isNull);
    });

    test('accepte une réponse enveloppée et refuse un numéro absent', () {
      expect(
        ScannedTicket.fromJson({
          'data': {'number': 'A-1', 'status': 'called', 'position': 0},
        })?.number,
        'A-1',
      );
      expect(ScannedTicket.fromJson({'status': 'waiting'}), isNull);
      expect(ScannedTicket.fromJson('oups'), isNull);
    });

    test('un ETA absent reste absent', () {
      final ticket = ScannedTicket.fromJson({
        'number': 'A-2',
        'status': 'waiting',
        'position': 1,
      })!;
      expect(ticket.estimatedMinutes, isNull);
      expect(ticket.peopleAhead, 0);
    });
  });

  group('ScannedTicketPage', () {
    testWidgets("affiche le ticket et dit honnêtement qu'il est en lecture "
        'seule', (tester) async {
      await tester.pumpWidget(
        _app(
          _FakeLookup(
            const ScannedTicket(
              number: 'B-145',
              status: TicketStatus.waiting,
              position: 5,
              estimatedMinutes: 18,
              serviceName: 'Dépôts',
              branchName: 'Agence Rohero',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('B-145'), findsOneWidget);
      expect(find.text('Dépôts · Agence Rohero'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('people ahead of you'), findsOneWidget);
      expect(find.text('18 min'), findsOneWidget);
      expect(find.textContaining('Read-only'), findsOneWidget);
      expect(find.text('Scan another ticket'), findsOneWidget);
    });

    testWidgets('ticket inconnu ou expiré : un message clair', (tester) async {
      final lookup = _FakeLookup(const ScannedTicketNotFound());
      await tester.pumpWidget(_app(lookup));
      await tester.pumpAndSettle();

      expect(find.text('Ticket not found'), findsOneWidget);
      expect(find.text('Scan another ticket'), findsOneWidget);
      expect(lookup.calls, 1, reason: 'pas de relance automatique');
    });

    testWidgets('panne réseau : on peut réessayer', (tester) async {
      final lookup = _FakeLookup(StateError('réseau'));
      await tester.pumpWidget(_app(lookup));
      await tester.pumpAndSettle();

      expect(find.text('Retry'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(lookup.calls, 2);
    });
  });

  group('Ticket papier rattachable', () {
    const paper = ScannedTicket(
      number: 'P-042',
      status: TicketStatus.waiting,
      position: 3,
      estimatedMinutes: 9,
      issuedOnPaper: true,
      claimable: true,
    );

    /// Application minimale avec routeur : le rattachement réussi ouvre le
    /// suivi du ticket.
    Widget routed(FakeTicketService tickets, ScannedTicket scanned) {
      final router = GoRouter(
        initialLocation: AppRoutes.scannedTicketPath(_uuid),
        routes: [
          GoRoute(
            path: AppRoutes.scannedTicket,
            builder: (context, state) =>
                ScannedTicketPage(token: state.pathParameters['token']!),
          ),
          GoRoute(
            path: AppRoutes.queueTracking,
            builder: (context, state) =>
                const Scaffold(body: Text('suivi-du-ticket')),
          ),
          GoRoute(
            path: AppRoutes.scan,
            builder: (context, state) => const Scaffold(body: Text('scan')),
          ),
        ],
      );
      return ProviderScope(
        overrides: [
          ticketLookupServiceProvider.overrideWithValue(_FakeLookup(scanned)),
          ticketServiceProvider.overrideWithValue(tickets),
          queueTrackingServiceProvider.overrideWithValue(
            StaticQueueTrackingService(),
          ),
        ],
        child: MaterialApp.router(
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: appSupportedLocales,
          routerConfig: router,
        ),
      );
    }

    Future<void> tapClaim(WidgetTester tester) async {
      final button = find.text('Add to my account');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    test('lit source et claimable, et garde le jeton', () {
      final ticket = ScannedTicket.fromJson({
        'number': 'P-042',
        'status': 'waiting',
        'position': 3,
        'source': 'paper',
        'claimable': true,
      }, qrToken: _uuid)!;
      expect(ticket.issuedOnPaper, isTrue);
      expect(ticket.claimable, isTrue);
      expect(ticket.qrToken, _uuid);

      // Serveur antérieur : ni source ni claimable, donc rien à rattacher.
      final old = ScannedTicket.fromJson({'number': 'B-1', 'status': 'waiting'})!;
      expect(old.issuedOnPaper, isFalse);
      expect(old.claimable, isFalse);
    });

    testWidgets('un papier libre propose « Ajouter à mon compte »', (
      tester,
    ) async {
      final tickets = FakeTicketService();
      await tester.pumpWidget(routed(tickets, paper));
      await tester.pumpAndSettle();

      expect(find.textContaining('Read-only'), findsNothing);
      await tapClaim(tester);

      expect(tickets.claims, [_uuid]);
      expect(find.text('suivi-du-ticket'), findsOneWidget);
    });

    testWidgets('déjà un ticket suivi : on le dit et on propose de l\'ouvrir', (
      tester,
    ) async {
      final tickets = FakeTicketService(
        ticket: const Ticket(
          id: 't-1',
          number: 'A-007',
          position: 2,
          estimatedMinutes: 4,
          organizationId: 'org-1',
          organizationName: 'Banque Horizon',
          agencyId: 'ag-1',
          agencyName: 'Agence Centre',
          qrToken: 'autre-qr',
        ),
      );
      await tester.pumpWidget(routed(tickets, paper));
      await tester.pumpAndSettle();

      await tapClaim(tester);

      expect(find.textContaining('A-007'), findsOneWidget);
      expect(find.text('Open my ticket'), findsOneWidget);
      expect(find.text('suivi-du-ticket'), findsNothing);
    });

    testWidgets('papier déjà rattaché : refus expliqué', (tester) async {
      final tickets = FakeTicketService()
        ..claimError = const TicketNotClaimableException(
          ClaimRefusal.notClaimable,
        );
      await tester.pumpWidget(routed(tickets, paper));
      await tester.pumpAndSettle();

      await tapClaim(tester);

      expect(find.textContaining('can no longer be added'), findsOneWidget);
    });

    testWidgets('mon propre ticket scanné : pas de bouton d\'ajout', (
      tester,
    ) async {
      final tickets = FakeTicketService(
        ticket: const Ticket(
          id: 't-1',
          number: 'P-042',
          position: 3,
          estimatedMinutes: 9,
          organizationId: 'org-1',
          organizationName: 'Banque Horizon',
          agencyId: 'ag-1',
          agencyName: 'Agence Centre',
          qrToken: _uuid,
        ),
      );
      await tester.pumpWidget(routed(tickets, paper));
      await tester.pumpAndSettle();

      expect(find.text('Add to my account'), findsNothing);
      expect(find.textContaining('This is your ticket'), findsOneWidget);
    });

    testWidgets('un papier non rattachable reste en lecture seule', (
      tester,
    ) async {
      await tester.pumpWidget(
        routed(
          FakeTicketService(),
          const ScannedTicket(
            number: 'P-043',
            status: TicketStatus.waiting,
            position: 4,
            issuedOnPaper: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Add to my account'), findsNothing);
      expect(find.textContaining('already linked'), findsOneWidget);
    });
  });

  test("le service de démonstration est stable et simule l'expiration", () async {
    const mock = MockTicketLookupService(latency: Duration.zero);
    final first = await mock.lookup(_uuid);
    final again = await mock.lookup(_uuid);
    expect(first.number, again.number);
    await expectLater(
      mock.lookup('expired-token-123456'),
      throwsA(isA<ScannedTicketNotFound>()),
    );
  });
}
