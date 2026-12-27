import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/features/rdv/presentation/widgets/slot_day_picker.dart';

import '../../helpers/screen.dart';

void main() {
  setUp(usePhoneSurfaceForEachTest);

  Widget host({
    required DateTime today,
    required DateTime selectedDate,
    void Function(DateTime)? onDateSelected,
  }) {
    return MaterialApp(
      locale: const Locale('fr'),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: appSupportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: SlotDayPicker(
            today: today,
            selectedDate: selectedDate,
            availableDates: const {},
            slots: const [],
            isLoading: false,
            onDateSelected: onDateSelected ?? (_) {},
            onSlotSelected: (_) {},
            onTakeOnSiteTicket: () {},
            onSubscribeAlert: () {},
            onRetry: () {},
          ),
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
}
