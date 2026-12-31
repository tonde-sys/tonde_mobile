// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'TONDE';

  @override
  String get foundationTitle => 'Socle technique';

  @override
  String get foundationStatus => 'Phase 1 — Fondation';

  @override
  String get foundationDescription =>
      'Cette application est en cours de construction. Aucune donnée bancaire ou de santé n\'est encore connectée.';

  @override
  String get notFoundTitle => 'Page introuvable';

  @override
  String get notFoundDescription => 'La page demandée n\'existe pas.';

  @override
  String get backToHome => 'Retour à l\'accueil';

  @override
  String get organizationsSearchHint => 'Rechercher une organisation';

  @override
  String get organizationsEmpty => 'Aucune organisation disponible.';

  @override
  String get organizationsNoResults =>
      'Aucune organisation ne correspond à votre recherche.';

  @override
  String get loadError =>
      'Impossible de charger les données. Vérifiez votre connexion et réessayez.';

  @override
  String get retry => 'Réessayer';

  @override
  String get organizationTypeBank => 'Banque';

  @override
  String get organizationTypeHealth => 'Santé';

  @override
  String get agenciesTitle => 'Agences';

  @override
  String get agenciesEmpty => 'Aucune agence disponible pour le moment.';

  @override
  String get agencyOpen => 'Ouverte';

  @override
  String agencyOpenUntil(String time) {
    return 'Ouverte · ferme à $time';
  }

  @override
  String get agencyClosed => 'Fermée';

  @override
  String agencyClosedUntil(String time) {
    return 'Fermée · ouvre à $time';
  }

  @override
  String queueCountSemantics(Object count) {
    return '$count personnes dans la file';
  }

  @override
  String queueAhead(Object count) {
    return '$count personnes devant vous';
  }

  @override
  String get takeTicket => 'Prendre un ticket';

  @override
  String get ticketNumberLabel => 'Votre numéro de ticket';

  @override
  String ticketPositionLabel(Object position) {
    return 'Position dans la file : $position';
  }

  @override
  String get ticketActiveTitle => 'Ticket actif';

  @override
  String ticketSuccessNote(Object agency) {
    return 'Présentez-vous à $agency.';
  }

  @override
  String get ticketConflictTitle => 'Vous avez déjà un ticket actif';

  @override
  String ticketConflictBody(Object agency, Object number) {
    return 'Un seul ticket actif à la fois. Votre ticket : $number — $agency.';
  }

  @override
  String get viewMyTicket => 'Voir mon ticket';

  @override
  String get backToAgencies => 'Retour aux agences';

  @override
  String get loginTitle => 'Connexion';

  @override
  String get loginSubtitle => 'Connectez-vous pour gérer vos files d\'attente.';

  @override
  String get emailLabel => 'Adresse e-mail';

  @override
  String get passwordLabel => 'Mot de passe';

  @override
  String get loginButton => 'Se connecter';

  @override
  String get noAccount => 'Pas encore de compte ?';

  @override
  String get registerLink => 'Créer un compte';

  @override
  String get registerTitle => 'Inscription';

  @override
  String get registerSubtitle => 'Créez votre compte TONDE.';

  @override
  String get nameLabel => 'Nom complet';

  @override
  String get registerButton => 'S\'inscrire';

  @override
  String get haveAccount => 'Déjà un compte ?';

  @override
  String get loginLink => 'Se connecter';

  @override
  String get invalidCredentials => 'Adresse e-mail ou mot de passe incorrect.';

  @override
  String get emailTaken => 'Cette adresse e-mail est déjà utilisée.';

  @override
  String get fieldRequired => 'Ce champ est obligatoire.';

  @override
  String get tagline => 'Votre temps a de la valeur';

  @override
  String get heroTitle => 'Prenez votre ticket, suivez votre tour';

  @override
  String get heroBody =>
      'Plus besoin d\'attendre debout : votre téléphone vous prévient quand votre tour approche.';

  @override
  String get heroCta => 'Prendre un ticket';

  @override
  String get homeQuickReturnTitle => 'Comme la dernière fois';

  @override
  String get peopleAhead => 'personnes avant vous';

  @override
  String estimatedTime(int minutes) {
    return 'Temps estimé : $minutes min';
  }

  @override
  String get seePosition => 'Voir ma position';

  @override
  String get heroTitleActive => 'Vous êtes dans la file';

  @override
  String get heroBodyActive =>
      'Votre position se met à jour en temps réel. Restez à portée de voix du guichet.';

  @override
  String get resumeTicket => 'Reprendre mon ticket';

  @override
  String get resumeSuccess => 'Votre ticket est de retour dans la file.';

  @override
  String get resumeWindowExpired =>
      'Le délai de reprise est écoulé. Prenez un nouveau ticket.';

  @override
  String get resumeMaxMissed =>
      'Trop d\'absences : la reprise n\'est plus possible. Prenez un nouveau ticket.';

  @override
  String get resumeFailed =>
      'La reprise n\'a pas abouti. Réessayez dans un instant.';

  @override
  String ticketAbsentNote(String time) {
    return 'Vous ne vous êtes pas présenté. Reprenez votre ticket avant $time.';
  }

  @override
  String get ticketClosedServedTitle => 'Votre passage est terminé';

  @override
  String ticketClosedServedBody(String number) {
    return 'Le guichet a clôturé le ticket $number. Vous pouvez en reprendre un quand vous voulez.';
  }

  @override
  String get ticketClosedExpiredTitle => 'Votre ticket a expiré';

  @override
  String ticketClosedExpiredBody(String number) {
    return 'Le ticket $number n\'est plus dans la file. Reprenez un ticket pour être rappelé.';
  }

  @override
  String get myOrganizations => 'Mes organisations';

  @override
  String get viewAll => 'Voir tout';

  @override
  String get needHelp => 'Besoin d\'aide ?';

  @override
  String get helpBody => 'Notre équipe est là pour vous assister.';

  @override
  String get contact => 'Contacter';

  @override
  String get noActiveTicket => 'Aucun ticket actif';

  @override
  String get noActiveTicketBody =>
      'Prenez un ticket dans une agence pour suivre votre position en temps réel.';

  @override
  String get comingSoon => 'Bientôt disponible';

  @override
  String get logout => 'Se déconnecter';

  @override
  String get profileTitle => 'Mon profil';

  @override
  String get aboutTitle => 'À propos';

  @override
  String get tabHome => 'Accueil';

  @override
  String get tabTickets => 'Tickets';

  @override
  String get tabNotifications => 'Notifications';

  @override
  String get tabAssistance => 'Assistance';

  @override
  String get tabMore => 'Plus';

  @override
  String get tabRendezvous => 'Rendez-vous';

  @override
  String get rdvRefresh => 'Actualiser';

  @override
  String get rdvRetry => 'Réessayer';

  @override
  String get rdvCancel => 'Annuler le rendez-vous';

  @override
  String get rdvSlotLabel => 'Créneau';

  @override
  String get rdvEmptyTitle => 'Aucun rendez-vous';

  @override
  String get rdvEmptyBody => 'Vos rendez-vous apparaîtront ici.';

  @override
  String get rdvStatusPending => 'En attente';

  @override
  String get rdvStatusConfirmed => 'Confirmé';

  @override
  String get rdvStatusCompleted => 'Terminé';

  @override
  String get rdvStatusCancelled => 'Annulé';

  @override
  String get rdvStatusAbsent => 'Absent';

  @override
  String get notifWelcome => 'Bienvenue sur TONDE';

  @override
  String get notifWelcomeBody => 'Votre compte de démonstration est prêt.';

  @override
  String get notifQueue => 'Votre file avance';

  @override
  String get notifQueueBody =>
      'Vous gagnez des places dans la file d\'attente.';

  @override
  String get notifAgency => 'Nouvelle agence disponible';

  @override
  String get notifAgencyBody =>
      'De nouvelles agences viennent d\'être ajoutées.';

  @override
  String get profileEmail => 'Adresse e-mail';

  @override
  String get profilePhone => 'Téléphone';

  @override
  String get profileRole => 'Rôle';

  @override
  String get profileOrganization => 'Organisation';

  @override
  String get profileMemberSince => 'Membre depuis';

  @override
  String get profileAccountInfo => 'Informations du compte';

  @override
  String get profileNotAvailable => 'Non renseigné';

  @override
  String get editProfile => 'Modifier le profil';

  @override
  String get editProfileTitle => 'Modifier mes informations';

  @override
  String get save => 'Enregistrer';

  @override
  String get cancel => 'Annuler';

  @override
  String get profileUpdated => 'Profil mis à jour';

  @override
  String get profileUpdateFailed => 'Impossible de mettre à jour le profil.';

  @override
  String get invalidEmail => 'Adresse e-mail invalide.';

  @override
  String get invalidPhone => 'Numéro de téléphone invalide.';

  @override
  String get trackingTitle => 'Suivi en direct';

  @override
  String get trackingStatusWaiting => 'En attente';

  @override
  String get trackingStatusCalled => 'Appelé';

  @override
  String get trackingStatusInService => 'En cours';

  @override
  String get trackingStatusAbsent => 'Absent';

  @override
  String get trackingCalledNow => 'Au guichet maintenant';

  @override
  String get trackingYourTicket => 'Votre ticket';

  @override
  String get trackingPosition => 'Votre position';

  @override
  String trackingYouAre(int position) {
    return 'Vous êtes n°$position dans la file';
  }

  @override
  String get trackingQrHint => 'Présentez ce code au guichet';

  @override
  String get trackingLive => 'Direct';

  @override
  String get trackingPolling => 'Mode secours';

  @override
  String trackingUpdatedAt(String time) {
    return 'Mis à jour à $time';
  }

  @override
  String get trackingCalledBanner => 'C\'est votre tour';

  @override
  String get trackingCalledBannerBody => 'Présentez votre QR code au guichet.';

  @override
  String get trackingWaitTime => 'Attente estimée';

  @override
  String trackingMinutesValue(int minutes) {
    return '$minutes min';
  }

  @override
  String get trackingEtaUnavailable => 'Estimation en cours';

  @override
  String get trackingEtaSoon => 'Bientôt votre tour';

  @override
  String trackingCounterPaused(Object counter) {
    return '$counter est en pause.';
  }

  @override
  String trackingCounterPausedUntil(Object counter, Object time) {
    return '$counter est en pause jusqu\'à $time.';
  }

  @override
  String get trackingInQueue => 'dans la file';

  @override
  String get offlineMode => 'Mode hors ligne';

  @override
  String get offlineLocalData => 'Affichage des données locales';

  @override
  String get offlinePendingSync => 'En attente de synchronisation';

  @override
  String offlinePendingActions(int count) {
    return '$count action(s) en attente';
  }

  @override
  String get ticketPendingSync => 'Non synchronisé';

  @override
  String get trackingPendingTitle => 'Suivi en attente';

  @override
  String get trackingPendingBody =>
      'Votre ticket est enregistré sur ce téléphone. Le suivi en direct démarrera dès le retour du réseau.';

  @override
  String get ticketPendingTitle => 'Ticket enregistré hors ligne';

  @override
  String get ticketPendingNote =>
      'Il sera confirmé et synchronisé dès le retour du réseau.';

  @override
  String get moreSettings => 'Préférences';

  @override
  String get moreLanguage => 'Langue';

  @override
  String get moreAppearance => 'Apparence';

  @override
  String get languageSystem => 'Système';

  @override
  String get themeSystem => 'Système';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutBody =>
      'Application citoyenne de gestion des files d\'attente pour les banques et les établissements de santé au Burundi.';

  @override
  String get ticketDetailsTitle => 'Détails du ticket';

  @override
  String get passYourNumber => 'Votre numéro de ticket';

  @override
  String get passDesk => 'Guichet';

  @override
  String get passDeskPending => 'En attente';

  @override
  String get passPendingQr =>
      'Le QR code apparaîtra dès la synchronisation du ticket.';

  @override
  String get passOpenDetails => 'Voir le détail du ticket';

  @override
  String ticketSemantics(String number, int position) {
    return 'Ticket $number, position $position dans la file';
  }

  @override
  String get detailsQueue => 'File d\'attente';

  @override
  String get detailsInstitution => 'Institution';

  @override
  String get detailsName => 'Nom';

  @override
  String get detailsAgency => 'Agence';

  @override
  String get detailsAddress => 'Adresse';

  @override
  String get detailsTicket => 'Ticket';

  @override
  String get detailsPeopleAhead => 'Personnes devant vous';

  @override
  String get detailsCalledNumber => 'Numéro appelé';

  @override
  String get detailsCounter => 'Guichet';

  @override
  String get detailsIssuedAt => 'Émis le';

  @override
  String get detailsNumber => 'Numéro';

  @override
  String get detailsStatus => 'Statut';

  @override
  String get detailsRefresh => 'Actualiser le suivi';

  @override
  String get detailsRefreshing => 'Actualisation…';

  @override
  String get detailsNotifications => 'Notifications du ticket';

  @override
  String get detailsNotificationsEmpty => 'Aucune notification pour ce ticket.';

  @override
  String get detailsCancel => 'Annuler le ticket';

  @override
  String detailsCancelTitle(String number) {
    return 'Annuler le ticket $number ?';
  }

  @override
  String get detailsCancelBody =>
      'Votre place sera libérée immédiatement. Cette action est définitive : il faudra reprendre un ticket à l\'accueil.';

  @override
  String get detailsCancelKeep => 'Conserver mon ticket';

  @override
  String get detailsCancelConfirm => 'Oui, annuler';

  @override
  String get detailsCancelled => 'Ticket annulé';

  @override
  String get detailsQrTitle => 'Pass de validation';

  @override
  String get servicesTitle => 'Services';

  @override
  String get servicesChooseHint =>
      'Choisissez le service qui correspond à votre demande.';

  @override
  String get servicesEmpty => 'Aucun service disponible pour cette agence.';

  @override
  String get serviceUnavailable =>
      'Ce service n\'est plus proposé par cette agence. Choisissez-en un autre.';

  @override
  String get changeService => 'Changer de service';

  @override
  String get rdvChange => 'Modifier';

  @override
  String get detailsService => 'Service';

  @override
  String serviceEstimatedWait(int minutes) {
    return '≈ $minutes min';
  }

  @override
  String get serviceEstimatedWaitLabel => 'Attente estimée';

  @override
  String get serviceEstimatedWaitUnavailable => 'Estimation…';

  @override
  String get ticketCancelQuestion => 'Voulez-vous annuler le ticket ?';

  @override
  String ticketCancelBody(String number) {
    return 'Le ticket $number sera retiré de la file et votre place sera perdue.';
  }

  @override
  String get backToDashboard => 'Retour au tableau de bord';

  @override
  String get ticketServed => 'Terminé';

  @override
  String get onboardingSkip => 'Passer';

  @override
  String get onboardingNext => 'Suivant';

  @override
  String get onboardingBack => 'Précédent';

  @override
  String get onboardingStart => 'Commencer';

  @override
  String get onboardingTitle1 => 'Fini les files d\'attente interminables.';

  @override
  String get onboardingBody1 =>
      'Prenez votre ticket à distance et suivez l\'évolution de la file en temps réel depuis votre téléphone.';

  @override
  String get onboardingTitle2 => 'Arrivez juste à temps.';

  @override
  String get onboardingBody2 =>
      'Visualisez le nombre de personnes avant vous et recevez une alerte dès que votre tour approche.';

  @override
  String get onboardingTitle3 => 'Déjà un ticket papier ? Scannez-le.';

  @override
  String get onboardingBody3 =>
      'Scannez son QR code : votre position et l\'attente estimée s\'affichent sur votre mobile, où que vous soyez.';

  @override
  String get ticketServedNote =>
      'Votre passage est terminé. Vous pouvez reprendre un ticket à tout moment.';

  @override
  String notifTicketConfirmedTitle(String number) {
    return 'Votre ticket $number est confirmé';
  }

  @override
  String notifTicketConfirmedBody(String service, String agency) {
    return 'Vous êtes inscrit dans la file $service de l’agence $agency.';
  }

  @override
  String notifProgressTitle(int count) {
    return 'Encore $count personnes avant votre tour';
  }

  @override
  String notifProgressBody(int minutes) {
    return 'Temps d’attente estimé : $minutes minutes. Préparez vos documents.';
  }

  @override
  String notifProgressBodyNoEta(Object count) {
    return 'Encore $count personnes avant vous. Préparez vos documents.';
  }

  @override
  String get notifApproachingTitle => 'Votre tour approche !';

  @override
  String notifApproachingBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Il ne reste que $count personnes avant vous.',
      one: 'Il ne reste qu’une personne avant vous.',
    );
    return '$_temp0 Rapprochez-vous de l’agence.';
  }

  @override
  String get notifCalledTitle => 'C’est votre tour !';

  @override
  String notifCalledBody(String number, String counter) {
    return 'Le ticket $number est appelé au $counter. Présentez-vous immédiatement.';
  }

  @override
  String get notifReminderTitle => 'Votre ticket est toujours appelé';

  @override
  String notifReminderBody(String counter) {
    return 'Veuillez rejoindre le $counter sans attendre.';
  }

  @override
  String get notifAbsentTitle => 'Vous avez été marqué absent';

  @override
  String notifAbsentBody(String number) {
    return 'Le ticket $number a été marqué absent. Consultez l’application pour vérifier les possibilités de reprise.';
  }

  @override
  String get notifResumedTitle => 'Votre ticket a été réactivé';

  @override
  String notifResumedBody(String number) {
    return 'Le ticket $number est de nouveau dans la file d’attente.';
  }

  @override
  String get notifServedTitle => 'Votre passage est terminé';

  @override
  String get notifServedBody => 'Merci d’avoir utilisé TONDE !';

  @override
  String get notifCounterFallback => 'guichet';

  @override
  String get notifCenterEmpty => 'Aucune notification pour le moment';

  @override
  String get notifCenterEmptyBody =>
      'Vous serez prévenu à chaque étape de votre file d’attente.';

  @override
  String get moreNotifications => 'Notifications';

  @override
  String get moreNotificationsSubtitle =>
      'Alertes de file d’attente et appels au guichet';

  @override
  String get moreCallSound => 'Son à l’appel';

  @override
  String get moreCallSoundSubtitle =>
      'Fait sonner le téléphone quand votre numéro est appelé';

  @override
  String get notifDelete => 'Supprimer la notification';

  @override
  String notifUnreadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count non lues',
      one: '1 non lue',
      zero: 'Aucune non lue',
    );
    return '$_temp0';
  }

  @override
  String get profilePhotoTitle => 'Photo de profil';

  @override
  String get profilePhotoHint => 'Touchez la photo pour la changer';

  @override
  String get profilePhotoCamera => 'Prendre une photo';

  @override
  String get profilePhotoGallery => 'Choisir dans la galerie';

  @override
  String get profilePhotoRemove => 'Supprimer la photo';

  @override
  String get profilePhotoUpdated => 'Photo de profil mise à jour';

  @override
  String get profilePhotoRemoved => 'Photo de profil supprimée';

  @override
  String get profilePhotoFailed =>
      'Impossible de mettre à jour la photo de profil';

  @override
  String get emailInvalid => 'Saisissez une adresse e-mail valide.';

  @override
  String get networkError => 'Serveur injoignable. Vérifiez votre connexion.';

  @override
  String get organizationTypeOther => 'Autre';

  @override
  String get trackingStatusDone => 'Terminé';

  @override
  String get accountDisabled =>
      'Ce compte a été désactivé. Contactez votre organisation.';

  @override
  String get accountLocked =>
      'Trop de tentatives. Réessayez dans quelques minutes.';

  @override
  String get authErrorGeneric => 'La connexion a échoué. Réessayez.';

  @override
  String get authServerError =>
      'Le serveur rencontre un problème temporaire. Réessayez dans un instant.';

  @override
  String get passwordTooShort =>
      'Le mot de passe doit contenir au moins 8 caractères.';

  @override
  String get assistanceMyTicket => 'Mon ticket';

  @override
  String get assistanceFaq => 'Questions fréquentes';

  @override
  String get assistanceContact => 'Nous contacter';

  @override
  String get assistanceGiveFeedback => 'Donner mon avis';

  @override
  String get assistanceGiveFeedbackBody =>
      'Dites-nous comment s\'est passé votre passage.';

  @override
  String get assistanceReportBug => 'Signaler un problème';

  @override
  String get assistanceReportBugBody =>
      'Quelque chose ne fonctionne pas ? Décrivez-le.';

  @override
  String get assistanceMyFeedback => 'Mes retours';

  @override
  String get assistanceMyFeedbackBody => 'Suivez ce que vous nous avez envoyé.';

  @override
  String get assistanceFeedbackSection => 'Avis et retours';

  @override
  String get assistanceServiceStatus => 'État du service';

  @override
  String get helpCenterTitle => 'Centre d\'aide';

  @override
  String get helpCenterQuestion => 'Comment pouvons-nous vous aider ?';

  @override
  String get helpInstitutionTitle => 'Contacter mon institution';

  @override
  String get helpInstitutionBody =>
      'Une question concernant votre ticket ou le service de l\'agence.';

  @override
  String get helpInstitutionAction => 'Appeler l\'institution';

  @override
  String get helpTondeTitle => 'Contacter TONDE';

  @override
  String get helpTondeBody =>
      'Un problème technique avec l\'application ou votre compte.';

  @override
  String get helpTondeAction => 'Contacter le support';

  @override
  String get helpFaqBody => 'Consultez les réponses aux questions courantes.';

  @override
  String get helpFaqAction => 'Consulter la FAQ';

  @override
  String get helpFeedbackTitle => 'Votre avis compte';

  @override
  String get helpFeedbackBody =>
      'Dites-nous ce que vous voulez voir s\'améliorer dans TONDE.';

  @override
  String get supportTondeSubtitle => 'Support technique de l\'application';

  @override
  String get supportAlwaysOpen => 'Disponible 24 h/24, 7 j/7';

  @override
  String get supportChooseInstitution => 'Choisir mon institution';

  @override
  String get supportInstitutionEmpty =>
      'Aucune institution liée à votre compte.';

  @override
  String get supportInstitutionEmptyBody =>
      'Prenez un ticket ou parcourez les institutions pour trouver leurs coordonnées.';

  @override
  String get supportBrowseInstitutions => 'Parcourir les institutions';

  @override
  String get supportInstitutionNoChannel =>
      'Cette institution n\'a pas publié de coordonnées.';

  @override
  String get supportInstitutionNoChannelBody =>
      'Présentez-vous à l\'agence : le personnel vous répondra sur place.';

  @override
  String get supportCallInstitution => 'Appeler l\'institution';

  @override
  String get supportLoadFailed => 'Impossible de charger les coordonnées.';

  @override
  String get supportClose => 'Fermer';

  @override
  String get faqIntro => 'Les réponses aux questions qu\'on nous pose le plus.';

  @override
  String get feedbackIntro =>
      'Dites-nous ce qui marche, ce qui bloque, ou ce qui manque.';

  @override
  String get feedbackThanksTitle => 'Merci !';

  @override
  String get feedbackThanksBody =>
      'Votre message est bien arrivé. Nous le lisons tous les jours.';

  @override
  String get serviceReachable => 'Service joignable';

  @override
  String get serviceUnreachable => 'Service injoignable';

  @override
  String get faqTakeTicketTitle => 'Comment prendre un ticket ?';

  @override
  String get faqTakeTicketBody =>
      'Ouvrez l\'accueil, choisissez l\'organisation, l\'agence et le service, puis confirmez. Votre ticket apparaît aussitôt avec votre position.';

  @override
  String get faqAbsentTitle => 'Je n\'ai pas entendu mon appel, que faire ?';

  @override
  String get faqAbsentBody =>
      'Votre ticket passe en « absent » mais garde sa place un moment. Depuis l\'accueil, appuyez sur « Reprendre mon ticket » avant l\'heure affichée : vous retrouvez la file, à la fin de votre priorité.';

  @override
  String get faqExpiredTitle => 'Mon ticket a expiré';

  @override
  String get faqExpiredBody =>
      'Un ticket non réclamé à temps quitte la file. Prenez-en un nouveau : votre position sera calculée sur la file du moment.';

  @override
  String get faqPausedTitle => 'Le guichet est en pause';

  @override
  String get faqPausedBody =>
      'L\'heure de reprise s\'affiche sous le nom du guichet. Votre position ne bouge pas pendant la pause : seul le temps d\'attente estimé est reporté.';

  @override
  String get faqNotificationsTitle => 'Je ne reçois pas de notifications';

  @override
  String get faqNotificationsBody =>
      'Vérifiez que les notifications sont autorisées pour TONDE dans les réglages du téléphone, et que le mode silencieux n\'est pas actif. L\'application reste utilisable sans elles : le suivi s\'affiche à l\'écran.';

  @override
  String get faqTwoTicketsTitle => 'Puis-je prendre deux tickets ?';

  @override
  String get faqTwoTicketsBody =>
      'Non. Un seul ticket actif par compte, toutes organisations confondues : c\'est ce qui garantit que la file reste honnête pour tout le monde.';

  @override
  String get feedbackReviewTitle => 'Donner mon avis';

  @override
  String get feedbackBugTitle => 'Signaler un problème';

  @override
  String get feedbackCategory => 'Catégorie';

  @override
  String get feedbackCategoryReview => 'Avis';

  @override
  String get feedbackCategoryBug => 'Problème';

  @override
  String get feedbackCategorySuggestion => 'Suggestion';

  @override
  String get feedbackRating => 'Votre note';

  @override
  String get feedbackRatingHint => 'Facultatif';

  @override
  String get feedbackMessage => 'Votre message';

  @override
  String get feedbackMessageHint =>
      'Décrivez ce qui s\'est passé, en quelques phrases.';

  @override
  String feedbackMessageCounter(int count) {
    return '$count/1000';
  }

  @override
  String feedbackMessageTooShort(int count) {
    return 'Encore $count caractères.';
  }

  @override
  String get feedbackSubmit => 'Envoyer';

  @override
  String get feedbackSent => 'Merci, votre retour est envoyé.';

  @override
  String get feedbackRateLimited =>
      'Vous avez envoyé plusieurs retours récemment. Réessayez dans une heure.';

  @override
  String get feedbackAlreadySent =>
      'Vous avez déjà signalé ce ticket dans cette catégorie.';

  @override
  String get feedbackFailed => 'L\'envoi a échoué. Réessayez.';

  @override
  String get feedbackPrivacyNote =>
      'Votre retour est associé à votre compte et n\'est jamais publié.';

  @override
  String get feedbackHistoryTitle => 'Mes retours';

  @override
  String get feedbackHistoryEmpty => 'Aucun retour envoyé';

  @override
  String get feedbackHistoryEmptyBody =>
      'Vos avis et signalements apparaîtront ici, avec leur état de traitement.';

  @override
  String get feedbackStatusReceived => 'Reçu';

  @override
  String get feedbackStatusRead => 'Lu';

  @override
  String get feedbackStatusResolved => 'Traité';

  @override
  String get contactWhatsApp => 'WhatsApp';

  @override
  String get contactCall => 'Appeler';

  @override
  String get contactEmail => 'E-mail';

  @override
  String get contactNoChannel =>
      'Aucun moyen de contact n\'est configuré pour cette organisation.';

  @override
  String get contactOpenFailed => 'Impossible d\'ouvrir cette application.';

  @override
  String get errOfflineDetail =>
      'Vérifiez votre connexion, puis réessayez. Rien n\'a été perdu.';

  @override
  String get errTicketActive => 'Vous avez déjà un ticket en cours.';

  @override
  String get errTicketActiveDetail =>
      'Un seul ticket à la fois. Suivez celui-ci, ou annulez-le avant d\'en prendre un autre.';

  @override
  String get errBranchClosed => 'Cette agence est fermée.';

  @override
  String get errBranchClosedDetail =>
      'Les tickets ne peuvent être pris que pendant les heures d\'ouverture.';

  @override
  String get errDailyLimit => 'La limite de tickets du jour est atteinte.';

  @override
  String get errDailyLimitDetail =>
      'Réessayez demain, ou choisissez une autre agence.';

  @override
  String get errRateLimited => 'Trop de tentatives.';

  @override
  String get errRateLimitedDetail => 'Patientez un instant avant de réessayer.';

  @override
  String get errGracePeriod => 'Votre ticket n\'est pas encore reprenable.';

  @override
  String get errGracePeriodDetail =>
      'Le guichet vient de vous appeler. Attendez la fin du délai, puis réessayez.';

  @override
  String get errTicketGone => 'Ce ticket n\'existe plus.';

  @override
  String get errTicketGoneDetail =>
      'Il a peut-être été clôturé entre-temps. Prenez-en un nouveau si besoin.';

  @override
  String get errServer => 'Le service a rencontré un problème.';

  @override
  String get errServerDetail =>
      'Ce n\'est pas de votre fait. Réessayez dans un instant.';

  @override
  String get errValidation => 'Certaines informations sont invalides.';

  @override
  String get errForbidden =>
      'Cette action n\'est pas autorisée pour votre compte.';

  @override
  String get errUnexpected => 'Une erreur inattendue est survenue.';

  @override
  String get errUnexpectedDetail =>
      'Réessayez. Si cela persiste, signalez-le depuis l\'assistance.';

  @override
  String get errInProgress => 'Une demande identique est déjà en cours.';

  @override
  String get errTechnicalDetails => 'Détails techniques';

  @override
  String get actionChooseService => 'Choisir un service';

  @override
  String get actionTakeNewTicket => 'Prendre un ticket';

  @override
  String get actionWait => 'Patientez';

  @override
  String errRateLimitedSeconds(int seconds) {
    return 'Trop de tentatives. Patientez $seconds secondes.';
  }

  @override
  String errIncident(String id) {
    return 'Référence : $id';
  }

  @override
  String get widgetEmptyTitle => 'Aucun ticket';

  @override
  String get widgetEmptyBody => 'Touchez pour en prendre un';

  @override
  String widgetPosition(int position) {
    return 'Position $position';
  }

  @override
  String widgetEta(int minutes) {
    return '≈ $minutes min';
  }

  @override
  String widgetUpdated(String time) {
    return 'Mis à jour à $time';
  }

  @override
  String get widgetCounterPaused => 'Guichet en pause';

  @override
  String widgetCounterPausedUntil(String time) {
    return 'Pause jusqu\'à $time';
  }

  @override
  String get moreHomeWidget => 'Widget d\'écran d\'accueil';

  @override
  String get moreHomeWidgetSubtitle =>
      'Votre ticket visible sans ouvrir l\'application';

  @override
  String get homeWidgetPinConfirm =>
      'Confirmez l\'ajout dans la fenêtre du lanceur.';

  @override
  String get homeWidgetPinUnsupported =>
      'Votre lanceur ne permet pas d\'ajouter le widget depuis l\'application. Ajoutez-le depuis l\'écran d\'accueil.';

  @override
  String get homeWidgetInviteTitle => 'Suivez votre position depuis l\'accueil';

  @override
  String get homeWidgetInviteBody =>
      'Ajoutez le widget TONDE pour voir votre numéro, votre position et l\'attente sans ouvrir l\'application.';

  @override
  String get homeWidgetInviteAccept => 'Ajouter le widget';

  @override
  String get homeWidgetInviteLater => 'Plus tard';

  @override
  String get moreHomeWidgetAdded => 'Déjà sur votre écran d\'accueil';

  @override
  String get homeWidgetAlreadyPlaced =>
      'Le widget est déjà sur votre écran d\'accueil. Pour le retirer, maintenez-le appuyé.';

  @override
  String get passTitle => 'Votre ticket';

  @override
  String get passLive => 'En direct';

  @override
  String passTakenAt(String time) {
    return 'Pris à $time';
  }

  @override
  String passEtaClock(String time) {
    return 'Passage prévu vers $time';
  }

  @override
  String get passQrEnlarge => 'Agrandir le QR code';

  @override
  String get passProgressTitle => 'Votre progression';

  @override
  String get passAwaitingCall => 'En attente d\'appel';

  @override
  String get passViewDetails => 'Voir les détails';

  @override
  String get passOffline => 'Hors ligne';

  @override
  String get scanTitle => 'Scanner un ticket papier';

  @override
  String get scanHint => 'Placez le QR code du ticket dans le cadre';

  @override
  String get scanTorch => 'Lampe';

  @override
  String get scanNotTonde => 'Ce QR code n\'est pas un ticket TONDE.';

  @override
  String get scanPermissionTitle => 'Accès à la caméra refusé';

  @override
  String get scanPermissionBody =>
      'Autorisez la caméra dans les réglages du téléphone pour scanner votre ticket.';

  @override
  String get scanUnavailable =>
      'La caméra n\'est pas disponible sur cet appareil.';

  @override
  String get scannedTitle => 'Ticket papier';

  @override
  String get scannedReadOnly =>
      'Lecture seule : ce ticket n\'est pas lié à votre compte, vous ne recevrez pas d\'alerte. Tirez vers le bas pour actualiser.';

  @override
  String get scannedNotFoundTitle => 'Ticket introuvable';

  @override
  String get scannedNotFoundBody =>
      'Ce ticket n\'existe pas ou date de plus de 24 heures.';

  @override
  String get scanAgain => 'Scanner un autre ticket';

  @override
  String get homeScanAction => 'J\'ai un ticket papier';

  @override
  String closureWaited(int minutes) {
    return '$minutes min d\'attente';
  }

  @override
  String closureAtCounter(int minutes) {
    return '$minutes min au guichet';
  }

  @override
  String get historyTitle => 'Mes passages';

  @override
  String historyAverageWait(int minutes) {
    return 'Attente moyenne : $minutes min';
  }

  @override
  String get historyServed => 'Servi';

  @override
  String get historyCancelled => 'Annulé';

  @override
  String absentTimeLeft(String remaining) {
    return 'Encore $remaining pour reprendre votre place';
  }

  @override
  String get absentLastChance =>
      'Dernière chance : une nouvelle absence annulera votre ticket.';

  @override
  String get absentRecoveryRefused =>
      'Absences répétées : le retour en file n\'est plus possible. Annulez ce ticket pour en prendre un nouveau.';

  @override
  String get forgotPasswordLink => 'Mot de passe oublié ?';

  @override
  String get forgotPasswordTitle => 'Mot de passe oublié';

  @override
  String get forgotPasswordIntro =>
      'Indiquez l\'adresse e-mail de votre compte. Nous vous enverrons un lien pour choisir un nouveau mot de passe.';

  @override
  String get forgotPasswordSend => 'Envoyer le lien';

  @override
  String get forgotPasswordHaveLink => 'J\'ai reçu le lien';

  @override
  String get forgotPasswordSentTitle => 'Vérifiez vos e-mails';

  @override
  String forgotPasswordSentBody(String email) {
    return 'Si un compte existe pour $email, un lien vient d\'y être envoyé. Il est valable 30 minutes. Pensez à vérifier vos indésirables, puis copiez le lien et collez-le ici.';
  }

  @override
  String get forgotPasswordResend => 'Renvoyer ou changer d\'adresse';

  @override
  String get backToLogin => 'Retour à la connexion';

  @override
  String get resetPasswordTitle => 'Nouveau mot de passe';

  @override
  String get resetPasswordIntro =>
      'Collez le lien reçu par e-mail, puis choisissez votre nouveau mot de passe.';

  @override
  String get resetPasswordIntroFromLink =>
      'Choisissez votre nouveau mot de passe.';

  @override
  String get resetLinkDetected => 'Lien de réinitialisation reconnu';

  @override
  String get resetTokenLabel => 'Lien reçu par e-mail';

  @override
  String get resetPasteLink => 'Coller le lien';

  @override
  String get resetTokenInvalidFormat =>
      'Ce n\'est pas un lien de réinitialisation Tonde. Copiez le lien entier depuis l\'e-mail.';

  @override
  String get newPasswordLabel => 'Nouveau mot de passe';

  @override
  String get newPasswordHelper => '8 caractères au minimum.';

  @override
  String get confirmPasswordLabel => 'Confirmer le mot de passe';

  @override
  String get passwordsDoNotMatch =>
      'Les deux mots de passe ne correspondent pas.';

  @override
  String get passwordTooLong =>
      'Mot de passe trop long : 72 octets au maximum.';

  @override
  String get resetTokenExpired =>
      'Ce lien a expiré ou a déjà servi. Demandez-en un nouveau : il reste valable 30 minutes.';

  @override
  String get resetPasswordNotSet =>
      'Ce compte se connecte sans mot de passe (code reçu par SMS). Utilisez votre numéro de téléphone pour vous connecter.';

  @override
  String get resetRequestNewLink => 'Demander un nouveau lien';

  @override
  String get resetPasswordSubmit => 'Enregistrer le mot de passe';

  @override
  String get passwordResetDone =>
      'Mot de passe modifié. Connectez-vous avec le nouveau ; vos autres appareils ont été déconnectés.';

  @override
  String get agencyMessageTitle => 'Message de l\'agence';

  @override
  String agencyMessageFrom(String agency) {
    return 'Message · $agency';
  }

  @override
  String get paperTicketNote =>
      'Ticket papier ajouté à votre compte. Gardez le papier : le guichet peut vous le demander.';

  @override
  String get scannedPaperNotClaimable =>
      'Ticket papier déjà lié à un compte, ou clos. Lecture seule : vous ne recevrez pas d\'alerte pour ce ticket.';

  @override
  String scannedIsYours(String number) {
    return 'C\'est votre ticket $number : il est déjà suivi dans l\'application.';
  }

  @override
  String get claimOpenMyTicket => 'Ouvrir mon ticket';

  @override
  String get claimDone => 'Ticket ajouté : vous serez alerté à l\'appel.';

  @override
  String get claimBody =>
      'Ce ticket papier n\'est lié à aucun compte. Ajoutez-le pour suivre votre place et être alerté à l\'appel, même loin du guichet.';

  @override
  String get claimButton => 'Ajouter à mon compte';

  @override
  String claimAlreadyActive(String number) {
    return 'Vous suivez déjà le ticket $number. Annulez-le d\'abord pour ajouter celui-ci.';
  }

  @override
  String get claimNotClaimable =>
      'Ce ticket ne peut plus être ajouté : il est déjà lié à un compte ou n\'est plus actif.';

  @override
  String get claimOffline =>
      'Pas de connexion. L\'ajout au compte demande Internet ; réessayez une fois connecté.';

  @override
  String get claimFailed => 'L\'ajout a échoué. Réessayez dans un instant.';

  @override
  String homeGreeting(String name) {
    return 'Bonjour, $name';
  }

  @override
  String get moreAccountSubtitle => 'Photo, nom et coordonnées';

  @override
  String get organizationsTitle => 'Organisations';

  @override
  String get stateLabel => 'État';

  @override
  String get stateNext => 'Vous êtes le prochain';

  @override
  String get stateCalledValue => 'Appelé maintenant';

  @override
  String stateCalledBody(String counter) {
    return 'Présentez-vous au $counter avec votre ticket.';
  }

  @override
  String get stateCounterOnScreen => 'Voir l\'écran d\'appel';

  @override
  String get stateAtCounterTitle => 'Vous êtes au guichet';

  @override
  String get stateAtCounterValue => 'Au guichet';

  @override
  String stateAtCounterBody(String counter) {
    return 'Prise en charge en cours au $counter.';
  }

  @override
  String get stateAtCounterBodyNoCounter => 'Prise en charge en cours.';

  @override
  String get stateAbsentBody => 'Votre numéro a été appelé en votre absence.';

  @override
  String get stateDoneBody =>
      'Merci de votre visite. Vous pouvez reprendre un ticket à tout moment.';

  @override
  String get stateCancelledBody => 'Ce ticket n\'est plus dans la file.';

  @override
  String get showMyTicket => 'Afficher mon ticket';

  @override
  String get notifNextTitle => 'Vous êtes le prochain !';

  @override
  String notifNextBody(String number) {
    return 'Le ticket $number sera appelé au prochain tour. Restez près des guichets.';
  }

  @override
  String get notifCounterChangedTitle => 'Changement de guichet';

  @override
  String notifCounterChangedBody(String number, String counter) {
    return 'Le ticket $number est désormais attendu au $counter.';
  }

  @override
  String get notifCancelledTitle => 'Votre ticket a été annulé';

  @override
  String notifCancelledBody(String number) {
    return 'Le ticket $number n\'est plus dans la file. Reprenez un ticket si besoin.';
  }

  @override
  String liveAheadTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes devant vous',
      one: '1 personne devant vous',
    );
    return '$_temp0';
  }

  @override
  String liveTicketLine(String number, String detail) {
    return 'Ticket $number · $detail';
  }

  @override
  String liveEta(int minutes) {
    return 'environ $minutes min d\'attente';
  }

  @override
  String get legalSection => 'Informations légales';

  @override
  String get legalPrivacy => 'Politique de confidentialité';

  @override
  String get legalTerms => 'Conditions d\'utilisation';

  @override
  String get legalNotice => 'Mentions légales';

  @override
  String get legalLicenses => 'Licences';

  @override
  String get legalOpenError => 'Impossible d\'ouvrir cette page.';

  @override
  String get deleteAccount => 'Supprimer mon compte';

  @override
  String get deleteAccountConfirmTitle =>
      'Supprimer définitivement mon compte ?';

  @override
  String get deleteAccountConfirmBody =>
      'Vos données personnelles seront anonymisées, votre ticket en cours annulé et votre session fermée. Saisissez votre mot de passe pour confirmer.';

  @override
  String get deleteAccountSecret => 'Mot de passe';

  @override
  String get deleteAccountConfirm => 'Supprimer définitivement';

  @override
  String get deleteAccountSuccess => 'Compte supprimé.';

  @override
  String deleteAccountError(String reason) {
    return 'Suppression impossible : $reason';
  }

  @override
  String get deleteAccountBadPassword => 'Mot de passe incorrect ou manquant.';

  @override
  String get deleteAccountNeedsSupport =>
      'Ce compte n\'a pas de mot de passe. Contactez l\'assistance TONDE pour le supprimer.';

  @override
  String get featureComingSoon => 'Bientôt disponible';

  @override
  String get comingSoonPasswordReset =>
      'Le mot de passe oublié sera disponible dans une prochaine version.';

  @override
  String get comingSoonEmailVerification =>
      'La vérification de l\'adresse e-mail sera disponible dans une prochaine version.';

  @override
  String get comingSoonPhoneOtp =>
      'La connexion par code SMS sera disponible dans une prochaine version.';

  @override
  String get phoneSignInTitle => 'Se connecter par SMS';

  @override
  String get phoneSignInSubtitle =>
      'Indiquez votre numéro de téléphone : nous vous enverrons un code de 6 chiffres.';

  @override
  String get phoneLabel => 'Numéro de téléphone';

  @override
  String get otpLabel => 'Code de vérification';

  @override
  String get sendOtpButton => 'Envoyer le code';

  @override
  String get otpRequestedTitle => 'Code envoyé';

  @override
  String otpRequestedBody(String phone) {
    return 'Un code de 6 chiffres vient d\'être envoyé à $phone. Saisissez-le pour vous connecter.';
  }

  @override
  String get otpVerifyButton => 'Se connecter';

  @override
  String get otpResend => 'Renvoyer le code';

  @override
  String otpResendIn(String seconds) {
    return 'Renvoyer dans $seconds s';
  }

  @override
  String get otpInvalid => 'Le code est incorrect ou a expiré.';

  @override
  String otpRateLimited(String seconds) {
    return 'Trop de tentatives. Réessayez dans $seconds s.';
  }

  @override
  String get emailVerificationTitle => 'Vérifiez votre e-mail';

  @override
  String emailVerificationBody(String email) {
    return 'Nous avons envoyé un message à $email. Confirmez votre adresse pour activer votre compte.';
  }

  @override
  String get emailVerificationResend => 'Renvoyer l\'e-mail';

  @override
  String get emailVerificationCheck => 'J\'ai vérifié mon adresse';

  @override
  String get registerVerificationNote =>
      'Aucune vérification d\'e-mail pour le moment : votre compte est créé immédiatement.';

  @override
  String get notifMarkAllRead => 'Tout marquer comme lu';

  @override
  String get notifClearAll => 'Tout effacer';

  @override
  String get notifSectionToday => 'Aujourd\'hui';

  @override
  String get notifSectionYesterday => 'Hier';

  @override
  String get notifSectionEarlier => 'Plus tôt';

  @override
  String get notifAllRead => 'Tout est lu';

  @override
  String get onboardingTitleCall => 'On vous appelle au guichet.';

  @override
  String get onboardingBodyCall =>
      'Votre téléphone sonne en plein écran dès qu\'on appelle votre numéro, même si vous êtes dans une autre application.';

  @override
  String get phoneInvalid => 'Numéro de téléphone invalide.';

  @override
  String get otpLengthInvalid => 'Le code doit comporter 6 chiffres.';

  @override
  String get rdvNewBooking => 'Nouvelle réservation';

  @override
  String get rdvNewBookingTitle => 'Nouvelle réservation';

  @override
  String get rdvStepAgency => 'Agence';

  @override
  String get rdvStepService => 'Service';

  @override
  String get rdvStepSlot => 'Créneau';

  @override
  String get rdvPickDate => 'Choisir une date';

  @override
  String get rdvNoAgency => 'Aucune agence disponible.';

  @override
  String get rdvNoService => 'Aucun service pour cette agence.';

  @override
  String get rdvNoSlots => 'Aucun créneau ce jour. Essayez une autre date.';

  @override
  String get rdvSlotFull => 'Complet';

  @override
  String get rdvSlotRemaining => 'Places restantes';

  @override
  String get rdvBookingConfirmed => 'Réservation confirmée';

  @override
  String get rdvBookingConfirmedBody =>
      'Votre rendez-vous est réservé. Vous le retrouverez dans l\'onglet Rendez-vous.';

  @override
  String get rdvBookingFailed => 'Échec de la réservation';

  @override
  String get rdvDetailTitle => 'Détails du rendez-vous';

  @override
  String get rdvViewDetail => 'Voir les détails';

  @override
  String get rdvDuration => 'Durée';

  @override
  String get rdvMinutesUnit => 'min';

  @override
  String get rdvCreatedOn => 'Créé le';

  @override
  String get rdvReminderSent => 'Rappel envoyé';

  @override
  String get rdvCancelledOn => 'Annulé le';

  @override
  String get rdvSlotClosed => 'Fermé';

  @override
  String get rdvVisitor => 'Visiteur';

  @override
  String get rdvSectionWhen => 'Quand';

  @override
  String get rdvToday => 'Aujourd\'hui';

  @override
  String get rdvTomorrow => 'Demain';

  @override
  String get rdvNoSlotsHint => 'Essayez un autre jour ou une autre agence.';

  @override
  String get rdvCancelConfirmBody =>
      'Voulez-vous vraiment annuler ce rendez-vous ? La place sera immédiatement libérée.';

  @override
  String get rdvCancelConfirmYes => 'Annuler';

  @override
  String get rdvCancelConfirmNo => 'Conserver';

  @override
  String get rdvCancelled => 'Rendez-vous annulé';

  @override
  String get rdvCancelFailed => 'Échec de l\'annulation';

  @override
  String get rdvClosedNotice =>
      'Ce rendez-vous est clos. Vous ne pouvez plus l\'annuler.';

  @override
  String get rdvUpcomingNotice =>
      'Votre rendez-vous est confirmé. Présentez-vous à l\'agence à l\'heure du créneau.';

  @override
  String get rdvStepDate => 'Date';

  @override
  String get rdvChooseDateHint =>
      'Choisissez d’abord une date pour voir les créneaux.';

  @override
  String get rdvContinue => 'Continuer';

  @override
  String get rdvChooseSlotHint => 'Choisissez un créneau pour continuer.';

  @override
  String get rdvSummaryDate => 'Date';

  @override
  String get rdvBack => 'Retour';

  @override
  String get rdvConfirmTitle => 'Récapitulatif';

  @override
  String get rdvConfirmSummary => 'Vérifiez les détails avant de confirmer.';

  @override
  String get rdvConfirmBook => 'Confirmer le rendez-vous';

  @override
  String get rdvHistoryTab => 'Historique';

  @override
  String get rdvUpcomingTab => 'À venir';

  @override
  String get rdvEmptyHistoryTitle => 'Aucun rendez-vous passé';

  @override
  String get rdvEmptyHistoryMessage =>
      'Vos rendez-vous terminés ou annulés apparaîtront ici.';

  @override
  String get rdvErrorTitle => 'Impossible de charger';

  @override
  String get rdvSlotDuration => 'Durée';

  @override
  String get rdvSummaryAgency => 'Agence';

  @override
  String get rdvSummaryService => 'Service';

  @override
  String get rdvSummarySlot => 'Créneau';

  @override
  String get rdvErrorHint => 'Vérifiez votre connexion puis réessayez.';

  @override
  String get rdvEmptyHistoryAction => 'Nouvelle réservation';

  @override
  String get rdvBookingPendingTitle => 'Demande envoyée';

  @override
  String get rdvBookingPendingBody =>
      'Votre demande est en attente de confirmation par l\'agence. Vous la retrouverez dans l\'onglet Rendez-vous.';

  @override
  String get rdvSummaryAddress => 'Adresse';

  @override
  String get rdvCalendarSelectedLabel => 'Date choisie';

  @override
  String get rdvCalendarLegendAvailable => 'Disponible';

  @override
  String get rdvCalendarLegendClosed => 'Fermé';

  @override
  String get rdvCalendarLegendUnknown => 'Disponibilité non communiquée';

  @override
  String get rdvCalendarEmptyMonth => 'Aucune date disponible ce mois-ci.';

  @override
  String get rdvModeMine => 'Mes RDV';

  @override
  String get rdvModeSlots => 'Créneaux';

  @override
  String get rdvReferenceCode => 'Code RDV';

  @override
  String get rdvArrivalNotice =>
      'Présentez-vous 10 min avant à l\'accueil ou scannez votre code RDV';

  @override
  String get rdvDirections => 'Itinéraire';

  @override
  String get rdvReschedule => 'Reprogrammer';

  @override
  String get rdvRescheduleTitle => 'Reprogrammer le rendez-vous';

  @override
  String get rdvRescheduleSuccess => 'Rendez-vous reprogrammé';

  @override
  String get rdvRescheduleFailed => 'Échec de la reprogrammation';

  @override
  String get rdvConvertToTicket => 'Transformer en ticket à l\'arrivée';

  @override
  String get rdvConvertSuccess => 'Ticket créé dans la file d\'attente';

  @override
  String get rdvConvertTicketNumber => 'Votre numéro de ticket';

  @override
  String get rdvViewMyTicket => 'Voir mon ticket';

  @override
  String get rdvConvertFailed => 'Impossible de convertir ce rendez-vous';

  @override
  String get rdvCancelShort => 'Annuler';

  @override
  String get rdvFlowTitle => 'Prendre un RDV';

  @override
  String get rdvStep1Title => 'Institution, agence et service';

  @override
  String get rdvStep2Title => 'Date et heure';

  @override
  String get rdvStep3Title => 'Vos informations';

  @override
  String get rdvStep4Title => 'RDV confirmé';

  @override
  String get rdvStepShort1 => 'Service';

  @override
  String get rdvStepShort2 => 'Créneau';

  @override
  String get rdvStepShort3 => 'Infos';

  @override
  String get rdvStepShort4 => 'Confirmé';

  @override
  String get rdvInstitutionLabel => 'Institution';

  @override
  String get rdvChooseInstitutionHint =>
      'Sélectionnez une institution pour commencer';

  @override
  String get rdvAvgDurationLabel => 'Durée moyenne';

  @override
  String get rdvDocumentsHint =>
      'Pièce d\'identité et référence de dossier si demandés.';

  @override
  String get rdvMorning => 'Matin';

  @override
  String get rdvAfternoon => 'Après-midi';

  @override
  String get rdvSlotAvailable => 'Disponible';

  @override
  String get rdvUpdatedJustNow => 'Créneaux mis à jour à l\'instant';

  @override
  String get rdvSlotsFromCache =>
      'Hors ligne — affichage des derniers créneaux connus';

  @override
  String get rdvNoSlotsThisWeek => 'Aucun créneau disponible cette semaine';

  @override
  String get rdvTakeOnSiteTicket => 'Prendre un ticket sur place';

  @override
  String get rdvNotifyIfSlotOpens => 'Me prévenir si un créneau se libère';

  @override
  String get rdvAlertSubscribed =>
      'Vous serez prévenu via la cloche de notifications si un créneau se libère.';

  @override
  String get rdvAlertAlreadyOpenNow =>
      'Des créneaux sont déjà disponibles — choisissez directement une date.';

  @override
  String get rdvAlertFailed =>
      'Impossible d\'enregistrer l\'alerte pour le moment';

  @override
  String get rdvFullNameLabel => 'Nom complet';

  @override
  String get rdvPhoneLabel => 'Téléphone';

  @override
  String get rdvNotesLabel => 'Motif ou notes (optionnel)';

  @override
  String get rdvAddToCalendar => 'Ajouter au calendrier du téléphone';

  @override
  String get rdvAddedToCalendar => 'Événement ajouté au calendrier';

  @override
  String get rdvCalendarAddFailed =>
      'Impossible d\'ouvrir le calendrier du téléphone';

  @override
  String get rdvViewMyRdv => 'Voir mes RDV';

  @override
  String get rdvShareReceipt => 'Partager / Exporter le reçu';

  @override
  String get rdvReceiptTitle => 'Reçu de rendez-vous';

  @override
  String get rdvErrSlotFull =>
      'Ce créneau vient d\'être pris. Choisissez-en un autre.';

  @override
  String get rdvErrAlreadyActive =>
      'Vous avez déjà un RDV actif pour ce service.';

  @override
  String get rdvErrNotCancellable => 'Ce rendez-vous ne peut plus être annulé.';

  @override
  String get rdvErrNotToday =>
      'La conversion en ticket est possible uniquement le jour du rendez-vous.';

  @override
  String get rdvErrNotConfirmed =>
      'Seul un rendez-vous confirmé peut être transformé en ticket.';

  @override
  String get rdvErrOfflineRetry =>
      'Pas de connexion. Vérifiez votre réseau puis réessayez.';

  @override
  String get rdvErrForbidden => 'Action non autorisée pour ce compte.';

  @override
  String get rdvSearchSlotsHint => 'Rechercher une institution ou un service';

  @override
  String get rdvChipThisWeek => 'Cette semaine';

  @override
  String get rdvChipSectorUniversity => 'Université';

  @override
  String get rdvProximityChip => 'À proximité';

  @override
  String get rdvProximityUnavailable =>
      'Position indisponible — affichage sans distance';

  @override
  String get rdvBadgeOpen => 'Créneaux ouverts';

  @override
  String get rdvBadgeFullWeek => 'Complet cette semaine';

  @override
  String get rdvExplorerEmpty =>
      'Aucun service ne correspond à votre recherche';

  @override
  String get rdvSeeSlotsCta => 'Voir les créneaux / Prendre RDV';

  @override
  String get rdvTakeTicketCta => 'Prendre un ticket';

  @override
  String get rdvSlotSelectorTitle => 'Choisir un créneau';

  @override
  String get rdvMyOrgsFilterAll => 'Toutes';

  @override
  String get rdvAgencyLabel => 'Agence';

  @override
  String get rdvPendingInfoShort =>
      'Confirmé sous 15 min maximum par l\'agence';

  @override
  String get rdvSlotGridEmptyDay => 'Aucun créneau à cette date';

  @override
  String rdvUpdatedAgo(int minutes) {
    return 'Créneaux mis à jour il y a $minutes min';
  }

  @override
  String rdvFreeTomorrowAt(String time) {
    return 'Libre demain à $time';
  }

  @override
  String rdvFreeTodayAt(String time) {
    return 'Libre aujourd\'hui à $time';
  }

  @override
  String rdvFreeOnDateAt(String date, String time) {
    return 'Libre le $date à $time';
  }

  @override
  String rdvSlotsTodayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count créneaux aujourd\'hui',
      one: '1 créneau aujourd\'hui',
    );
    return '$_temp0';
  }

  @override
  String get rdvRequirementsLabel => 'Prérequis';

  @override
  String get rdvReminderScheduled =>
      'Rappel programmé 10 min avant le rendez-vous';

  @override
  String get rdvPreparingTicket => 'Création du ticket en cours…';

  @override
  String get rdvDirectionsUnavailable =>
      'Itinéraire indisponible pour cette agence';

  @override
  String get explorerByInstitution => 'Par institution';

  @override
  String get explorerByService => 'Par service';

  @override
  String get explorerOpenNow => 'Ouvert maintenant';

  @override
  String get institutionViewCta => 'Voir l\'entreprise';

  @override
  String get orgHoursTab => 'Horaires';

  @override
  String get orgInfoTab => 'Infos';

  @override
  String get orgClosedDay => 'Fermé';

  @override
  String get orgTodaySuffix => '(aujourd\'hui)';

  @override
  String get nextSlotShortLabel => 'Prochain créneau';

  @override
  String serviceDocsCount(int count) {
    return '$count pièces';
  }

  @override
  String moreServicesCount(int count) {
    return '+$count autres';
  }

  @override
  String get servicePrepareTitle => 'Pièces à apporter';

  @override
  String serviceDocsReady(int done, int total) {
    return '$done/$total prêtes';
  }

  @override
  String get serviceDocsEmptyHint =>
      'Aucune pièce particulière renseignée. Munissez-vous d\'une pièce d\'identité par précaution.';

  @override
  String get serviceHowItWorksTitle => 'Comment ça se passe';

  @override
  String get serviceGeneralFlowNote =>
      'Présentez-vous avec votre ticket ou votre QR code à l\'accueil. L\'agent vérifie vos documents avant de vous servir.';

  @override
  String queueNowCount(int count) {
    return '$count en file actuellement';
  }

  @override
  String get noOpenInstitutionsNow => 'Aucune institution ouverte maintenant';

  @override
  String get serviceChooseSlotCta => 'Créneaux & RDV';

  @override
  String get rdvCarouselHint => 'Faites glisser ou sélectionnez un jour';

  @override
  String get rdvSeeCalendar => 'Voir le calendrier';

  @override
  String get explorerFiltersTitle => 'Filtres et affichage';

  @override
  String get explorerResetFilters => 'Réinitialiser';

  @override
  String get rdvSelectSlotTitle => 'Sélectionnez un créneau';

  @override
  String rdvSlotPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '1 place',
    );
    return '$_temp0';
  }
}
