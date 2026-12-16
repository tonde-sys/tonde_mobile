// Captures de revue de design — Rendez-vous & créneaux (lot B).
// Voir flutter_test_config.dart. Ces tests ne vérifient rien : ils
// photographient les écrans RDV/créneaux avec les vraies polices et les
// données fictives du code (MockSlotService / MockBookingService /
// MockOrganizationRepository / FakeAuthService) — le même état démo que
// les captures existantes. Le workflow design-screenshots.yml régénère
// les goldens via `flutter test screenshots --update-goldens`.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/app/theme/app_theme.dart';
import 'package:tonde/core/config/app_config.dart';
import 'package:tonde/core/config/app_config_provider.dart';
import 'package:tonde/core/settings/settings_providers.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/features/auth/domain/user.dart';
import 'package:tonde/features/dashboard/presentation/pages/rendezvous_tab.dart';
import 'package:tonde/features/organizations/data/repositories/mock_organization_repository.dart';
import 'package:tonde/features/organizations/data/repositories/organization_repository_provider.dart';
import 'package:tonde/features/rdv/data/booking_service_provider.dart';
import 'package:tonde/features/rdv/data/mock_booking_service.dart';
import 'package:tonde/features/rdv/data/mock_slot_service.dart';
import 'package:tonde/features/rdv/data/slot_service_provider.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/presentation/controllers/booking_flow_controller.dart';
import 'package:tonde/features/rdv/presentation/pages/booking_detail_page.dart';
import 'package:tonde/features/rdv/presentation/pages/new_booking_page.dart';

import '../test/helpers/fakes.dart';

const _phone = Size(390, 844);
const _ratio = 2.0;

/// Compte connecté rattachée à une organisation : le flux RDV nécessite une
/// organisation pour charger agences, services et créneaux.
const _user = User(
  id: 'u-aline',
  name: 'Aline Niyonsaba',
  email: 'aline@example.com',
  organization: 'org-horizon',
);

List<Override> _overrides({ThemeMode theme = ThemeMode.light}) => [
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
  authServiceProvider.overrideWithValue(FakeAuthService(current: _user)),
  // États fictifs du code (lot B) : les mêmes mocks que l'application de démo.
  slotServiceProvider.overrideWithValue(MockSlotService(latency: Duration.zero)),
  bookingServiceProvider.overrideWithValue(
    MockBookingService(latency: Duration.zero),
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

Future<void> _pumpApp(
  WidgetTester tester,
  Widget home, {
  List<Override>? overrides,
  ThemeMode theme = ThemeMode.light,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides ?? _overrides(theme: theme),
      child: MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: theme,
        locale: const Locale('fr'),
        localizationsDelegates: appLocalizationsDelegates,
        home: home,
      ),
    ),
  );
  await _settle(tester);
}

/// Construit un rendez-vous fictif (données du code) pour le détail.
Booking _booking({
  required BookingStatus status,
  String? cancelledAt,
}) {
  final now = DateTime.now().toUtc();
  return Booking(
    id: 'rdv-demo-${status.serverValue}',
    organizationId: 'org-horizon',
    agencyId: 'hor-1',
    serviceId: 'hor-1-account',
    slotId: 'slot-demo-1',
    status: status,
    visitorLabel: 'Aline Niyonsaba',
    slotStartAt: status == BookingStatus.cancelled
        ? now.subtract(const Duration(days: 1, hours: 2)).toIso8601String()
        : now.add(const Duration(days: 1, hours: 3)).toIso8601String(),
    slotDurationMinutes: 30,
    reminderSentAt: status == BookingStatus.confirmed
        ? now.subtract(const Duration(hours: 1)).toIso8601String()
        : null,
    cancelledAt: cancelledAt,
    createdAt: now.subtract(const Duration(days: 2)).toIso8601String(),
  );
}

/// Pilote le flux de nouvelle réservation jusqu'à l'état demandé.
/// `upToService` capture l'état des services ; sinon on va jusqu'aux créneaux.
///
/// Les méthodes du contrôleur sont asynchrones et contiennent des timers
/// (`Future.delayed` dans les mocks). Avec l'horloge factice de flutter_test,
/// ces timers ne se déclenchent qu'au `pump` : on ne peut pas `await`er ces
/// futurs directement (ça pendait, faisant planter le workflow au timeout).
/// On déclenche l'appel, puis on pumpe pour laisser l'horloge avancer.
Future<void> _driveFlow(
  WidgetTester tester, {
  bool upToService = false,
}) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(NewBookingPage)),
  );
  final flow = container.read(bookingFlowControllerProvider.notifier);

  // Agences : le microtask de NewBookingPage les charge dès que l'organisation
  // est connue ; on s'assure qu'elles sont bien présentes.
  flow.loadAgencies();
  await _settle(tester);
  var state = container.read(bookingFlowControllerProvider);

  if (state.agencies.isNotEmpty) {
    flow.selectAgency(state.agencies.first);
    await _settle(tester);
  }

  if (upToService) return;

  state = container.read(bookingFlowControllerProvider);
  if (state.services.isNotEmpty) {
    flow.selectServiceAndDate(state.services.first);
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

  testWidgets('rdv onglet rendez-vous', (tester) async {
    await _pumpApp(tester, const RendezvousTab());
    await _shot(tester, 'rdv_list');
  });

  testWidgets('rdv onglet rendez-vous sombre', (tester) async {
    await _pumpApp(
      tester,
      const RendezvousTab(),
      theme: ThemeMode.dark,
    );
    await _shot(tester, 'rdv_list_dark');
  });

  testWidgets('rdv nouveau rendez-vous agences', (tester) async {
    await _pumpApp(tester, const NewBookingPage());
    await _driveFlow(tester, upToService: true);
    await _shot(tester, 'new_booking_agencies');
  });

  testWidgets('rdv nouveau rendez-vous créneaux', (tester) async {
    await _pumpApp(tester, const NewBookingPage());
    await _driveFlow(tester);
    await _shot(tester, 'new_booking_slots');
  });

  testWidgets('rdv détail confirmé', (tester) async {
    await _pumpApp(
      tester,
      BookingDetailPage(booking: _booking(status: BookingStatus.confirmed)),
    );
    await _shot(tester, 'booking_detail_confirmed');
  });

  testWidgets('rdv détail annulé', (tester) async {
    await _pumpApp(
      tester,
      BookingDetailPage(
        booking: _booking(
          status: BookingStatus.cancelled,
          cancelledAt: DateTime.now().toUtc().toIso8601String(),
        ),
      ),
    );
    await _shot(tester, 'booking_detail_cancelled');
  });
}
