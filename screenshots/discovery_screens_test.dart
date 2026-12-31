// Captures de revue de design — Lot 1 « Institution discovery » :
// cartes par institution dans Créneaux, fiche entreprise (onglets Services et
// Horaires) et fiche service avec checklist des pièces à apporter.
//
// Voir flutter_test_config.dart. Régénération :
// `flutter test screenshots --update-goldens`.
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
import 'package:tonde/features/dashboard/presentation/widgets/tonde_navigation_bar.dart';
import 'package:tonde/features/organizations/data/repositories/mock_organization_repository.dart';
import 'package:tonde/features/organizations/data/repositories/organization_repository_provider.dart';
import 'package:tonde/features/organizations/data/services/document_checklist_store.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/organizations/presentation/pages/agency_services_page.dart';
import 'package:tonde/features/organizations/presentation/pages/organization_detail_page.dart';
import 'package:tonde/features/organizations/presentation/pages/service_detail_page.dart';
import 'package:tonde/features/rdv/data/booking_service_provider.dart';
import 'package:tonde/features/rdv/data/mock_booking_service.dart';
import 'package:tonde/features/rdv/data/slot_explorer_service_provider.dart';
import 'package:tonde/features/rdv/domain/entities/slot_explorer_item.dart';
import 'package:tonde/features/rdv/domain/slot_explorer_service.dart';

import '../test/helpers/fakes.dart';

const _phone = Size(390, 844);
const _ratio = 2.0;

const _user = User(
  id: 'u-aline',
  name: 'Aline Niyonsaba',
  email: 'aline@example.com',
  organization: 'org-horizon',
);

/// Explorateur déterministe hors ligne pour les captures : deux institutions,
/// plusieurs services par institution, pièces à apporter et prochains créneaux.
/// Pas de `operatingHours` ici pour que la pastille reflète uniquement `isOpen`
/// (« Ouverte » / « Fermée ») quelle que soit l'heure d'exécution du workflow.
final class _DiscoveryExplorerService implements SlotExplorerService {
  _DiscoveryExplorerService();

  List<SlotExplorerItem> _items() {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final date =
        '${tomorrow.year}-${tomorrow.month.toString().padLeft(2, '0')}-${tomorrow.day.toString().padLeft(2, '0')}';
    NextSlotInfo next(String slot, String time) => NextSlotInfo(
      slotId: slot,
      date: date,
      startTime: time,
      endTime: time,
      startAt: '${date}T$time:00+02:00',
      remaining: 3,
    );
    return [
      SlotExplorerItem(
        orgId: 'org-horizon',
        organizationName: 'Banque Horizon',
        sector: 'bank',
        branchId: 'hor-1',
        branchName: 'Agence Bujumbura Centre',
        serviceId: 'hor-account',
        serviceName: 'Ouverture de compte',
        todayCount: 2,
        tomorrowCount: 4,
        weekCount: 9,
        badge: 'open_today',
        badgeLabel: 'Créneaux ouverts',
        city: 'Bujumbura',
        avgDurationMinutes: 15,
        organizationDescription:
            'Banque commerciale au service des particuliers et des commerçants du Burundi.',
        serviceDescription:
            'Accueil et vérification des pièces au guichet.\nOuverture du dossier et signature du contrat.\nRemise de la carte bancaire.',
        requirements:
            'Pièce d’identité nationale (CNI) ou passeport\nJustificatif de domicile\n2 photos passeport\nRelevé bancaire d’origine',
        isOpen: true,
        nextAvailable: next('slot-a1', '09:00'),
      ),
      SlotExplorerItem(
        orgId: 'org-horizon',
        organizationName: 'Banque Horizon',
        sector: 'bank',
        branchId: 'hor-1',
        branchName: 'Agence Bujumbura Centre',
        serviceId: 'hor-credit',
        serviceName: 'Crédit & financement',
        todayCount: 0,
        tomorrowCount: 3,
        weekCount: 6,
        badge: 'open_week',
        badgeLabel: 'Créneaux ouverts',
        city: 'Bujumbura',
        avgDurationMinutes: 25,
        serviceDescription: 'Étude de votre dossier de crédit.',
        requirements: 'Pièce d’identité\nRelevés de compte',
        isOpen: true,
        nextAvailable: next('slot-c1', '10:00'),
      ),
      SlotExplorerItem(
        orgId: 'org-espoir',
        organizationName: 'Clinique Espoir',
        sector: 'hospital',
        branchId: 'esp-1',
        branchName: 'Centre Bujumbura',
        serviceId: 'esp-consult',
        serviceName: 'Consultation générale',
        todayCount: 1,
        tomorrowCount: 5,
        weekCount: 12,
        badge: 'open_today',
        badgeLabel: 'Créneaux ouverts',
        city: 'Bujumbura',
        avgDurationMinutes: 20,
        organizationDescription:
            'Centre médical polyvalent : consultations, laboratoire et pharmacie.',
        serviceDescription:
            'Prise de tension à l’accueil.\nConsultation du médecin.\nOrdonnance.',
        requirements: 'Carte d’assurance ou de mutuelle\nCarnet de santé',
        isOpen: true,
        nextAvailable: next('slot-e1', '14:00'),
      ),
      SlotExplorerItem(
        orgId: 'org-aurore',
        organizationName: 'Microfinance Aurore',
        sector: 'bank',
        branchId: 'aur-1',
        branchName: 'Agence Kamenge',
        serviceId: 'aur-credit',
        serviceName: 'Micro-crédit',
        todayCount: 0,
        tomorrowCount: 0,
        weekCount: 0,
        badge: 'full_week',
        badgeLabel: 'Complet cette semaine',
        city: 'Bujumbura',
        avgDurationMinutes: 20,
        requirements: 'Pièce d’identité',
        isOpen: false,
      ),
    ];
  }

  @override
  Future<List<SlotExplorerItem>> explore({
    String? query,
    String? sector,
    String window = 'all',
    List<String>? organizationIds,
    bool onlyPublished = false,
  }) async {
    final items = _items();
    return items
        .where(
          (it) => organizationIds == null || organizationIds.contains(it.orgId),
        )
        .toList(growable: false);
  }

  @override
  Future<SlotAlert> subscribeAlert({
    required String organizationId,
    required String serviceId,
    String? branchId,
    DateTime? targetDate,
  }) async => SlotAlert(
    id: 'al-$serviceId',
    orgId: organizationId,
    branchId: branchId ?? 'br',
    serviceId: serviceId,
    active: true,
  );

  @override
  Future<List<SlotAlert>> myAlerts({bool activeOnly = true}) async => const [];

  @override
  Future<void> deleteAlert(String alertId) async {}
}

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
  // Borné (< 30 s d'horloge fictive) : la pastille d'ouverture possède un
  // minuteur de 30 s qui ferait boucler pumpAndSettle jusqu'à son timeout.
  for (var i = 0; i < 16; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pumpScreen(
  WidgetTester tester,
  Widget home, {
  ThemeMode theme = ThemeMode.light,
  DocumentChecklistStore? checklistStore,
  bool pushOntoParent = false,
}) async {
  final navigatorKey = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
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
          const MockOrganizationRepository(latency: Duration.zero),
        ),
        bookingServiceProvider.overrideWithValue(
          MockBookingService(latency: Duration.zero),
        ),
        authServiceProvider.overrideWithValue(FakeAuthService(current: _user)),
        slotExplorerServiceProvider.overrideWithValue(
          _DiscoveryExplorerService(),
        ),
        if (checklistStore != null)
          documentChecklistStoreProvider.overrideWithValue(checklistStore),
        localeProvider.overrideWith(_FrenchLocale.new),
        themeModeProvider.overrideWith(() => _FixedTheme(theme)),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: theme,
        locale: const Locale('fr'),
        supportedLocales: appSupportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        debugShowCheckedModeBanner: false,
        home: pushOntoParent
            ? Scaffold(
                appBar: AppBar(title: const Text('Créneaux')),
                body: const SizedBox.shrink(),
              )
            : home,
      ),
    ),
  );
  await _settle(tester);
  if (pushOntoParent) {
    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => home),
    );
    await _settle(tester);
  }
}

Future<void> _shot(WidgetTester tester, String name) async {
  await expectLater(
    find.byType(MaterialApp).first,
    matchesGoldenFile('goldens/$name.png'),
  );
  debugDisableShadows = true;
}

DocumentChecklistStore _memoryChecklistStore() => DocumentChecklistStore(
  directoryLoader: () async =>
      throw UnsupportedError('pas de disque pendant les captures'),
);

const _accountService = AgencyService(
  id: 'hor-account',
  name: 'Ouverture de compte',
  waitingCount: 12,
  estimatedWaitMinutes: 29,
  avgDurationMinutes: 15,
  description:
      'Accueil et vérification de vos pièces au guichet dédié.\nOuverture du dossier et signature du contrat de compte.\nRemise de votre carte bancaire et activation du compte.',
  requirements:
      'Pièce d’identité nationale (CNI) ou passeport\nJustificatif de domicile\n2 photos passeport\nRelevé bancaire d’origine',
);

/// Aperçu fidèle de l'onglet Créneaux dans l'app : flèche retour en haut à
/// gauche, commutateur Mes RDV / Créneaux et dock Apple en bas.
Widget _slotsShellPreview() {
  return Scaffold(
    body: const RendezvousTab(),
    bottomNavigationBar: TondeNavigationBar(
      selectedIndex: 2,
      onDestinationSelected: (_) {},
      destinations: const [
        TondeNavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Accueil',
        ),
        TondeNavigationDestination(
          icon: Icon(Icons.confirmation_number_outlined),
          selectedIcon: Icon(Icons.confirmation_number),
          label: 'Tickets',
        ),
        TondeNavigationDestination(
          icon: Icon(Icons.calendar_month_outlined),
          selectedIcon: Icon(Icons.calendar_month),
          label: 'Rendez-vous',
        ),
        TondeNavigationDestination(
          icon: Icon(Icons.headset_mic_outlined),
          selectedIcon: Icon(Icons.headset_mic),
          label: 'Assistance',
        ),
        TondeNavigationDestination(
          icon: Icon(Icons.menu),
          selectedIcon: Icon(Icons.menu),
          label: 'Plus',
        ),
      ],
    ),
  );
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

  testWidgets('découverte : créneaux groupés par institution', (tester) async {
    await _pumpScreen(tester, _slotsShellPreview());
    await tester.tap(find.text('Créneaux').first);
    await _settle(tester);
    await _shot(tester, 'discovery_slots_institutions');
  });

  testWidgets('découverte : créneaux par service', (tester) async {
    await _pumpScreen(tester, _slotsShellPreview());
    await tester.tap(find.text('Créneaux').first);
    await _settle(tester);
    await tester.tap(
      find.byKey(const ValueKey('slots-explorer-filter-button')),
    );
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('view-mode-services')));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('close-explorer-filters')));
    await _settle(tester);
    await _shot(tester, 'discovery_slots_services');
  });

  testWidgets('découverte : fiche entreprise onglet services', (tester) async {
    await _pumpScreen(
      tester,
      const OrganizationDetailPage(organizationId: 'org-horizon'),
      pushOntoParent: true,
    );
    await _shot(tester, 'discovery_org_services');
  });

  testWidgets('découverte : fiche entreprise onglet horaires', (tester) async {
    await _pumpScreen(
      tester,
      const OrganizationDetailPage(organizationId: 'org-horizon'),
      pushOntoParent: true,
    );
    await tester.tap(find.byKey(const ValueKey('org-tab-hours')));
    await _settle(tester);
    await _shot(tester, 'discovery_org_hours');
  });

  testWidgets('découverte : fiche entreprise onglet infos', (tester) async {
    await _pumpScreen(
      tester,
      const OrganizationDetailPage(organizationId: 'org-horizon'),
      pushOntoParent: true,
    );
    await tester.tap(find.byKey(const ValueKey('org-tab-info')));
    await _settle(tester);
    await _shot(tester, 'discovery_org_info');
  });

  testWidgets('découverte : services d’une agence', (tester) async {
    await _pumpScreen(
      tester,
      const AgencyServicesPage(
        organizationId: 'org-horizon',
        agencyId: 'hor-1',
      ),
      pushOntoParent: true,
    );
    await _shot(tester, 'discovery_agency_services');
  });

  testWidgets('découverte : fiche service checklist 2/4 prêtes', (
    tester,
  ) async {
    final store = _memoryChecklistStore();
    await store.setChecked('hor-account', {
      'Pièce d’identité nationale (CNI) ou passeport',
      'Justificatif de domicile',
    });
    await _pumpScreen(
      tester,
      const ServiceDetailPage(
        organizationId: 'org-horizon',
        organizationName: 'Banque Horizon',
        agencyId: 'hor-1',
        agencyName: 'Agence Bujumbura Centre',
        service: _accountService,
      ),
      checklistStore: store,
      pushOntoParent: true,
    );
    await _shot(tester, 'discovery_service_detail');
  });

  testWidgets('découverte : fiche service sombre', (tester) async {
    final store = _memoryChecklistStore();
    await store.setChecked('hor-account', {
      'Pièce d’identité nationale (CNI) ou passeport',
    });
    await _pumpScreen(
      tester,
      const ServiceDetailPage(
        organizationId: 'org-horizon',
        organizationName: 'Banque Horizon',
        agencyId: 'hor-1',
        agencyName: 'Agence Bujumbura Centre',
        service: _accountService,
      ),
      checklistStore: store,
      theme: ThemeMode.dark,
      pushOntoParent: true,
    );
    await _shot(tester, 'discovery_service_detail_dark');
  });
}
