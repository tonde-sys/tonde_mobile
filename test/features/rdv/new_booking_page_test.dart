import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/features/auth/domain/user.dart';
import 'package:tonde/features/organizations/data/repositories/mock_organization_repository.dart';
import 'package:tonde/features/organizations/data/repositories/organization_repository_provider.dart';
import 'package:tonde/features/rdv/data/booking_service_provider.dart';
import 'package:tonde/features/rdv/data/mock_booking_service.dart';
import 'package:tonde/features/rdv/data/mock_slot_service.dart';
import 'package:tonde/features/rdv/data/slot_service_provider.dart';
import 'package:tonde/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tonde/features/rdv/presentation/controllers/booking_flow_controller.dart';
import 'package:tonde/features/rdv/presentation/pages/new_booking_page.dart';

import '../../helpers/fakes.dart';
import '../../helpers/screen.dart';

const _user = User(
  id: 'u-rdv-page',
  name: 'Jospin Kanani',
  email: 'jospin@example.com',
  organization: 'org-horizon',
);

List<Override> _overrides() => [
  organizationRepositoryProvider.overrideWithValue(
    MockOrganizationRepository(latency: Duration.zero),
  ),
  authServiceProvider.overrideWithValue(FakeAuthService(current: _user)),
  slotServiceProvider.overrideWithValue(MockSlotService(latency: Duration.zero)),
  bookingServiceProvider.overrideWithValue(
    MockBookingService(latency: Duration.zero),
  ),
];

Future<void> _pumpPage(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: _overrides(),
      child: MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: appSupportedLocales,
        home: const Scaffold(
          body: _LoadingHost(child: NewBookingPage()),
        ),
      ),
    ),
  );
  // authControllerProvider est async :
  // - 1er pump : l'identité se résout.
  // - 2e pump : loadAgencies (async, latency zéro) met à jour le state.
  // - pumpAndSettle : stabilise le widget avec les agences chargées.
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

/// Host de test : suit l'identité async et déclenche loadAgencies dès que
/// l'organisation est connue. Permet de tester le flux de réservation de
/// manière déterministe, indépendamment du timing async du widget.
class _LoadingHost extends ConsumerWidget {
  const _LoadingHost({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    if (auth.value?.organization != null) {
      Future.microtask(() {
        final st = ref.read(bookingFlowControllerProvider);
        if (st.agencies.isEmpty && !st.isLoadingAgencies) {
          ref.read(bookingFlowControllerProvider.notifier).loadAgencies();
        }
      });
    }
    return child;
  }
}

/// Fait défiler la page jusqu'à l'étape 3 (créneaux).
///
/// La page est une `ListView` paresseuse : sur une surface de téléphone
/// (390×844), la section des créneaux est sous la ligne de flottaison et n'est
/// pas construite tant qu'on n'a pas défilé. Sans ce défilement, les tests
/// cherchent des widgets qui n'existent pas encore dans l'arbre.
Future<void> _scrollToSlots(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('09:00'),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(usePhoneSurfaceForEachTest);

  testWidgets('le flux complet : agences → services → créneaux → confirmation',
      (WidgetTester tester) async {
    await _pumpPage(tester);

    // Étape 1 : agences chargées.
    expect(find.text('Agence Bujumbura Centre'), findsOneWidget);

    // Sélection de la première agence.
    await tester.tap(find.text('Agence Bujumbura Centre'));
    await tester.pumpAndSettle();

    // Étape 2 : services de l'agence.
    expect(find.text('Ouverture de compte'), findsOneWidget);

    await tester.tap(find.text('Ouverture de compte'));
    await tester.pumpAndSettle();

    // Étape 3 : créneaux du jour (sous la ligne de flottaison sur téléphone).
    await _scrollToSlots(tester);
    expect(find.text('09:00'), findsWidgets);
    // Le créneau complet est signalé.
    expect(find.text('Complet'), findsOneWidget);

    // Réservation d'un créneau disponible (le premier).
    await tester.tap(find.widgetWithText(FilledButton, 'Réserver').first);
    await tester.pumpAndSettle();

    // Confirmation : l'accusé rappelle le créneau réservé (le service fictif
    // date le rendez-vous de sa propre horloge, pas de 09:00).
    expect(find.text('Réservation confirmée'), findsOneWidget);
    expect(find.textContaining('Créneau :'), findsOneWidget);
    expect(find.text('OK'), findsOneWidget);

    // Fermeture de l'accusé : retour à l'écran de réservation.
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Réservation confirmée'), findsNothing);
  });

  testWidgets('un créneau complet affiche la durée mais reste bloqué',
      (WidgetTester tester) async {
    await _pumpPage(tester);

    await tester.tap(find.text('Agence Bujumbura Centre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ouverture de compte'));
    await tester.pumpAndSettle();
    await _scrollToSlots(tester);

    // La carte de créneau porte sa durée, y compris pour le créneau complet.
    expect(find.text('30 min'), findsWidgets);
    expect(find.text('Fermé'), findsNothing);
  });

  testWidgets('un créneau complet n\'est pas réservable',
      (WidgetTester tester) async {
    await _pumpPage(tester);

    await tester.tap(find.text('Agence Bujumbura Centre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ouverture de compte'));
    await tester.pumpAndSettle();

    // Les créneaux sont sous la ligne de flottaison : il faut défiler.
    await _scrollToSlots(tester);

    // Le bouton du créneau complet porte « Complet » et est désactivé.
    final fullButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Complet'),
    );
    expect(fullButton.enabled, isFalse);
    // Les deux autres restent réservables.
    expect(find.widgetWithText(FilledButton, 'Réserver'), findsNWidgets(2));
  });

  testWidgets('affiche l\'état vide sans agence', (WidgetTester tester) async {
    // Compte sans organisation : aucune agence ne peut être chargée.
    final noOrgUser = _user.copyWith(organization: null, clearOrganization: true);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          organizationRepositoryProvider.overrideWithValue(
            MockOrganizationRepository(latency: Duration.zero),
          ),
          authServiceProvider.overrideWithValue(FakeAuthService(current: noOrgUser)),
          slotServiceProvider.overrideWithValue(MockSlotService(latency: Duration.zero)),
          bookingServiceProvider.overrideWithValue(
            MockBookingService(latency: Duration.zero),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('fr'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: appSupportedLocales,
          home: const Scaffold(body: NewBookingPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle réservation'), findsOneWidget);
    expect(find.textContaining('Aucune agence'), findsOneWidget);
  });
}
