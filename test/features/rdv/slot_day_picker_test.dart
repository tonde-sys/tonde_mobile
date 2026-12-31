import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/features/rdv/presentation/pages/booking_calendar_page.dart';
import 'package:tonde/features/rdv/presentation/widgets/slot_day_picker.dart';

import '../../helpers/screen.dart';

void main() {
  setUp(usePhoneSurfaceForEachTest);

  Widget host({
    required DateTime today,
    required DateTime selectedDate,
    void Function(DateTime)? onDateSelected,
    Future<DateTime?> Function(BuildContext, DateTime)? onOpenCalendar,
  }) {
    final picker = SlotDayPicker(
      today: today,
      selectedDate: selectedDate,
      availableDates: {DateTime(2026, 12, 28)},
      slots: const [],
      isLoading: false,
      onDateSelected: onDateSelected ?? (_) {},
      onSlotSelected: (_) {},
      onTakeOnSiteTicket: () {},
      onSubscribeAlert: () {},
      onRetry: () {},
      onOpenCalendar: onOpenCalendar,
    );
    return MaterialApp(
      locale: const Locale('fr'),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: appSupportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: picker,
        ),
      ),
    );
  }

  double listCenterX(WidgetTester tester) => tester
      .getCenter(
        find.descendant(
          of: find.byType(SlotDayPicker),
          matching: find.byType(ListView),
        ),
      )
      .dx;

  testWidgets(
    'au premier affichage, le jour choisi est centré avec passé à gauche et futur à droite',
    (tester) async {
      final today = DateTime(2026, 12, 27);
      await tester.pumpWidget(host(today: today, selectedDate: today));
      await tester.pump();

      final todayKey = find.byKey(const ValueKey('rdv-day-2026-12-27'));
      final pastKey = find.byKey(const ValueKey('rdv-day-2026-12-26'));
      final futureKey = find.byKey(const ValueKey('rdv-day-2026-12-28'));

      expect(todayKey, findsOneWidget);
      expect(pastKey, findsOneWidget);
      expect(futureKey, findsOneWidget);

      final center = listCenterX(tester);
      expect((tester.getCenter(todayKey).dx - center).abs(), lessThan(1.5));
      expect(tester.getCenter(pastKey).dx, lessThan(center));
      expect(tester.getCenter(futureKey).dx, greaterThan(center));
    },
  );

  testWidgets(
    'au toucher d\'un autre jour, la bande anime et le centre sur lui',
    (tester) async {
      final today = DateTime(2026, 12, 27);
      DateTime? tapped;
      await tester.pumpWidget(
        host(
          today: today,
          selectedDate: today,
          onDateSelected: (d) => tapped = d,
        ),
      );
      await tester.pump();

      final nextDayKey = find.byKey(const ValueKey('rdv-day-2026-12-28'));
      await tester.tap(nextDayKey);
      expect(tapped, DateTime(2026, 12, 28));

      // La parent widget de test reconstruit avec la nouvelle date sélectionnée.
      await tester.pumpWidget(
        host(today: today, selectedDate: DateTime(2026, 12, 28)),
      );
      await tester.pumpAndSettle();

      final center = listCenterX(tester);
      expect((tester.getCenter(nextDayKey).dx - center).abs(), lessThan(1.5));
    },
  );

  testWidgets(
    'la carte active est extensible et les autres restent compactes',
    (tester) async {
      final today = DateTime(2026, 12, 27);
      await tester.pumpWidget(host(today: today, selectedDate: today));
      await tester.pumpAndSettle();

      final activeSize = tester.getSize(
        find.byKey(const ValueKey('rdv-day-2026-12-27')),
      );
      final inactiveSize = tester.getSize(
        find.byKey(const ValueKey('rdv-day-2026-12-28')),
      );

      expect(activeSize.width, greaterThan(inactiveSize.width + 20));
      expect(activeSize.height, greaterThan(inactiveSize.height));
    },
  );

  testWidgets(
    'le mois affiché suit la sélection et les flèches changent de jour',
    (tester) async {
      final today = DateTime(2026, 12, 31);
      DateTime? selected;
      await tester.pumpWidget(
        host(
          today: today,
          selectedDate: today,
          onDateSelected: (d) => selected = d,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Décembre 2026'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('rdv-next-day-button')));
      expect(selected, DateTime(2027, 1, 1));

      await tester.pumpWidget(
        host(
          today: today,
          selectedDate: DateTime(2027, 1, 1),
          onDateSelected: (d) => selected = d,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Janvier 2027'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('rdv-prev-day-button')));
      expect(selected, DateTime(2026, 12, 31));
    },
  );

  testWidgets(
    'le bouton Voir le calendrier renvoie la date choisie à onDateSelected',
    (tester) async {
      final today = DateTime(2026, 12, 31);
      DateTime? selected;
      var opened = false;
      await tester.pumpWidget(
        host(
          today: today,
          selectedDate: today,
          onDateSelected: (d) => selected = d,
          onOpenCalendar: (context, initial) async {
            opened = true;
            expect(initial, DateTime(2026, 12, 31));
            return DateTime(2027, 1, 15);
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('rdv-open-calendar-button')));
      await tester.pumpAndSettle();

      expect(opened, isTrue);
      expect(selected, DateTime(2027, 1, 15));
    },
  );

  testWidgets('par défaut, Voir le calendrier pousse la page calendrier', (
    tester,
  ) async {
    final today = DateTime(2026, 12, 31);
    await tester.pumpWidget(
      ProviderScope(
        child: host(today: today, selectedDate: today),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('rdv-open-calendar-button')));
    await tester.pumpAndSettle();
    expect(find.byType(BookingCalendarPage), findsOneWidget);

    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(find.byType(BookingCalendarPage), findsNothing);
  });
}
