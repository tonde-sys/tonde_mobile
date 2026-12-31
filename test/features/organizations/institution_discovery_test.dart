import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/app.dart';
import 'package:tonde/features/organizations/data/repositories/mock_organization_repository.dart';
import 'package:tonde/features/organizations/data/repositories/organization_repository_provider.dart';
import 'package:tonde/features/organizations/data/services/document_checklist_store.dart';
import 'package:tonde/features/organizations/domain/agency_opening.dart';
import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/organizations/domain/service_requirements.dart';
import 'package:tonde/features/organizations/presentation/pages/agency_services_page.dart';
import 'package:tonde/features/organizations/presentation/pages/organization_detail_page.dart';
import 'package:tonde/features/organizations/presentation/pages/service_detail_page.dart';
import 'package:tonde/features/organizations/presentation/widgets/organization_logo.dart';
import 'package:tonde/features/rdv/data/slot_explorer_service_provider.dart';
import 'package:tonde/features/rdv/domain/entities/slot_explorer_item.dart';
import 'package:tonde/features/rdv/domain/slot_explorer_service.dart';
import 'package:tonde/features/rdv/presentation/widgets/slots_explorer_view.dart';

class _FakeExplorer implements SlotExplorerService {
  _FakeExplorer(this.items);

  final List<SlotExplorerItem> items;
  int subscribeCalls = 0;

  @override
  Future<List<SlotExplorerItem>> explore({
    String? query,
    String? sector,
    String window = 'all',
    List<String>? organizationIds,
    bool onlyPublished = false,
  }) async {
    var result = items;
    if (organizationIds != null && organizationIds.isNotEmpty) {
      result = result
          .where((e) => organizationIds.contains(e.orgId))
          .toList(growable: false);
    }
    if (query != null && query.trim().isNotEmpty) {
      final q = query.toLowerCase();
      result = result
          .where(
            (e) =>
                e.organizationName.toLowerCase().contains(q) ||
                e.serviceName.toLowerCase().contains(q),
          )
          .toList(growable: false);
    }
    return result;
  }

  @override
  Future<SlotAlert> subscribeAlert({
    required String organizationId,
    required String serviceId,
    String? branchId,
    DateTime? targetDate,
  }) async {
    subscribeCalls++;
    return SlotAlert(
      id: 'al-$serviceId',
      orgId: organizationId,
      branchId: branchId ?? 'br',
      serviceId: serviceId,
      active: true,
    );
  }

  @override
  Future<List<SlotAlert>> myAlerts({bool activeOnly = true}) async => const [];

  @override
  Future<void> deleteAlert(String alertId) async {}
}

SlotExplorerItem _item({
  String orgId = 'org-horizon',
  String orgName = 'Banque Horizon',
  String branchId = 'br-1',
  String serviceId = 'sv-1',
  String serviceName = 'Ouverture de compte',
  String badge = 'open_week',
  int weekCount = 5,
  String? requirements = 'CNI\nJustificatif de domicile',
  bool? isOpen,
  Map<String, dynamic>? operatingHours,
}) {
  final tomorrow = DateTime.now().add(const Duration(days: 1));
  final date =
      '${tomorrow.year}-${tomorrow.month.toString().padLeft(2, '0')}-${tomorrow.day.toString().padLeft(2, '0')}';
  return SlotExplorerItem(
    orgId: orgId,
    organizationName: orgName,
    sector: 'bank',
    branchId: branchId,
    branchName: 'Agence Centre',
    serviceId: serviceId,
    serviceName: serviceName,
    todayCount: 0,
    tomorrowCount: 2,
    weekCount: weekCount,
    badge: badge,
    badgeLabel: badge,
    requirements: requirements,
    isOpen: isOpen,
    operatingHours: operatingHours,
    nextAvailable: NextSlotInfo(
      slotId: 'sl-$serviceId',
      date: date,
      startTime: '09:30',
      endTime: '10:00',
      startAt: '${date}T09:30:00+02:00',
      remaining: 2,
    ),
  );
}

Widget _app(Widget child, List<Override> overrides) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      locale: const Locale('fr'),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: appSupportedLocales,
      home: Scaffold(body: child),
    ),
  );
}

/// Pompes bornées : `AgencyOpeningBadge` possède un minuteur périodique de 30 s
/// qui empêche `pumpAndSettle()` de se terminer avant son délai max de 10 min.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  group('parseRequiredDocuments', () {
    test('découpe lignes, puces, numéros et points-virgules, déduplique', () {
      final docs = parseRequiredDocuments(
        '1. Pièce d’identité ; - 2 photos passeport\n• Relevé de compte\n'
        'pièce d’identité\n  \nJustificatif de domicile',
      );
      expect(docs, [
        'Pièce d’identité',
        '2 photos passeport',
        'Relevé de compte',
        'Justificatif de domicile',
      ]);
    });

    test('null ou vide renvoie une liste vide', () {
      expect(parseRequiredDocuments(null), isEmpty);
      expect(parseRequiredDocuments('  \n ; '), isEmpty);
    });
  });

  test(
    'DocumentChecklistStore persiste par libellé entre deux instances',
    () async {
      final temp = await Directory.systemTemp.createTemp(
        'tonde-checklist-test',
      );
      addTearDown(() async {
        if (temp.existsSync()) await temp.delete(recursive: true);
      });
      final store1 = DocumentChecklistStore(directoryLoader: () async => temp);
      await store1.setChecked('sv-1', {'CNI', '2 photos'});

      final store2 = DocumentChecklistStore(directoryLoader: () async => temp);
      final readBack = await store2.read('sv-1');
      expect(readBack, {'CNI', '2 photos'});
      expect(await store2.read('sv-2'), isEmpty);
    },
  );

  group('agencyOpeningAt avec horaires par jour', () {
    Agency agency({bool isOpen = true, Map<String, dynamic>? hours}) => Agency(
      id: 'ag',
      name: 'Agence',
      address: 'Bujumbura',
      waitingCount: 0,
      isOpen: isOpen,
      operatingHours: hours,
    );

    const weekly = {
      'monday': {'open': '08:30', 'close': '16:30'},
      'tuesday': {'open': '08:30', 'close': '16:30'},
    };

    test('mercredi (jour fermé) propose la prochaine ouverture lundi', () {
      // 2026-12-02 est un mercredi.
      final opening = agencyOpeningAt(
        agency(hours: weekly),
        DateTime(2026, 12, 2, 10, 0),
      );
      expect(opening.state, AgencyOpeningState.closedUntil);
      expect(opening.hour, '08:30');
    });

    test(
      'lundi pendant la plage utilise close du jour et non opensAt global',
      () {
        final opening = agencyOpeningAt(
          agency(hours: weekly),
          DateTime(2026, 11, 30, 9, 0),
        );
        expect(opening.state, AgencyOpeningState.open);
        expect(opening.hour, '16:30');
      },
    );

    test('fermeture manuelle isOpen=false prime pendant la plage', () {
      final opening = agencyOpeningAt(
        agency(isOpen: false, hours: weekly),
        DateTime(2026, 11, 30, 9, 0),
      );
      expect(opening.state, AgencyOpeningState.closed);
    });
  });

  testWidgets(
    'SlotsExplorerView : cartes institution, filtre Ouvert et fiches',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final explorer = _FakeExplorer([
        _item(serviceId: 'sv-1', serviceName: 'Ouverture de compte'),
        _item(
          serviceId: 'sv-2',
          serviceName: 'Crédit & financement',
          requirements: 'CNI\nRelevés',
        ),
        _item(
          orgId: 'org-closed',
          orgName: 'Banque Fermée',
          serviceId: 'sv-3',
          serviceName: 'Virement',
          isOpen: false,
        ),
      ]);

      await tester.pumpWidget(
        _app(const SlotsExplorerView(scrollPadding: EdgeInsets.all(12)), [
          slotExplorerServiceProvider.overrideWithValue(explorer),
          organizationRepositoryProvider.overrideWithValue(
            const MockOrganizationRepository(latency: Duration.zero),
          ),
        ]),
      );
      await _settle(tester);

      // Une seule carte pour Banque Horizon bien que 2 services existent.
      expect(
        find.byKey(const ValueKey('institution-card-org-horizon')),
        findsOneWidget,
      );
      expect(find.text('Banque Horizon'), findsOneWidget);
      expect(find.byType(OrganizationLogo), findsWidgets);

      // Le filtre « Ouvert maintenant » (dans la feuille de filtres) masque
      // l'agence fermée.
      Future<void> toggleOpenNow() async {
        await tester.tap(
          find.byKey(const ValueKey('slots-explorer-filter-button')),
        );
        await _settle(tester);
        await tester.tap(find.byKey(const ValueKey('filter-open-now')));
        await _settle(tester);
        await tester.tap(find.byKey(const ValueKey('close-explorer-filters')));
        await _settle(tester);
      }

      await toggleOpenNow();
      expect(
        find.byKey(const ValueKey('institution-card-org-closed')),
        findsNothing,
      );
      await toggleOpenNow();

      // Le bouton « Voir l'entreprise » ouvre la fiche institution.
      await tester.ensureVisible(
        find.byKey(const ValueKey('visit-org-org-horizon')),
      );
      await _settle(tester);
      await tester.tap(find.byKey(const ValueKey('visit-org-org-horizon')));
      await _settle(tester);
      expect(find.byType(OrganizationDetailPage), findsOneWidget);
    },
  );

  testWidgets('OrganizationDetailPage : onglets Services, Horaires et Infos', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          organizationRepositoryProvider.overrideWithValue(
            const MockOrganizationRepository(latency: Duration.zero),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('fr'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: appSupportedLocales,
          home: OrganizationDetailPage(organizationId: 'org-horizon'),
        ),
      ),
    );
    await _settle(tester);

    // Onglet Services par défaut.
    expect(find.text('Ouverture de compte'), findsWidgets);
    expect(find.text('4 pièces'), findsWidgets);
    expect(find.byKey(const ValueKey('org-take-ticket-cta')), findsOneWidget);

    // Onglet Horaires : 7 lignes, dimanche fermé.
    await tester.tap(find.byKey(const ValueKey('org-tab-hours')));
    await _settle(tester);
    expect(find.text('08:00 – 17:00'), findsWidgets);
    expect(find.text('Fermé'), findsOneWidget);

    // Onglet Infos : adresse et bouton itinéraire.
    await tester.tap(find.byKey(const ValueKey('org-tab-info')));
    await _settle(tester);
    expect(find.text("Boulevard de l'Uprona, Bujumbura"), findsOneWidget);
    expect(find.byKey(const ValueKey('org-directions-cta')), findsOneWidget);
  });

  testWidgets('ServiceDetailPage : checklist persistante et étapes numérotées', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // En testWidgets (zone fake-async), aucune vraie E/S disque n'est lancée :
    // le magasin reste en mémoire (ouvreur de dossier qui échoue volontairement).
    final store = DocumentChecklistStore(
      directoryLoader: () async =>
          throw UnsupportedError('pas de disque en test widget'),
    );

    const service = AgencyService(
      id: 'sv-check',
      name: 'Ouverture de compte',
      waitingCount: 6,
      description:
          'Accueil au guichet\nVérification du dossier\nRemise de la carte',
      requirements:
          'CNI ou passeport\n2 photos passeport\nJustificatif de domicile',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          documentChecklistStoreProvider.overrideWithValue(store),
          slotExplorerServiceProvider.overrideWithValue(
            _FakeExplorer(const []),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('fr'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: appSupportedLocales,
          home: ServiceDetailPage(
            organizationId: 'org-1',
            organizationName: 'Banque Horizon',
            agencyId: 'br-1',
            agencyName: 'Agence Centre',
            service: service,
          ),
        ),
      ),
    );
    await _settle(tester);

    expect(find.text('0/3 prêtes'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('service-doc-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('service-doc-2')));
    await _settle(tester);

    expect(find.text('2/3 prêtes'), findsOneWidget);
    final saved = await store.read('sv-check');
    expect(saved, {'CNI ou passeport', 'Justificatif de domicile'});

    await tester.ensureVisible(find.text('Remise de la carte'));
    await _settle(tester);
    expect(find.text('Accueil au guichet'), findsOneWidget);
    expect(find.text('Vérification du dossier'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('service-detail-ticket-cta')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('service-detail-rdv-cta')),
      findsOneWidget,
    );
  });

  testWidgets(
    'Flèche retour : revient à l’écran précédent (fiche entreprise et '
    'fiche service)',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      const service = AgencyService(
        id: 'sv-nav',
        name: 'Ouverture de compte',
        waitingCount: 4,
        description: 'Accueil au guichet',
        requirements: 'CNI',
      );

      Widget wrap(Widget home) => ProviderScope(
        overrides: [
          organizationRepositoryProvider.overrideWithValue(
            const MockOrganizationRepository(latency: Duration.zero),
          ),
          documentChecklistStoreProvider.overrideWithValue(
            DocumentChecklistStore(
              directoryLoader: () async =>
                  throw UnsupportedError('pas de disque en test widget'),
            ),
          ),
          slotExplorerServiceProvider.overrideWithValue(
            _FakeExplorer(const []),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('fr'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: appSupportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Ecran source'),
                    ElevatedButton(
                      key: const ValueKey('open-org'),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const OrganizationDetailPage(
                            organizationId: 'org-horizon',
                          ),
                        ),
                      ),
                      child: const Text('Ouvrir org'),
                    ),
                    ElevatedButton(
                      key: const ValueKey('open-service'),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ServiceDetailPage(
                            organizationId: 'org-horizon',
                            organizationName: 'Banque Horizon',
                            agencyId: 'hor-1',
                            agencyName: 'Agence Centre',
                            service: service,
                          ),
                        ),
                      ),
                      child: const Text('Ouvrir service'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpWidget(wrap(const SizedBox.shrink()));
      await _settle(tester);

      await tester.tap(find.byKey(const ValueKey('open-org')));
      await _settle(tester);
      expect(find.byKey(const ValueKey('org-detail-back')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('org-detail-back')));
      await _settle(tester);
      expect(find.byType(OrganizationDetailPage), findsNothing);
      expect(find.text('Ecran source'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('open-service')));
      await _settle(tester);
      expect(find.byKey(const ValueKey('service-detail-back')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('service-detail-back')));
      await _settle(tester);
      expect(find.byType(ServiceDetailPage), findsNothing);
      expect(find.text('Ecran source'), findsOneWidget);
    },
  );

  testWidgets('Flèche retour : présente même quand la page est ouverte en '
      'racine (lien profond sans canPop)', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          organizationRepositoryProvider.overrideWithValue(
            const MockOrganizationRepository(latency: Duration.zero),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('fr'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: appSupportedLocales,
          home: OrganizationDetailPage(organizationId: 'org-horizon'),
        ),
      ),
    );
    await _settle(tester);
    expect(find.byKey(const ValueKey('org-detail-back')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Petit écran 360×640 : aucun débordement et boutons >= 44 px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Widget wrap(Widget home) => ProviderScope(
      overrides: [
        organizationRepositoryProvider.overrideWithValue(
          const MockOrganizationRepository(latency: Duration.zero),
        ),
        documentChecklistStoreProvider.overrideWithValue(
          DocumentChecklistStore(
            directoryLoader: () async =>
                throw UnsupportedError('pas de disque en test widget'),
          ),
        ),
        slotExplorerServiceProvider.overrideWithValue(_FakeExplorer(const [])),
      ],
      child: MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: appSupportedLocales,
        home: home,
      ),
    );

    await tester.pumpWidget(
      wrap(const OrganizationDetailPage(organizationId: 'org-horizon')),
    );
    await _settle(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('org-tab-info')));
    await _settle(tester);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      wrap(
        const AgencyServicesPage(
          organizationId: 'org-horizon',
          agencyId: 'hor-1',
        ),
      ),
    );
    await _settle(tester);
    expect(tester.takeException(), isNull);
    final rdvButtons = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          ((w.key as ValueKey<String>).value).startsWith('service-rdv-'),
    );
    expect(rdvButtons, findsWidgets);
    expect(tester.getSize(rdvButtons.first).height, greaterThanOrEqualTo(44));

    const longService = AgencyService(
      id: 'sv-long',
      name: 'Consultation spécialisée de médecine interne',
      waitingCount: 18,
      estimatedWaitMinutes: null,
      avgDurationMinutes: 45,
      description:
          'Accueil et triage\nExamen médical complet\nOrdonnance détaillée',
      requirements:
          'Pièce d’identité nationale ou passeport en cours de validité\nCarnet de santé et carte de mutuelle\nOrdonnance du médecin traitant',
    );
    await tester.pumpWidget(
      wrap(
        const ServiceDetailPage(
          organizationId: 'org-1',
          organizationName: 'Clinique Internationale du Lac Tanganyika',
          agencyId: 'br-1',
          agencyName: 'Agence Principale du Boulevard de l’Uprona',
          service: longService,
        ),
      ),
    );
    await _settle(tester);
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await _settle(tester);
    expect(tester.takeException(), isNull);
  });
}
