// Captures de revue de design — voir flutter_test_config.dart.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/app/pages/onboarding_page.dart';
import 'package:tonde/app/router/app_router.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/app/theme/app_theme.dart';
import 'package:tonde/core/config/app_config.dart';
import 'package:tonde/core/config/app_config_provider.dart';
import 'package:tonde/core/settings/settings_providers.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/features/auth/domain/user.dart';
import 'package:tonde/features/dashboard/presentation/widgets/tonde_navigation_bar.dart';
import 'package:tonde/features/organizations/data/repositories/mock_organization_repository.dart';
import 'package:tonde/features/organizations/data/repositories/organization_repository_provider.dart';
import 'package:tonde/features/tickets/data/ticket_service_provider.dart';
import 'package:tonde/features/tickets/domain/entities/agency_message.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';
import 'package:tonde/features/tracking/data/queue_tracking_service_provider.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';

import '../test/helpers/fakes.dart';

const _phone = Size(390, 844);
const _ratio = 2.0;

const _user = User(
  id: 'u-aline',
  name: 'Aline Niyonsaba',
  email: 'aline@example.com',
);

final _ticket = Ticket(
  id: 't-1',
  number: 'A-042',
  position: 4,
  estimatedMinutes: 12,
  totalInQueue: 11,
  organizationId: 'org-horizon',
  organizationName: 'Banque Horizon',
  agencyId: 'hor-1',
  agencyName: 'Agence Centre-ville',
  serviceId: 'svc-1',
  serviceName: 'Dépôts et retraits',
  qrToken: '5f0c2c1e-1111-4222-8333-444455556666',
  issuedAt: DateTime.now().subtract(const Duration(minutes: 9)),
);

List<Override> _overrides({
  User? user = _user,
  Ticket? ticket,
  QueueSnapshot? snapshot,
  ThemeMode theme = ThemeMode.light,
}) => [
  // Les captures montrent les écrans activés : le mot de passe oublié et la
  // vérification d'e-mail sont construits, ils sont activés pour la revue.
  appConfigProvider.overrideWithValue(
    AppConfig.parse(
      environmentName: 'dev',
      apiBaseUrlRaw: 'https://api.example.test',
      enableHttpLogging: false,
      passwordResetEnabled: true,
      emailVerificationEnabled: true,
      phoneOtpEnabled: true,
    ),
  ),
  organizationRepositoryProvider.overrideWithValue(
    MockOrganizationRepository(latency: Duration.zero),
  ),
  authServiceProvider.overrideWithValue(FakeAuthService(current: user)),
  ticketServiceProvider.overrideWithValue(FakeTicketService(ticket: ticket)),
  queueTrackingServiceProvider.overrideWithValue(
    StaticQueueTrackingService(snapshot: snapshot),
  ),
  localeProvider.overrideWith(_FrenchLocale.new),
  themeModeProvider.overrideWith(() => _FixedTheme(theme)),
];

class _FrenchLocale extends LocaleNotifier {
  @override
  Locale? build() => const Locale('fr');
}

class _FixedTheme extends ThemeModeNotifier {
  _FixedTheme(this.mode);
  final ThemeMode mode;
  @override
  ThemeMode build() => mode;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  // Images d'assets : décodées hors de l'horloge factice.
  final images = find.byType(Image).evaluate().toList();
  for (final element in images) {
    final widget = element.widget as Image;
    await tester.runAsync(() => precacheImage(widget.image, element));
  }
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _shot(WidgetTester tester, String name) async {
  await expectLater(
    find.byType(MaterialApp).first,
    matchesGoldenFile('goldens/$name.png'),
  );
  // Les invariants de flutter_test sont vérifiés avant le tearDown.
  debugDisableShadows = true;
}

Future<void> _app(
  WidgetTester tester, {
  List<Override>? overrides,
  String? go,
  int? tab,
}) async {
  await tester.pumpWidget(
    ProviderScope(overrides: overrides ?? _overrides(), child: const TondeApp()),
  );
  await _settle(tester);
  if (go != null) {
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TondeApp)),
    );
    container.read(appRouterProvider).go(go);
    await _settle(tester);
  }
  if (tab != null) {
    tester
        .widget<TondeNavigationBar>(find.byType(TondeNavigationBar))
        .onDestinationSelected(tab);
    await _settle(tester);
  }
}

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.physicalSize = _phone * _ratio;
    view.devicePixelRatio = _ratio;
    debugDisableShadows = false;
  });

  testWidgets('01 présentation', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('fr'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: appSupportedLocales,
        debugShowCheckedModeBanner: false,
        home: OnboardingPage(onFinished: () {}),
      ),
    );
    await _settle(tester);
    await _shot(tester, '01_onboarding');
  });

  testWidgets('01z onboarding — tous les slides', (tester) async {
    // Capture chaque slide du flux d'onboarding, pour une image de revue
    // qui les regroupe tous. On avance slide par slide via le bouton
    // « Suivant » ; chaque capture est stabilisée comme les autres goldens.
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('fr'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: appSupportedLocales,
        debugShowCheckedModeBanner: false,
        home: OnboardingPage(onFinished: () {}),
      ),
    );
    await _settle(tester);
    final names = <String>[
      '01a_onboarding_1',
      '01b_onboarding_2',
      '01c_onboarding_3',
      '01d_onboarding_4',
    ];
    for (var i = 0; i < names.length; i++) {
      debugDisableShadows = false;
      await _shot(tester, names[i]);
      if (i < names.length - 1) {
        await tester.tap(find.text('Suivant'));
        await _settle(tester);
      }
    }
  });

  testWidgets('02 connexion', (tester) async {
    await _app(tester, overrides: _overrides(user: null), go: AppRoutes.login);
    await _shot(tester, '02_login');
  });

  testWidgets('03 accueil sans ticket', (tester) async {
    await _app(tester);
    await _shot(tester, '03_home_empty');
  });

  testWidgets('04 accueil avec ticket', (tester) async {
    await _app(tester, overrides: _overrides(ticket: _ticket));
    await _shot(tester, '04_home_ticket');
  });

  testWidgets('05 pass du ticket', (tester) async {
    await _app(
      tester,
      overrides: _overrides(ticket: _ticket),
      go: AppRoutes.queueTracking,
    );
    await _shot(tester, '05_ticket_pass');
  });

  testWidgets('06 pass avec message agence', (tester) async {
    final ticket = _ticket.copyWith(
      agencyMessage: AgencyMessage(
        id: 'm1',
        text: 'Le guichet 2 ferme à 15 h. Les tickets en attente seront servis aux autres guichets.',
        level: AgencyMessageLevel.warning,
        sentAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      ),
    );
    await _app(
      tester,
      overrides: _overrides(ticket: ticket),
      go: AppRoutes.queueTracking,
    );
    await _shot(tester, '06_ticket_message');
  });

  testWidgets('07 onglet tickets', (tester) async {
    await _app(tester, overrides: _overrides(ticket: _ticket), tab: 1);
    await _shot(tester, '07_tickets_tab');
  });

  testWidgets('08 onglet 3', (tester) async {
    await _app(tester, tab: 2);
    await _shot(tester, '08_tab3');
  });

  testWidgets('09 onglet 4', (tester) async {
    await _app(tester, tab: 3);
    await _shot(tester, '09_tab4');
  });

  testWidgets('10 organisations', (tester) async {
    await _app(tester, go: AppRoutes.organizations);
    await _shot(tester, '10_organizations');
  });

  testWidgets('11 organisation', (tester) async {
    await _app(tester, go: AppRoutes.organizationDetailPath('org-horizon'));
    await _shot(tester, '11_organization_detail');
  });

  testWidgets('12 services agence', (tester) async {
    await _app(
      tester,
      go: AppRoutes.agencyServicesPath(
        organizationId: 'org-horizon',
        agencyId: 'hor-1',
      ),
    );
    await _shot(tester, '12_agency_services');
  });

  testWidgets('13 appel au guichet', (tester) async {
    final called = _ticket.copyWith(
      status: TicketStatus.called,
      position: 0,
      counterLabel: 'Guichet 3',
    );
    await _app(
      tester,
      overrides: _overrides(
        ticket: called,
        snapshot: QueueSnapshot(
          ticketNumber: called.number,
          position: 0,
          estimatedMinutes: 0,
          status: QueueStatus.called,
          updatedAt: DateTime.now(),
          calledNumber: called.number,
          counterLabel: 'Guichet 3',
          calledAt: DateTime.now(),
        ),
      ),
      go: AppRoutes.queueTracking,
    );
    await _shot(tester, '13_called');
  });

  testWidgets('14 mot de passe oublié', (tester) async {
    await _app(
      tester,
      overrides: _overrides(user: null),
      go: AppRoutes.forgotPassword,
    );
    await _shot(tester, '14_forgot_password');
  });

  testWidgets('15 inscription', (tester) async {
    await _app(tester, overrides: _overrides(user: null), go: AppRoutes.register);
    await _shot(tester, '15_register');
  });

  testWidgets('16 profil', (tester) async {
    await _app(tester, go: AppRoutes.profile);
    await _shot(tester, '16_profile');
  });

  testWidgets('17 accueil sombre', (tester) async {
    await _app(
      tester,
      overrides: _overrides(ticket: _ticket, theme: ThemeMode.dark),
    );
    await _shot(tester, '17_home_dark');
  });

  testWidgets('18 pass sombre', (tester) async {
    await _app(
      tester,
      overrides: _overrides(ticket: _ticket, theme: ThemeMode.dark),
      go: AppRoutes.queueTracking,
    );
    await _shot(tester, '18_pass_dark');
  });

  testWidgets('19 onglet 5', (tester) async {
    await _app(tester, tab: 4);
    await _shot(tester, '19_tab5');
  });

  QueueSnapshot stateSnapshot(QueueStatus status, {int position = 0}) =>
      QueueSnapshot(
        ticketNumber: _ticket.number,
        position: position,
        estimatedMinutes: 0,
        status: status,
        updatedAt: DateTime.now(),
        counterLabel: status == QueueStatus.inService ? 'Guichet 3' : null,
      );

  testWidgets('20 accueil au guichet', (tester) async {
    final serving = _ticket.copyWith(
      status: TicketStatus.serving,
      position: 0,
      counterLabel: 'Guichet 3',
    );
    await _app(
      tester,
      overrides: _overrides(
        ticket: serving,
        snapshot: stateSnapshot(QueueStatus.inService),
      ),
    );
    await _shot(tester, '20_home_in_service');
  });

  testWidgets('21 pass au guichet', (tester) async {
    final serving = _ticket.copyWith(
      status: TicketStatus.serving,
      position: 0,
      counterLabel: 'Guichet 3',
    );
    await _app(
      tester,
      overrides: _overrides(
        ticket: serving,
        snapshot: stateSnapshot(QueueStatus.inService),
      ),
      go: AppRoutes.queueTracking,
    );
    await _shot(tester, '21_pass_in_service');
  });

  testWidgets('22 accueil absent', (tester) async {
    final absent = _ticket.copyWith(
      status: TicketStatus.absent,
      position: 0,
      recoveryExpiresAt: DateTime.now().add(const Duration(minutes: 20)),
    );
    await _app(
      tester,
      overrides: _overrides(
        ticket: absent,
        snapshot: stateSnapshot(QueueStatus.absent),
      ),
    );
    await _shot(tester, '22_home_absent');
  });

  testWidgets('23 accueil prochain', (tester) async {
    final next = _ticket.copyWith(position: 1);
    await _app(
      tester,
      overrides: _overrides(
        ticket: next,
        snapshot: stateSnapshot(QueueStatus.waiting, position: 1),
      ),
    );
    await _shot(tester, '23_home_next');
  });

  testWidgets('24 confirmation prise de ticket', (tester) async {
    // Écran de confirmation : le temps d'attente estimé est affiché en avant,
    // avant le bouton « Prendre un ticket » (lot A). Le service est porté par
    // l'URL ; le référentiel mock fournit l'estimation par service.
    await _app(
      tester,
      go: AppRoutes.agencyTicketPath(
        organizationId: 'org-horizon',
        agencyId: 'hor-1',
        serviceId: 'hor-1-account',
      ),
    );
    await _shot(tester, '24_ticket_confirm');
  });
}
