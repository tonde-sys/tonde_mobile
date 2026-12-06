import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/features/dashboard/presentation/widgets/pending_sync_chip.dart';
import 'package:tonde/features/tickets/data/ticket_service_provider.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';
import 'package:tonde/features/tickets/presentation/widgets/ticket_pass.dart';
import 'package:tonde/features/tracking/data/queue_tracking_service_provider.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';

import '../../helpers/fakes.dart';

final _ticket = Ticket(
  number: 'B-145',
  position: 5,
  estimatedMinutes: 12,
  organizationId: 'org-1',
  organizationName: 'Banque',
  agencyId: 'ag-1',
  agencyName: 'Agence Centre-ville',
  serviceName: 'Dépôt et retrait',
  qrToken: 'signed-token',
  issuedAt: DateTime(2026, 12, 6, 10, 42),
);

Future<void> _pumpPass(
  WidgetTester tester, {
  Ticket? ticket,
  QueueSnapshot? snapshot,
}) async {
  final current = ticket ?? _ticket;
  final container = ProviderContainer(
    overrides: [
      ticketServiceProvider.overrideWithValue(
        FakeTicketService(ticket: current),
      ),
      queueTrackingServiceProvider.overrideWithValue(
        StaticQueueTrackingService(
          snapshot:
              snapshot ??
              QueueSnapshot(
                ticketNumber: current.number,
                position: 5,
                estimatedMinutes: 12,
                status: QueueStatus.waiting,
                updatedAt: DateTime.now(),
                counterLabel: 'Guichet 03',
                qrPayload: 'signed-token',
                totalInQueue: 8,
              ),
        ),
      ),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: appSupportedLocales,
        home: Scaffold(body: TicketPass(ticket: current)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('le pass affiche le coupon complet et la progression du flux', (
    tester,
  ) async {
    await _pumpPass(tester);

    expect(find.text('Votre ticket'), findsOneWidget);
    expect(find.text('En direct'), findsOneWidget);
    expect(find.text('B-145'), findsOneWidget);
    expect(find.text('EN ATTENTE'), findsOneWidget);
    expect(find.text('Banque • Agence Centre-ville'), findsOneWidget);
    expect(find.text('Dépôt et retrait'), findsOneWidget);
    expect(find.textContaining('Pris à'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);

    expect(find.text('Votre progression'), findsOneWidget);
    expect(find.text('4'), findsWidgets);
    expect(find.text('personnes avant vous'), findsOneWidget);
    expect(find.text('Guichet 03'), findsOneWidget);
    expect(find.text('Voir les détails'), findsOneWidget);
    expect(find.text('Annuler le ticket'), findsOneWidget);
  });

  testWidgets('un ticket hors ligne n affiche ni QR ni statut direct', (
    tester,
  ) async {
    final pending = _ticket.copyWith(pendingSync: true, qrToken: null);
    await _pumpPass(tester, ticket: pending);

    expect(find.byType(PendingSyncChip), findsOneWidget);
    expect(find.byType(QrImageView), findsNothing);
    expect(find.text('Suivi en attente'), findsOneWidget);
  });

  testWidgets('un ticket servi ne laisse pas croire à une file à attendre', (
    tester,
  ) async {
    await _pumpPass(
      tester,
      ticket: _ticket.copyWith(status: TicketStatus.done),
    );

    expect(find.text('TERMINÉ'), findsOneWidget);
    expect(find.text('Votre progression'), findsNothing);
    expect(find.text('Prendre un ticket'), findsOneWidget);
    expect(find.text('Annuler le ticket'), findsNothing);
  });
}
