import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/features/tickets/data/ticket_service_provider.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tracking/data/queue_tracking_service_provider.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';
import 'package:tonde/features/tracking/domain/queue_tracking_service.dart';
import 'package:tonde/features/tracking/presentation/widgets/call_takeover.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

import '../../helpers/fakes.dart';

const _ticket = Ticket(
  id: 't-9999',
  qrToken: 'tonde://ticket/T-9999?sig=DEMO',
  number: 'T-9999',
  position: 1,
  estimatedMinutes: 0,
  organizationId: 'org-4',
  organizationName: 'Clinique Espoir',
  agencyId: 'ag-4',
  agencyName: 'Agence Rohero',
);

QueueSnapshot _snapshot(
  QueueStatus status, {
  DateTime? presentBefore,
  bool absentWarning = false,
}) {
  return QueueSnapshot(
    ticketNumber: 'T-9999',
    position: 0,
    estimatedMinutes: null,
    status: status,
    updatedAt: DateTime(2026, 12, 6, 10),
    counterLabel: 'Guichet 4',
    qrPayload: 'tonde://ticket/T-9999?sig=DEMO',
    presentBefore: presentBefore,
    absentWarning: absentWarning,
  );
}

/// Flux piloté par le test : chaque `push` rejoue un message du serveur.
final class _DrivenTrackingService implements QueueTrackingService {
  final _controller = StreamController<QueueUpdate>();

  void push(QueueSnapshot snapshot) {
    _controller.add(
      QueueUpdate(snapshot: snapshot, source: QueueFeedSource.live),
    );
  }

  Future<void> close() => _controller.close();

  @override
  Stream<QueueUpdate> watch(Ticket ticket) => _controller.stream;
}

final _en = lookupAppLocalizations(const Locale('en'));

Future<void> _pump(
  WidgetTester tester,
  QueueTrackingService service, {
  Ticket? ticket = _ticket,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ticketServiceProvider.overrideWithValue(
          FakeTicketService(ticket: ticket),
        ),
        queueTrackingServiceProvider.overrideWithValue(service),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: appSupportedLocales,
        builder: (context, child) =>
            CallTakeoverHost(child: child ?? const SizedBox.shrink()),
        home: const Scaffold(body: Text('page-dessous')),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('un ticket en attente ne declenche aucun ecran d appel', (
    tester,
  ) async {
    await _pump(
      tester,
      StaticQueueTrackingService(snapshot: _snapshot(QueueStatus.waiting)),
    );

    expect(find.byType(CallTakeover), findsNothing);
    expect(find.text('page-dessous'), findsOneWidget);
  });

  testWidgets('sans ticket actif, rien ne s affiche', (tester) async {
    await _pump(
      tester,
      StaticQueueTrackingService(snapshot: _snapshot(QueueStatus.called)),
      ticket: null,
    );

    expect(find.byType(CallTakeover), findsNothing);
  });

  testWidgets('l appel recouvre l ecran : numero, guichet, QR, delai', (
    tester,
  ) async {
    await _pump(
      tester,
      StaticQueueTrackingService(
        snapshot: _snapshot(
          QueueStatus.called,
          presentBefore: DateTime.now().add(const Duration(minutes: 3)),
        ),
      ),
    );

    expect(find.byType(CallTakeover), findsOneWidget);
    expect(find.text(_en.trackingCalledBanner), findsOneWidget);
    expect(find.text('T-9999'), findsOneWidget);
    expect(find.text('Guichet 4'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.byIcon(Icons.timer_outlined), findsOneWidget);
    expect(find.textContaining(RegExp(r'^0[23]:[0-5]\d$')), findsOneWidget);
    // Overlay non dissipable (decision D-b) : aucune croix, aucun bouton.
    expect(find.byIcon(Icons.close), findsNothing);
    expect(
      find.descendant(
        of: find.byType(CallTakeover),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      ),
      findsNothing,
    );
    // Pas encore d'avertissement d'absence.
    expect(find.text(_en.notifReminderTitle), findsNothing);
  });

  testWidgets('sans echeance connue, pas de compte a rebours invente', (
    tester,
  ) async {
    // Cas du redemarrage : le snapshot de connexion dit « appele » mais ne
    // transporte pas l'heure limite.
    await _pump(
      tester,
      StaticQueueTrackingService(snapshot: _snapshot(QueueStatus.called)),
    );

    expect(find.byType(CallTakeover), findsOneWidget);
    expect(find.byIcon(Icons.timer_outlined), findsNothing);
  });

  testWidgets(
    'l avertissement s affiche, puis l ecran se ferme seul a la prise en charge',
    (tester) async {
      final service = _DrivenTrackingService();
      addTearDown(service.close);
      await _pump(tester, service);
      expect(find.byType(CallTakeover), findsNothing);

      service.push(
        _snapshot(
          QueueStatus.called,
          presentBefore: DateTime.now().add(const Duration(minutes: 3)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CallTakeover), findsOneWidget);

      service.push(
        _snapshot(
          QueueStatus.called,
          presentBefore: DateTime.now().add(const Duration(seconds: 60)),
          absentWarning: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(_en.notifReminderTitle), findsOneWidget);
      expect(find.text(_en.notifReminderBody('Guichet 4')), findsOneWidget);

      service.push(_snapshot(QueueStatus.inService));
      await tester.pumpAndSettle();
      expect(find.byType(CallTakeover), findsNothing);
      expect(find.text('page-dessous'), findsOneWidget);
    },
  );

  group('bouton retour Android', () {
    /// Application réelle en miniature : un routeur, une page poussée par-
    /// dessus l'accueil, et l'écran d'appel branché sur le dispatcher du
    /// routeur comme dans `TondeApp`.
    Future<GoRouter> pumpRouted(WidgetTester tester, QueueStatus status) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: Text('accueil')),
          ),
          GoRoute(
            path: '/suivi',
            builder: (_, _) => const Scaffold(body: Text('suivi')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ticketServiceProvider.overrideWithValue(
              FakeTicketService(ticket: _ticket),
            ),
            queueTrackingServiceProvider.overrideWithValue(
              StaticQueueTrackingService(snapshot: _snapshot(status)),
            ),
          ],
          child: MaterialApp.router(
            locale: const Locale('en'),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: appSupportedLocales,
            routerConfig: router,
            builder: (context, child) => CallTakeoverHost(
              backButtonDispatcher: router.backButtonDispatcher,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      unawaited(router.push('/suivi'));
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets('pendant l appel, le retour est absorbe', (tester) async {
      await pumpRouted(tester, QueueStatus.called);
      expect(find.byType(CallTakeover), findsOneWidget);

      final handled = await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // L'appui est consommé par l'écran d'appel : la navigation dessous ne
      // bouge pas, et l'écran d'appel reste affiché.
      expect(handled, isTrue);
      expect(find.byType(CallTakeover), findsOneWidget);
      expect(find.text('suivi'), findsOneWidget);
      expect(find.text('accueil'), findsNothing);
    });

    testWidgets('sans appel, le retour navigue normalement', (tester) async {
      await pumpRouted(tester, QueueStatus.waiting);
      expect(find.byType(CallTakeover), findsNothing);
      expect(find.text('suivi'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('accueil'), findsOneWidget);
      expect(find.text('suivi'), findsNothing);
    });
  });
}
