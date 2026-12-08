import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/features/dashboard/presentation/widgets/pending_sync_chip.dart';
import 'package:tonde/features/tickets/data/ticket_service_provider.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';
import 'package:tonde/features/tickets/presentation/widgets/qr_fullscreen.dart';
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
  TicketPassVariant variant = TicketPassVariant.issued,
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
        home: Scaffold(body: TicketPass(ticket: current, variant: variant)),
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
    // Juste après la prise : la sortie mène à l'accueil, jamais vers un
    // écran identique.
    expect(find.text('Voir les détails'), findsNothing);
    expect(find.text("Retour à l'accueil"), findsOneWidget);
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

  testWidgets('apres la prise, le pass porte la marque et une sortie', (
    tester,
  ) async {
    await _pumpPass(tester);

    expect(find.text('TONDE'), findsOneWidget);
    expect(find.byType(BackButtonIcon), findsNothing);
    expect(find.text("Retour à l'accueil"), findsOneWidget);
  });

  testWidgets('dans l onglet : la marque, sans bouton de sortie', (
    tester,
  ) async {
    await _pumpPass(tester, variant: TicketPassVariant.tab);

    expect(find.text('TONDE'), findsOneWidget);
    expect(find.byType(BackButtonIcon), findsNothing);
    expect(find.text("Retour à l'accueil"), findsNothing);
    expect(find.text('Voir les détails'), findsNothing);
  });

  testWidgets('en detail : retour sans marque, et les infos de suivi', (
    tester,
  ) async {
    await _pumpPass(
      tester,
      variant: TicketPassVariant.details,
      snapshot: QueueSnapshot(
        ticketNumber: 'B-145',
        position: 5,
        estimatedMinutes: 12,
        status: QueueStatus.waiting,
        updatedAt: DateTime(2026, 12, 6, 10, 50),
        counterLabel: 'Guichet 03',
        calledNumber: 'B-140',
        qrPayload: 'signed-token',
        totalInQueue: 8,
        pausedCounters: const [CounterPauseInfo(name: 'Guichet 05')],
      ),
    );

    // Ni logo, ni nom, ni slogan : juste la flèche de retour.
    expect(find.text('TONDE'), findsNothing);
    expect(find.byType(BackButtonIcon), findsOneWidget);
    // On est déjà sur le détail : pas de bouton vers lui-même.
    expect(find.text('Voir les détails'), findsNothing);
    expect(find.text("Retour à l'accueil"), findsNothing);
    // Le pass reste complet…
    expect(find.text('B-145'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('Annuler le ticket'), findsOneWidget);
    // … avec ce que l'ancien écran de détail apportait.
    expect(find.text('Numéro appelé'), findsOneWidget);
    expect(find.text('B-140'), findsOneWidget);
    expect(find.text('Guichet 05 est en pause.'), findsOneWidget);
    expect(find.text('Mis à jour à 10:50'), findsOneWidget);
    // 10:50 + 12 min = 11:02, arrondi aux 5 minutes supérieures.
    expect(find.text('Passage prévu vers 11:05'), findsOneWidget);
    expect(find.byType(RefreshIndicator), findsOneWidget);
  });

  testWidgets('sans estimation, aucune heure de passage n est inventee', (
    tester,
  ) async {
    await _pumpPass(
      tester,
      snapshot: QueueSnapshot(
        ticketNumber: 'B-145',
        position: 5,
        estimatedMinutes: null,
        status: QueueStatus.waiting,
        updatedAt: DateTime(2026, 12, 6, 10, 50),
        qrPayload: 'signed-token',
      ),
    );

    expect(find.textContaining('Passage prévu'), findsNothing);
  });

  testWidgets('toucher le QR l ouvre en plein ecran, un toucher le ferme', (
    tester,
  ) async {
    await _pumpPass(tester);

    expect(find.bySemanticsLabel(RegExp('Agrandir le QR code')), findsOneWidget);
    await tester.tap(find.byType(QrImageView));
    await tester.pumpAndSettle();

    expect(find.byType(QrFullscreenPage), findsOneWidget);
    expect(find.text('Pass de validation'), findsOneWidget);
    // Le QR plein écran porte la même donnée signée que le pass.
    final big = tester.widget<QrImageView>(
      find.descendant(
        of: find.byType(QrFullscreenPage),
        matching: find.byType(QrImageView),
      ),
    );
    expect(big.size, greaterThan(132));

    await tester.tap(
      find.descendant(
        of: find.byType(QrFullscreenPage),
        matching: find.byIcon(Icons.close),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(QrFullscreenPage), findsNothing);
    expect(find.byType(QrImageView), findsOneWidget);
  });

  testWidgets('un ticket local s affiche sans flux, depuis le telephone', (
    tester,
  ) async {
    // Ticket pris hors ligne : aucun flux n'est ouvert, tout vient du ticket
    // enregistré localement.
    await _pumpPass(
      tester,
      ticket: _ticket.copyWith(pendingSync: true),
      variant: TicketPassVariant.details,
    );

    expect(find.text('B-145'), findsOneWidget);
    expect(find.text('Banque • Agence Centre-ville'), findsOneWidget);
    expect(find.text('Dépôt et retrait'), findsOneWidget);
    expect(find.text('Suivi en attente'), findsOneWidget);
  });
}
