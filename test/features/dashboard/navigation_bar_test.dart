import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/features/auth/domain/user.dart';
import 'package:tonde/features/dashboard/presentation/widgets/tonde_navigation_bar.dart';
import 'package:tonde/features/organizations/data/repositories/mock_organization_repository.dart';
import 'package:tonde/features/organizations/data/repositories/organization_repository_provider.dart';
import 'package:tonde/features/tickets/data/ticket_service_provider.dart';
import 'package:tonde/features/tracking/data/queue_tracking_service_provider.dart';

import '../../helpers/fakes.dart';

const _user = User(
  id: 'u-jospin',
  name: 'Jospin Kanani',
  email: 'jospin@example.com',
);

Future<void> _pumpAppAt(WidgetTester tester, Size size) async {
  tester.platformDispatcher.localesTestValue = const [Locale('fr')];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        organizationRepositoryProvider.overrideWithValue(
          const MockOrganizationRepository(latency: Duration.zero),
        ),
        authServiceProvider.overrideWithValue(FakeAuthService(current: _user)),
        ticketServiceProvider.overrideWithValue(FakeTicketService()),
        queueTrackingServiceProvider.overrideWithValue(
          StaticQueueTrackingService(),
        ),
      ],
      child: const TondeApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  const narrow = Size(320, 640);

  testWidgets('barre basse en icônes seules, sans libellé sous les icônes', (
    tester,
  ) async {
    await _pumpAppAt(tester, narrow);

    final bar = find.byType(TondeNavigationBar);
    expect(bar, findsOneWidget);

    for (final label in [
      'Accueil',
      'Tickets',
      'Rendez-vous',
      'Assistance',
      'Plus',
    ]) {
      expect(
        find.descendant(of: bar, matching: find.text(label)),
        findsNothing,
        reason: 'aucun texte sous l’icône pour « $label »',
      );
    }
    expect(find.descendant(of: bar, matching: find.byType(Text)), findsNothing);

    // Cinq icônes présentes, chacune dans une cible tactile d'au moins 44 px.
    for (var i = 0; i < 5; i++) {
      final item = find.byKey(ValueKey<String>('tonde-nav-tab-$i'));
      expect(item, findsOneWidget);
      final ink = find.descendant(of: item, matching: find.byType(InkWell));
      expect(ink, findsOneWidget);
      expect(tester.getSize(ink).height, greaterThanOrEqualTo(44));
    }

    expect(
      find.descendant(of: bar, matching: find.text('Notifications')),
      findsNothing,
    );
  });

  testWidgets('la barre est une carte arrondie flottante style Apple', (
    tester,
  ) async {
    await _pumpAppAt(tester, narrow);

    final containers = find.descendant(
      of: find.byType(TondeNavigationBar),
      matching: find.byType(Container),
    );
    final rounded = tester.widgetList<Container>(containers).where((w) {
      final d = w.decoration;
      return d is BoxDecoration && d.borderRadius == BorderRadius.circular(32);
    }).toList();
    expect(rounded, isNotEmpty, reason: 'pilule arrondie attendue');

    // Décalée des bords : la carte arrondie est plus étroite que l'écran.
    final cardFinder = find.ancestor(
      of: find.byKey(const ValueKey<String>('tonde-nav-tab-0')),
      matching: containers,
    );
    expect(cardFinder, findsWidgets);
    final cardWidth = tester.getSize(cardFinder.first).width;
    expect(cardWidth, lessThan(narrow.width));
  });

  testWidgets('un onglet reste sélectionnable au toucher en 320 dp', (
    tester,
  ) async {
    await _pumpAppAt(tester, narrow);

    await tester.tap(find.byKey(const ValueKey<String>('tonde-nav-tab-2')));
    await tester.pumpAndSettle();

    final bar = tester.widget<TondeNavigationBar>(
      find.byType(TondeNavigationBar),
    );
    expect(bar.selectedIndex, 2);
  });
}
