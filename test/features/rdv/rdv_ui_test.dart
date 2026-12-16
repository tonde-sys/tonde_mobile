import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/app/theme/app_colors.dart';
import 'package:tonde/app/theme/tonde_colors.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/presentation/widgets/rdv_ui.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Habille un widget du nécessaire pour lire les libellés localisés en
/// français.
Widget _host(Widget child) => MaterialApp(
      locale: const Locale('fr'),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: appSupportedLocales,
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  group('RdvStatus', () {
    testWidgets('chaque statut affiche son libellé localisé', (tester) async {
      const labels = <BookingStatus, String>{
        BookingStatus.pending: 'En attente',
        BookingStatus.confirmed: 'Confirmé',
        BookingStatus.completed: 'Terminé',
        BookingStatus.cancelled: 'Annulé',
        BookingStatus.absent: 'Absent',
      };
      for (final entry in labels.entries) {
        await tester.pumpWidget(
          _host(
            RdvStatusBadge(
              status: entry.key,
              l10n: lookupAppLocalizations(const Locale('fr')),
            ),
          ),
        );
        expect(find.text(entry.value), findsOneWidget);
      }
    });

    test('les statuts terminaux lisent TondeColors, pas de copie en dur', () {
      final light = ColorScheme.fromSeed(seedColor: AppColors.primary);
      final dark = ColorScheme.fromSeed(
        seedColor: TondeColors.brand,
        brightness: Brightness.dark,
      );
      expect(
        RdvStatus.color(BookingStatus.completed, light),
        TondeColors.success,
      );
      expect(
        RdvStatus.color(BookingStatus.pending, dark),
        TondeColors.warning,
      );
      expect(
        RdvStatus.color(BookingStatus.cancelled, light),
        TondeColors.danger,
      );
      expect(RdvStatus.color(BookingStatus.absent, dark), TondeColors.absent);
    });

    test('le fond du badge est un teintage de la couleur du statut', () {
      final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary);
      expect(
        RdvStatus.bg(BookingStatus.completed, scheme),
        RdvStatus.color(BookingStatus.completed, scheme).withValues(
              alpha: 0.12,
            ),
      );
    });
  });

  group('RdvInfoLine', () {
    testWidgets('affiche libellé et valeur', (tester) async {
      await tester.pumpWidget(
        _host(const RdvInfoLine(label: 'Durée', value: '30 min')),
      );

      expect(find.text('Durée'), findsOneWidget);
      expect(find.text('30 min'), findsOneWidget);
    });
  });

  group('RdvTapCard', () {
    testWidgets('répond au tap', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          RdvTapCard(
            onTap: () => taps++,
            child: const SizedBox(width: 100, height: 60),
          ),
        ),
      );

      await tester.tap(find.byType(RdvTapCard));
      expect(taps, 1);
    });
  });
}
