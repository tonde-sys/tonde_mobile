import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';
import 'package:tonde/features/tickets/presentation/ticket_status_display.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

const _ticket = Ticket(
  number: 'A-012',
  position: 4,
  estimatedMinutes: 8,
  organizationId: 'org-1',
  organizationName: 'Banque Horizon',
  agencyId: 'ag-1',
  agencyName: 'Agence Centre',
);

QueueSnapshot _snapshot(QueueStatus status, {int position = 4}) =>
    QueueSnapshot(
      ticketNumber: _ticket.number,
      position: position,
      estimatedMinutes: 8,
      status: status,
      updatedAt: DateTime(2026, 12, 10, 10),
    );

void main() {
  late AppLocalizations fr;

  setUpAll(() async {
    fr = await AppLocalizations.delegate.load(const Locale('fr'));
  });

  group('statut effectif', () {
    test('le flux prime sur l’enregistrement local', () {
      expect(
        effectiveQueueStatusOf(_ticket, _snapshot(QueueStatus.called)),
        QueueStatus.called,
      );
      expect(effectiveQueueStatusOf(_ticket, null), QueueStatus.waiting);
    });

    test('un ticket clos fait foi, même si le flux dit encore « appelé »', () {
      expect(
        effectiveQueueStatusOf(
          _ticket.copyWith(status: TicketStatus.done),
          _snapshot(QueueStatus.called),
        ),
        QueueStatus.done,
      );
    });

    test('rang inconnu : personne n’est « le prochain »', () {
      expect(isNextInLine(QueueStatus.waiting, 1), isTrue);
      expect(isNextInLine(QueueStatus.waiting, 0), isFalse);
      expect(isNextInLine(QueueStatus.waiting, 2), isFalse);
      expect(isNextInLine(QueueStatus.called, 1), isFalse);
    });
  });

  group('titre de l’accueil', () {
    test('chaque état a sa phrase, jamais « Bientôt votre tour »', () {
      final titles = {
        for (final status in QueueStatus.values)
          status: activeTicketHeadlineOf(fr, status, position: 4),
      };
      expect(titles[QueueStatus.waiting], 'Vous êtes dans la file');
      expect(titles[QueueStatus.called], "C'est votre tour");
      expect(titles[QueueStatus.inService], 'Vous êtes au guichet');
      expect(titles[QueueStatus.absent], 'Vous avez été marqué absent');
      expect(titles[QueueStatus.done], 'Votre passage est terminé');
      expect(titles.values, isNot(contains(fr.trackingEtaSoon)));
    });

    test('personne devant : « Vous êtes le prochain »', () {
      expect(
        activeTicketHeadlineOf(fr, QueueStatus.waiting, position: 1),
        'Vous êtes le prochain',
      );
    });
  });

  group('ligne « État »', () {
    test('en attente : pas de ligne, les mesures suffisent', () {
      expect(ticketStateValueOf(fr, QueueStatus.waiting), isNull);
      expect(ticketStateDetailOf(fr, QueueStatus.waiting), isNull);
    });

    test('appelé : valeur et consigne avec le guichet', () {
      expect(ticketStateValueOf(fr, QueueStatus.called), 'Appelé maintenant');
      expect(
        ticketStateDetailOf(fr, QueueStatus.called, counter: 'Guichet 3'),
        'Présentez-vous au Guichet 3 avec votre ticket.',
      );
      // Guichet pas encore transmis : la consigne reste utile.
      expect(
        ticketStateDetailOf(fr, QueueStatus.called),
        fr.trackingCalledBannerBody,
      );
    });

    test('au guichet, absent, terminé, annulé', () {
      expect(ticketStateValueOf(fr, QueueStatus.inService), 'Au guichet');
      expect(
        ticketStateDetailOf(fr, QueueStatus.inService, counter: 'Guichet 1'),
        'Prise en charge en cours au Guichet 1.',
      );
      expect(ticketStateValueOf(fr, QueueStatus.absent), 'Absent');
      expect(
        ticketStateDetailOf(fr, QueueStatus.absent),
        'Votre numéro a été appelé en votre absence.',
      );
      expect(ticketStateValueOf(fr, QueueStatus.done), fr.ticketServed);
      expect(
        ticketStateValueOf(
          fr,
          QueueStatus.done,
          closedAs: TicketStatus.cancelled,
        ),
        fr.historyCancelled,
      );
      expect(
        ticketStateDetailOf(
          fr,
          QueueStatus.done,
          closedAs: TicketStatus.cancelled,
        ),
        "Ce ticket n'est plus dans la file.",
      );
    });
  });
}
