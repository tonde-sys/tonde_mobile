import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/organizations/domain/entities/organization.dart';
import 'package:tonde/features/organizations/domain/repositories/organization_repository.dart';

/// Données fictives approuvées par Vizane (2026-11-09) pour la démo à
/// présenter. Tout est en mémoire : aucun endpoint, payload ou contrat
/// backend n'est inventé. À remplacer par l'implémentation Dio dès
/// réception du contrat backend réel (voir DECISIONS.md).
final class MockOrganizationRepository implements OrganizationRepository {
  const MockOrganizationRepository({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Délai artificiel pour rendre les états de chargement visibles en démo.
  final Duration latency;

  static const List<Organization> _organizations = [
    Organization(
      id: 'org-horizon',
      name: 'Banque Horizon',
      type: OrganizationType.bank,
      city: 'Bujumbura',
      description:
          'Banque commerciale au service des particuliers, des entreprises et des commerçants du Burundi.',
      supportPhone: '+257 22 25 14 20',
      supportEmail: 'accueil@banque-horizon.example.bi',
      supportHours: 'Lun – Ven : 08h00 – 17h00',
    ),
    Organization(
      id: 'org-aurore',
      name: 'Microfinance Aurore',
      type: OrganizationType.bank,
      city: 'Bujumbura',
      description:
          'Institution de microfinance proche des quartiers : épargne, micro-crédit et transferts simples.',
      supportPhone: '+257 22 27 30 18',
      supportEmail: 'contact@microfinance-aurore.example.bi',
      supportHours: 'Lun – Sam : 08h30 – 16h30',
    ),
    Organization(
      id: 'org-solidarite',
      name: 'Banque Solidarité',
      type: OrganizationType.bank,
      city: 'Bujumbura',
      description:
          'Services bancaires de proximité, opérations en espèces et change de devises.',
      supportPhone: '+257 22 24 55 60',
      supportEmail: 'relationclient@banque-solidarite.example.bi',
      supportHours: 'Lun – Ven : 08h00 – 16h30',
    ),
    Organization(
      id: 'org-espoir',
      name: 'Clinique Espoir',
      type: OrganizationType.health,
      city: 'Bujumbura',
      description:
          'Centre médical polyvalent : consultations, analyses de laboratoire, pharmacie et maternité.',
      supportPhone: '+257 22 28 71 42',
      supportEmail: 'accueil@clinique-espoir.example.bi',
      supportHours: 'Accueil ouvert 7 jours sur 7',
    ),
    Organization(
      id: 'org-ubuzima',
      name: 'Polyclinique Ubuzima',
      type: OrganizationType.health,
      city: 'Gitega',
      description:
          'Polyclinique de référence pour les consultations spécialisées, l’imagerie et la vaccination.',
      supportPhone: '+257 22 40 12 95',
      supportEmail: 'contact@polyclinique-ubuzima.example.bi',
      supportHours: 'Lun – Dim : 07h30 – 19h00',
    ),
  ];

  static const Map<String, dynamic> _bankHours = {
    'monday': {'open': '08:00', 'close': '17:00'},
    'tuesday': {'open': '08:00', 'close': '17:00'},
    'wednesday': {'open': '08:00', 'close': '17:00'},
    'thursday': {'open': '08:00', 'close': '17:00'},
    'friday': {'open': '08:00', 'close': '17:00'},
    'saturday': {'open': '08:30', 'close': '13:00'},
  };

  static const Map<String, dynamic> _clinicHours = {
    'monday': {'open': '07:30', 'close': '19:00'},
    'tuesday': {'open': '07:30', 'close': '19:00'},
    'wednesday': {'open': '07:30', 'close': '19:00'},
    'thursday': {'open': '07:30', 'close': '19:00'},
    'friday': {'open': '07:30', 'close': '19:00'},
    'saturday': {'open': '07:30', 'close': '17:00'},
    'sunday': {'open': '08:00', 'close': '14:00'},
  };

  static const Map<String, List<Agency>> _agencies = {
    'org-horizon': [
      Agency(
        id: 'hor-1',
        name: 'Agence Bujumbura Centre',
        address: "Boulevard de l'Uprona, Bujumbura",
        waitingCount: 18,
        operatingHours: _bankHours,
      ),
      Agency(
        id: 'hor-2',
        name: 'Agence Gitega',
        address: 'Avenue de la Cathédrale, Gitega',
        waitingCount: 12,
        operatingHours: _bankHours,
      ),
      Agency(
        id: 'hor-3',
        name: 'Agence Ngozi',
        address: 'Rue du Marché, Ngozi',
        waitingCount: 15,
        operatingHours: _bankHours,
      ),
    ],
    'org-aurore': [
      Agency(
        id: 'aur-1',
        name: 'Agence Kamenge',
        address: 'Avenue Mwaro, Bujumbura',
        waitingCount: 11,
        operatingHours: _bankHours,
      ),
      Agency(
        id: 'aur-2',
        name: 'Agence Kinama',
        address: "Rue de l'École, Bujumbura",
        waitingCount: 14,
        operatingHours: _bankHours,
      ),
    ],
    'org-solidarite': [
      Agency(
        id: 'sol-1',
        name: 'Agence Rohero',
        address: 'Chaussée Prince Louis Rwagasore, Bujumbura',
        waitingCount: 16,
        operatingHours: _bankHours,
      ),
      Agency(
        id: 'sol-2',
        name: 'Agence Mutakura',
        address: 'Avenue du Large, Bujumbura',
        waitingCount: 10,
        operatingHours: _bankHours,
      ),
    ],
    'org-espoir': [
      Agency(
        id: 'esp-1',
        name: 'Centre Bujumbura',
        address: 'Avenue du Stade, Bujumbura',
        waitingCount: 20,
        operatingHours: _clinicHours,
      ),
      Agency(
        id: 'esp-2',
        name: 'Antenne Gatumba',
        address: 'Route Nationale 5, Gatumba',
        waitingCount: 13,
        operatingHours: _clinicHours,
      ),
    ],
    'org-ubuzima': [
      Agency(
        id: 'ubu-1',
        name: 'Site Gitega',
        address: "Rue de l'Hôpital, Gitega",
        waitingCount: 10,
        operatingHours: _clinicHours,
      ),
      Agency(
        id: 'ubu-2',
        name: 'Site Ngozi',
        address: 'Avenue du Centre, Ngozi',
        waitingCount: 17,
        operatingHours: _clinicHours,
      ),
    ],
  };

  /// Catalogue des services par organisation :
  /// (identifiant, nom, précision courte, déroulement, pièces à apporter).
  static const Map<String, List<(String, String, String, String, String)>>
  _serviceCatalog = {
    'org-horizon': [
      (
        'account',
        'Ouverture de compte',
        'Compte courant, épargne, carte',
        'Accueil et vérification de votre dossier au guichet dédié.\nOuverture du dossier et signature du contrat de compte.\nRemise de la carte et activation des services bancaires.',
        'Pièce d’identité nationale (CNI) ou passeport\nJustificatif de domicile\n2 photos passeport\nRelevé bancaire ou recommandation d’un client',
      ),
      (
        'cash',
        'Retrait & dépôt',
        'Opérations au guichet et change',
        'Présentation du ticket au guichet caisse.\nVérification de la carte et de la pièce d’identité.\nSignature du bordereau et remise des fonds.',
        'Carte bancaire ou numéro de compte\nPièce d’identité nationale',
      ),
      (
        'transfer',
        'Virement',
        'Virements nationaux et internationaux',
        'Accueil et contrôle du bénéficiaire.\nSaisie de l’ordre de virement.\nValidation et reçu de transaction.',
        'Pièce d’identité\nCoordonnées IBAN du bénéficiaire\nJustificatif de fonds pour les gros montants',
      ),
      (
        'credit',
        'Crédit & financement',
        'Crédit personnel et habitat',
        'Entretien initial avec le conseiller crédit.\nConstitution et étude du dossier.\nSignature de l’offre et déblocage des fonds.',
        'Pièce d’identité\n3 derniers relevés de compte\nBulletins de salaire ou certificat de revenus\nFacture proforma du bien ou du service',
      ),
    ],
    'org-aurore': [
      (
        'account',
        'Ouverture de compte',
        'Compte épargne et carte',
        'Accueil au guichet.\nSignature du contrat d’épargne.',
        'Pièce d’identité\n1 photo passeport',
      ),
      (
        'credit',
        'Micro-crédit',
        'Crédit de groupe et crédit individuel',
        'Dépôt de la demande.\nVisite du comité de crédit.\nDéblocage après validation.',
        'Pièce d’identité\nAttestation de revenus\nGarantie du groupe solidaire',
      ),
      (
        'transfer',
        'Virement',
        "Transfert d'argent et paiement",
        'Vérification au guichet.\nPaiement immédiat.',
        'Pièce d’identité\nCode de retrait',
      ),
    ],
    'org-solidarite': [
      (
        'cash',
        'Retrait & dépôt',
        'Opérations en espèces',
        'Présentation au guichet caisse.\nVérification et remise des fonds.',
        'Carte bancaire\nPièce d’identité',
      ),
      (
        'transfer',
        'Virement',
        'Virements et paiements',
        'Contrôle du bénéficiaire.\nValidation du transfert.',
        'Pièce d’identité\nRIB du bénéficiaire',
      ),
      (
        'change',
        'Change',
        'Devises et opérations au guichet',
        'Comptage au guichet de change.\nRemise de la monnaie locale.',
        'Pièce d’identité\nDevises à changer',
      ),
    ],
    'org-espoir': [
      (
        'consult',
        'Consultation générale',
        'Médecine générale et suivi',
        'Enregistrement et prise de tension à l’accueil.\nConsultation par le médecin généraliste.\nPrescription et orientation si besoin.',
        'Carte d’assurance ou de mutuelle\nCarnet de santé\nOrdonnances en cours',
      ),
      (
        'lab',
        'Laboratoire',
        'Analyses et prélèvements',
        'Accueil et vérification de la prescription.\nPrélèvement au laboratoire.\nRemise des résultats sous 24 à 48 h.',
        'Ordonnance médicale\nCarte d’assurance\nÊtre à jeun pour les analyses de sang',
      ),
      (
        'pharma',
        'Pharmacie',
        'Délivrance des médicaments',
        'Dépôt de l’ordonnance au comptoir.\nPréparation et délivrance du traitement.',
        'Ordonnance originale\nCarte d’assurance',
      ),
      (
        'maternity',
        'Maternité',
        'Suivi de grossesse et accouchement',
        'Accueil par la sage-femme.\nConsultation et contrôle prénatal.\nPlanification du suivi.',
        'Carnet de maternité\nPièce d’identité\nRésultats d’échographie',
      ),
    ],
    'org-ubuzima': [
      (
        'consult',
        'Consultation',
        'Médecine générale et spécialisée',
        'Accueil et tri médical.\nConsultation médicale.\nOrdonnance ou examens complémentaires.',
        'Carte d’assurance\nCarnet de santé',
      ),
      (
        'imaging',
        'Imagerie',
        'Échographie et radiologie',
        'Vérification de la prescription.\nExamen d’imagerie.\nCompte rendu radiologique.',
        'Ordonnance du médecin\nPièce d’identité',
      ),
      (
        'vaccine',
        'Vaccination',
        'Vaccins enfants et adultes',
        'Accueil et contrôle du carnet.\nAdministration du vaccin.\nObservation de 15 minutes sur place.',
        'Carnet de vaccination\nPièce d’identité',
      ),
    ],
  };

  Future<void> _wait() => Future<void>.delayed(latency);

  @override
  Future<List<Organization>> fetchOrganizations() async {
    await _wait();
    return _organizations;
  }

  @override
  Future<List<Agency>> fetchAgencies(String organizationId) async {
    await _wait();
    return _agencies[organizationId] ?? const [];
  }

  @override
  Future<List<AgencyService>> fetchServices({
    required String organizationId,
    required String agencyId,
  }) async {
    await _wait();
    final catalog = _serviceCatalog[organizationId] ?? const [];
    final queue = _agencyQueue(organizationId, agencyId);
    return [
      for (var index = 0; index < catalog.length; index++)
        AgencyService(
          id: '$agencyId-${catalog[index].$1}',
          name: catalog[index].$2,
          description: catalog[index].$4,
          requirements: catalog[index].$5,
          avgDurationMinutes: 10 + (index % 4) * 5,
          // Chaque service tient une file de 10 à 20 personnes : en dessous,
          // la démonstration ne montre pas l'attente ; au-delà, elle décourage.
          // Le calcul reste déterministe, donc stable d'un affichage à l'autre.
          waitingCount: 10 + ((queue * 3 + index * 7) % 11),
          // Estimation déterministe : environ 2 minutes par personne en file,
          // avec une base de 5 minutes. Stable d'un affichage à l'autre, comme
          // le compte de file, pour que la démonstration reste cohérente.
          estimatedWaitMinutes: 5 + 2 * (10 + ((queue * 3 + index * 7) % 11)),
        ),
    ];
  }

  static int _agencyQueue(String organizationId, String agencyId) {
    for (final agency in _agencies[organizationId] ?? const <Agency>[]) {
      if (agency.id == agencyId) {
        return agency.waitingCount;
      }
    }
    return 0;
  }
}
