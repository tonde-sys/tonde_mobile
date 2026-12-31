import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_rn.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
    Locale('rn'),
  ];

  /// Nom commercial de l'application.
  ///
  /// In fr, this message translates to:
  /// **'TONDE'**
  String get appTitle;

  /// Titre de la page de fondation affichée tant que l'application n'est pas connectée au backend.
  ///
  /// In fr, this message translates to:
  /// **'Socle technique'**
  String get foundationTitle;

  /// Statut indiquant que seule la fondation technique est en place.
  ///
  /// In fr, this message translates to:
  /// **'Phase 1 — Fondation'**
  String get foundationStatus;

  /// Explication affichée sur la page de fondation pour éviter toute ambiguïté sur l'état du produit.
  ///
  /// In fr, this message translates to:
  /// **'Cette application est en cours de construction. Aucune donnée bancaire ou de santé n\'est encore connectée.'**
  String get foundationDescription;

  /// Titre affiché lorsqu'une route inconnue est demandée.
  ///
  /// In fr, this message translates to:
  /// **'Page introuvable'**
  String get notFoundTitle;

  /// Explication affichée lorsqu'une route inconnue est demandée.
  ///
  /// In fr, this message translates to:
  /// **'La page demandée n\'existe pas.'**
  String get notFoundDescription;

  /// Libellé du bouton qui ramène l'utilisateur à la page d'accueil.
  ///
  /// In fr, this message translates to:
  /// **'Retour à l\'accueil'**
  String get backToHome;

  /// Texte indicatif du champ de recherche des organisations.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une organisation'**
  String get organizationsSearchHint;

  /// Message affiché quand l'utilisateur n'a aucune organisation.
  ///
  /// In fr, this message translates to:
  /// **'Aucune organisation disponible.'**
  String get organizationsEmpty;

  /// Message affiché quand la recherche ne retourne aucun résultat.
  ///
  /// In fr, this message translates to:
  /// **'Aucune organisation ne correspond à votre recherche.'**
  String get organizationsNoResults;

  /// Message générique d'échec de chargement.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les données. Vérifiez votre connexion et réessayez.'**
  String get loadError;

  /// Libellé du bouton de nouvelle tentative.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get retry;

  /// Libellé de la catégorie banque.
  ///
  /// In fr, this message translates to:
  /// **'Banque'**
  String get organizationTypeBank;

  /// Libellé de la catégorie santé.
  ///
  /// In fr, this message translates to:
  /// **'Santé'**
  String get organizationTypeHealth;

  /// Titre de la section listant les agences d'une organisation.
  ///
  /// In fr, this message translates to:
  /// **'Agences'**
  String get agenciesTitle;

  /// Message affiché quand une organisation n'a aucune agence.
  ///
  /// In fr, this message translates to:
  /// **'Aucune agence disponible pour le moment.'**
  String get agenciesEmpty;

  /// Pastille d'ouverture : l'agence accepte des tickets maintenant, heure de fermeture inconnue.
  ///
  /// In fr, this message translates to:
  /// **'Ouverte'**
  String get agencyOpen;

  /// Pastille d'ouverture : l'agence accepte des tickets jusqu'à l'heure indiquée.
  ///
  /// In fr, this message translates to:
  /// **'Ouverte · ferme à {time}'**
  String agencyOpenUntil(String time);

  /// Pastille d'ouverture : fermeture exceptionnelle, aucune heure de réouverture à annoncer.
  ///
  /// In fr, this message translates to:
  /// **'Fermée'**
  String get agencyClosed;

  /// Pastille d'ouverture : l'agence est fermée et rouvrira à l'heure indiquée.
  ///
  /// In fr, this message translates to:
  /// **'Fermée · ouvre à {time}'**
  String agencyClosedUntil(String time);

  /// Libellé d'accessibilité du compteur de personnes en attente d'une agence.
  ///
  /// In fr, this message translates to:
  /// **'{count} personnes dans la file'**
  String queueCountSemantics(Object count);

  /// Nombre de personnes déjà en file avant l'utilisateur.
  ///
  /// In fr, this message translates to:
  /// **'{count} personnes devant vous'**
  String queueAhead(Object count);

  /// Bouton principal de prise de ticket.
  ///
  /// In fr, this message translates to:
  /// **'Prendre un ticket'**
  String get takeTicket;

  /// Libellé au-dessus du numéro de ticket.
  ///
  /// In fr, this message translates to:
  /// **'Votre numéro de ticket'**
  String get ticketNumberLabel;

  /// Position de l'utilisateur dans la file d'attente.
  ///
  /// In fr, this message translates to:
  /// **'Position dans la file : {position}'**
  String ticketPositionLabel(Object position);

  /// Titre affiché quand le ticket est pris.
  ///
  /// In fr, this message translates to:
  /// **'Ticket actif'**
  String get ticketActiveTitle;

  /// Consigne affichée après la prise de ticket.
  ///
  /// In fr, this message translates to:
  /// **'Présentez-vous à {agency}.'**
  String ticketSuccessNote(Object agency);

  /// Titre du conflit quand un ticket est déjà actif.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez déjà un ticket actif'**
  String get ticketConflictTitle;

  /// Explication du conflit avec le ticket actif existant.
  ///
  /// In fr, this message translates to:
  /// **'Un seul ticket actif à la fois. Votre ticket : {number} — {agency}.'**
  String ticketConflictBody(Object agency, Object number);

  /// Bouton ouvrant le ticket actif depuis le conflit.
  ///
  /// In fr, this message translates to:
  /// **'Voir mon ticket'**
  String get viewMyTicket;

  /// Bouton retournant à la liste des agences.
  ///
  /// In fr, this message translates to:
  /// **'Retour aux agences'**
  String get backToAgencies;

  /// Titre de la page de connexion.
  ///
  /// In fr, this message translates to:
  /// **'Connexion'**
  String get loginTitle;

  /// Sous-titre de la page de connexion.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous pour gérer vos files d\'attente.'**
  String get loginSubtitle;

  /// Libellé du champ identifiant de connexion. Le backend n'a pas de nom d'utilisateur : le compte est identifié par l'e-mail.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail'**
  String get emailLabel;

  /// Libellé du champ mot de passe.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get passwordLabel;

  /// Bouton de soumission du formulaire de connexion.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get loginButton;

  /// Invitation à créer un compte.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de compte ?'**
  String get noAccount;

  /// Lien vers la page d'inscription.
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte'**
  String get registerLink;

  /// Titre de la page d'inscription.
  ///
  /// In fr, this message translates to:
  /// **'Inscription'**
  String get registerTitle;

  /// Sous-titre de la page d'inscription.
  ///
  /// In fr, this message translates to:
  /// **'Créez votre compte TONDE.'**
  String get registerSubtitle;

  /// Libellé du champ nom complet.
  ///
  /// In fr, this message translates to:
  /// **'Nom complet'**
  String get nameLabel;

  /// Bouton de soumission du formulaire d'inscription.
  ///
  /// In fr, this message translates to:
  /// **'S\'inscrire'**
  String get registerButton;

  /// Invitation à se connecter.
  ///
  /// In fr, this message translates to:
  /// **'Déjà un compte ?'**
  String get haveAccount;

  /// Lien vers la page de connexion.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get loginLink;

  /// Erreur affichée quand les identifiants sont refusés.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail ou mot de passe incorrect.'**
  String get invalidCredentials;

  /// Réponse du serveur (EMAIL_EXISTS) à l'inscription.
  ///
  /// In fr, this message translates to:
  /// **'Cette adresse e-mail est déjà utilisée.'**
  String get emailTaken;

  /// Erreur de validation d'un champ requis.
  ///
  /// In fr, this message translates to:
  /// **'Ce champ est obligatoire.'**
  String get fieldRequired;

  /// Slogan affiché sous le nom de l'application.
  ///
  /// In fr, this message translates to:
  /// **'Votre temps a de la valeur'**
  String get tagline;

  /// Titre de la bannière d'accueil.
  ///
  /// In fr, this message translates to:
  /// **'Prenez votre ticket, suivez votre tour'**
  String get heroTitle;

  /// Texte de la bannière d'accueil.
  ///
  /// In fr, this message translates to:
  /// **'Plus besoin d\'attendre debout : votre téléphone vous prévient quand votre tour approche.'**
  String get heroBody;

  /// Bouton principal de la bannière d'accueil.
  ///
  /// In fr, this message translates to:
  /// **'Prendre un ticket'**
  String get heroCta;

  /// Titre du raccourci d'accueil qui reprend un ticket dans la dernière agence et le dernier service utilisés.
  ///
  /// In fr, this message translates to:
  /// **'Comme la dernière fois'**
  String get homeQuickReturnTitle;

  /// Légende sous l'indicateur de position.
  ///
  /// In fr, this message translates to:
  /// **'personnes avant vous'**
  String get peopleAhead;

  /// Temps d'attente estimé, {minutes} est un nombre de minutes.
  ///
  /// In fr, this message translates to:
  /// **'Temps estimé : {minutes} min'**
  String estimatedTime(int minutes);

  /// Bouton qui mène à la position dans la file.
  ///
  /// In fr, this message translates to:
  /// **'Voir ma position'**
  String get seePosition;

  /// Titre de la bannière d'accueil quand un ticket est actif.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes dans la file'**
  String get heroTitleActive;

  /// Texte de la bannière d'accueil quand un ticket est actif.
  ///
  /// In fr, this message translates to:
  /// **'Votre position se met à jour en temps réel. Restez à portée de voix du guichet.'**
  String get heroBodyActive;

  /// Bouton de reprise après une absence au guichet.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre mon ticket'**
  String get resumeTicket;

  /// Confirmation après une reprise de ticket réussie.
  ///
  /// In fr, this message translates to:
  /// **'Votre ticket est de retour dans la file.'**
  String get resumeSuccess;

  /// Refus serveur RECOVERY_WINDOW_EXPIRED.
  ///
  /// In fr, this message translates to:
  /// **'Le délai de reprise est écoulé. Prenez un nouveau ticket.'**
  String get resumeWindowExpired;

  /// Refus serveur MAX_MISSED_COUNT_REACHED.
  ///
  /// In fr, this message translates to:
  /// **'Trop d\'absences : la reprise n\'est plus possible. Prenez un nouveau ticket.'**
  String get resumeMaxMissed;

  /// Échec générique d'une reprise de ticket.
  ///
  /// In fr, this message translates to:
  /// **'La reprise n\'a pas abouti. Réessayez dans un instant.'**
  String get resumeFailed;

  /// Rappel affiché sous un ticket absent, avec l'heure limite de reprise.
  ///
  /// In fr, this message translates to:
  /// **'Vous ne vous êtes pas présenté. Reprenez votre ticket avant {time}.'**
  String ticketAbsentNote(String time);

  /// Titre affiché quand le ticket a été appelé puis clôturé au guichet.
  ///
  /// In fr, this message translates to:
  /// **'Votre passage est terminé'**
  String get ticketClosedServedTitle;

  /// Explication affichée sous le titre, pour un ticket servi.
  ///
  /// In fr, this message translates to:
  /// **'Le guichet a clôturé le ticket {number}. Vous pouvez en reprendre un quand vous voulez.'**
  String ticketClosedServedBody(String number);

  /// Titre affiché quand le ticket a quitté la file sans avoir été appelé.
  ///
  /// In fr, this message translates to:
  /// **'Votre ticket a expiré'**
  String get ticketClosedExpiredTitle;

  /// Explication affichée sous le titre, pour un ticket expiré ou retiré de la file.
  ///
  /// In fr, this message translates to:
  /// **'Le ticket {number} n\'est plus dans la file. Reprenez un ticket pour être rappelé.'**
  String ticketClosedExpiredBody(String number);

  /// Titre de la section organisations de l'accueil.
  ///
  /// In fr, this message translates to:
  /// **'Mes organisations'**
  String get myOrganizations;

  /// Lien vers la liste complète des organisations.
  ///
  /// In fr, this message translates to:
  /// **'Voir tout'**
  String get viewAll;

  /// Titre de la bannière d'aide.
  ///
  /// In fr, this message translates to:
  /// **'Besoin d\'aide ?'**
  String get needHelp;

  /// Texte de la bannière d'aide.
  ///
  /// In fr, this message translates to:
  /// **'Notre équipe est là pour vous assister.'**
  String get helpBody;

  /// Bouton de contact de la bannière d'aide.
  ///
  /// In fr, this message translates to:
  /// **'Contacter'**
  String get contact;

  /// État vide quand aucun ticket n'est actif.
  ///
  /// In fr, this message translates to:
  /// **'Aucun ticket actif'**
  String get noActiveTicket;

  /// Explication de l'état sans ticket actif.
  ///
  /// In fr, this message translates to:
  /// **'Prenez un ticket dans une agence pour suivre votre position en temps réel.'**
  String get noActiveTicketBody;

  /// Message pour les fonctionnalités à venir.
  ///
  /// In fr, this message translates to:
  /// **'Bientôt disponible'**
  String get comingSoon;

  /// Action de déconnexion.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter'**
  String get logout;

  /// Entrée de menu du profil.
  ///
  /// In fr, this message translates to:
  /// **'Mon profil'**
  String get profileTitle;

  /// Entrée de menu à propos de l'application.
  ///
  /// In fr, this message translates to:
  /// **'À propos'**
  String get aboutTitle;

  /// Onglet accueil de la navigation basse.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get tabHome;

  /// Onglet tickets de la navigation basse.
  ///
  /// In fr, this message translates to:
  /// **'Tickets'**
  String get tabTickets;

  /// Onglet notifications de la navigation basse.
  ///
  /// In fr, this message translates to:
  /// **'Notifications'**
  String get tabNotifications;

  /// Onglet assistance de la navigation basse.
  ///
  /// In fr, this message translates to:
  /// **'Assistance'**
  String get tabAssistance;

  /// Onglet plus de la navigation basse.
  ///
  /// In fr, this message translates to:
  /// **'Plus'**
  String get tabMore;

  /// Onglet rendez-vous de la navigation basse (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Rendez-vous'**
  String get tabRendezvous;

  /// Action de rafraîchissement de la liste des rendez-vous.
  ///
  /// In fr, this message translates to:
  /// **'Actualiser'**
  String get rdvRefresh;

  /// Action de nouvelle tentative après un échec de chargement.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get rdvRetry;

  /// Action d'annulation d'un rendez-vous réservé.
  ///
  /// In fr, this message translates to:
  /// **'Annuler le rendez-vous'**
  String get rdvCancel;

  /// Étiquette indiquant l'horaire d'un créneau de rendez-vous.
  ///
  /// In fr, this message translates to:
  /// **'Créneau'**
  String get rdvSlotLabel;

  /// Titre de l'état vide de l'onglet Rendez-vous.
  ///
  /// In fr, this message translates to:
  /// **'Aucun rendez-vous'**
  String get rdvEmptyTitle;

  /// Conseil de l'état vide de l'onglet Rendez-vous.
  ///
  /// In fr, this message translates to:
  /// **'Vos rendez-vous apparaîtront ici.'**
  String get rdvEmptyBody;

  /// Statut d'une réservation en attente de confirmation.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get rdvStatusPending;

  /// Statut d'une réservation confirmée.
  ///
  /// In fr, this message translates to:
  /// **'Confirmé'**
  String get rdvStatusConfirmed;

  /// Statut d'un rendez-vous qui a eu lieu.
  ///
  /// In fr, this message translates to:
  /// **'Terminé'**
  String get rdvStatusCompleted;

  /// Statut d'un rendez-vous annulé par le visiteur.
  ///
  /// In fr, this message translates to:
  /// **'Annulé'**
  String get rdvStatusCancelled;

  /// Statut d'un rendez-vous où le visiteur n'est pas venu.
  ///
  /// In fr, this message translates to:
  /// **'Absent'**
  String get rdvStatusAbsent;

  /// Première notification fictive de la démo.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue sur TONDE'**
  String get notifWelcome;

  /// Détail de la notification de bienvenue.
  ///
  /// In fr, this message translates to:
  /// **'Votre compte de démonstration est prêt.'**
  String get notifWelcomeBody;

  /// Deuxième notification fictive de la démo.
  ///
  /// In fr, this message translates to:
  /// **'Votre file avance'**
  String get notifQueue;

  /// Détail de la notification de file.
  ///
  /// In fr, this message translates to:
  /// **'Vous gagnez des places dans la file d\'attente.'**
  String get notifQueueBody;

  /// Troisième notification fictive de la démo.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle agence disponible'**
  String get notifAgency;

  /// Détail de la notification d'agence.
  ///
  /// In fr, this message translates to:
  /// **'De nouvelles agences viennent d\'être ajoutées.'**
  String get notifAgencyBody;

  /// Libellé du champ e-mail sur la page profil.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail'**
  String get profileEmail;

  /// Libellé du champ téléphone sur la page profil.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get profilePhone;

  /// Libellé du champ rôle sur la page profil.
  ///
  /// In fr, this message translates to:
  /// **'Rôle'**
  String get profileRole;

  /// Libellé du champ organisation sur la page profil.
  ///
  /// In fr, this message translates to:
  /// **'Organisation'**
  String get profileOrganization;

  /// Libellé de la date d'inscription sur la page profil.
  ///
  /// In fr, this message translates to:
  /// **'Membre depuis'**
  String get profileMemberSince;

  /// Titre de la section informations du compte.
  ///
  /// In fr, this message translates to:
  /// **'Informations du compte'**
  String get profileAccountInfo;

  /// Valeur affichée quand une information est absente.
  ///
  /// In fr, this message translates to:
  /// **'Non renseigné'**
  String get profileNotAvailable;

  /// Bouton ouvrant l'édition du profil.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le profil'**
  String get editProfile;

  /// Titre de la page d'édition du profil.
  ///
  /// In fr, this message translates to:
  /// **'Modifier mes informations'**
  String get editProfileTitle;

  /// Bouton de sauvegarde du formulaire.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get save;

  /// Bouton d'annulation du formulaire.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancel;

  /// Confirmation affichée après la sauvegarde du profil.
  ///
  /// In fr, this message translates to:
  /// **'Profil mis à jour'**
  String get profileUpdated;

  /// Erreur affichée quand la sauvegarde du profil échoue.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de mettre à jour le profil.'**
  String get profileUpdateFailed;

  /// Erreur de validation du champ e-mail.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail invalide.'**
  String get invalidEmail;

  /// Erreur de validation du champ téléphone.
  ///
  /// In fr, this message translates to:
  /// **'Numéro de téléphone invalide.'**
  String get invalidPhone;

  /// Titre de l'écran de suivi temps réel de la file.
  ///
  /// In fr, this message translates to:
  /// **'Suivi en direct'**
  String get trackingTitle;

  /// Badge de statut : le ticket attend son tour.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get trackingStatusWaiting;

  /// Badge de statut : le numéro vient d'être appelé.
  ///
  /// In fr, this message translates to:
  /// **'Appelé'**
  String get trackingStatusCalled;

  /// Badge de statut : prise en charge en cours.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get trackingStatusInService;

  /// Badge de statut : le client ne s'est pas présenté.
  ///
  /// In fr, this message translates to:
  /// **'Absent'**
  String get trackingStatusAbsent;

  /// Libellé du numéro actuellement appelé au guichet.
  ///
  /// In fr, this message translates to:
  /// **'Au guichet maintenant'**
  String get trackingCalledNow;

  /// Libellé du bloc affichant le numéro de ticket.
  ///
  /// In fr, this message translates to:
  /// **'Votre ticket'**
  String get trackingYourTicket;

  /// Libellé du rang du client dans la file.
  ///
  /// In fr, this message translates to:
  /// **'Votre position'**
  String get trackingPosition;

  /// Phrase indiquant le rang du client dans la file.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes n°{position} dans la file'**
  String trackingYouAre(int position);

  /// Consigne d'usage du QR code du ticket.
  ///
  /// In fr, this message translates to:
  /// **'Présentez ce code au guichet'**
  String get trackingQrHint;

  /// Indique que les mises à jour arrivent par WebSocket.
  ///
  /// In fr, this message translates to:
  /// **'Direct'**
  String get trackingLive;

  /// Indique que les mises à jour arrivent par rafraîchissement périodique.
  ///
  /// In fr, this message translates to:
  /// **'Mode secours'**
  String get trackingPolling;

  /// Heure de la dernière mise à jour reçue.
  ///
  /// In fr, this message translates to:
  /// **'Mis à jour à {time}'**
  String trackingUpdatedAt(String time);

  /// Bandeau affiché quand le numéro du client est appelé.
  ///
  /// In fr, this message translates to:
  /// **'C\'est votre tour'**
  String get trackingCalledBanner;

  /// Consigne affichée avec le bandeau d'appel.
  ///
  /// In fr, this message translates to:
  /// **'Présentez votre QR code au guichet.'**
  String get trackingCalledBannerBody;

  /// Libellé du temps d'attente estimé.
  ///
  /// In fr, this message translates to:
  /// **'Attente estimée'**
  String get trackingWaitTime;

  /// Valeur du temps d'attente, en minutes.
  ///
  /// In fr, this message translates to:
  /// **'{minutes} min'**
  String trackingMinutesValue(int minutes);

  /// No description provided for @trackingEtaUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Estimation en cours'**
  String get trackingEtaUnavailable;

  /// No description provided for @trackingEtaSoon.
  ///
  /// In fr, this message translates to:
  /// **'Bientôt votre tour'**
  String get trackingEtaSoon;

  /// No description provided for @trackingCounterPaused.
  ///
  /// In fr, this message translates to:
  /// **'{counter} est en pause.'**
  String trackingCounterPaused(Object counter);

  /// No description provided for @trackingCounterPausedUntil.
  ///
  /// In fr, this message translates to:
  /// **'{counter} est en pause jusqu\'à {time}.'**
  String trackingCounterPausedUntil(Object counter, Object time);

  /// Suffixe de la carte de position : « 4 / dans la file ».
  ///
  /// In fr, this message translates to:
  /// **'dans la file'**
  String get trackingInQueue;

  /// Préfixe du bandeau affiché quand l'appareil n'a plus de réseau.
  ///
  /// In fr, this message translates to:
  /// **'Mode hors ligne'**
  String get offlineMode;

  /// Suffixe du bandeau hors ligne : les données affichées viennent du cache local.
  ///
  /// In fr, this message translates to:
  /// **'Affichage des données locales'**
  String get offlineLocalData;

  /// Libellé de l'attente de synchronisation.
  ///
  /// In fr, this message translates to:
  /// **'En attente de synchronisation'**
  String get offlinePendingSync;

  /// Nombre d'actions enregistrées localement et pas encore envoyées au serveur.
  ///
  /// In fr, this message translates to:
  /// **'{count} action(s) en attente'**
  String offlinePendingActions(int count);

  /// Pastille d'un ticket pris hors ligne, pas encore confirmé par le serveur.
  ///
  /// In fr, this message translates to:
  /// **'Non synchronisé'**
  String get ticketPendingSync;

  /// Titre affiché à la place du suivi quand le ticket attend sa synchronisation.
  ///
  /// In fr, this message translates to:
  /// **'Suivi en attente'**
  String get trackingPendingTitle;

  /// Explication du suivi différé d'un ticket pris hors ligne.
  ///
  /// In fr, this message translates to:
  /// **'Votre ticket est enregistré sur ce téléphone. Le suivi en direct démarrera dès le retour du réseau.'**
  String get trackingPendingBody;

  /// Titre de l'écran de succès quand le ticket a été pris hors ligne.
  ///
  /// In fr, this message translates to:
  /// **'Ticket enregistré hors ligne'**
  String get ticketPendingTitle;

  /// Explication de la confirmation différée du ticket.
  ///
  /// In fr, this message translates to:
  /// **'Il sera confirmé et synchronisé dès le retour du réseau.'**
  String get ticketPendingNote;

  /// Titre de la section de préférences de l'onglet Plus.
  ///
  /// In fr, this message translates to:
  /// **'Préférences'**
  String get moreSettings;

  /// Entrée de menu ouvrant le choix de la langue.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get moreLanguage;

  /// Entrée de menu ouvrant le choix du thème clair ou sombre.
  ///
  /// In fr, this message translates to:
  /// **'Apparence'**
  String get moreAppearance;

  /// Option de langue : suivre la langue du téléphone.
  ///
  /// In fr, this message translates to:
  /// **'Système'**
  String get languageSystem;

  /// Option de thème : suivre le réglage du téléphone.
  ///
  /// In fr, this message translates to:
  /// **'Système'**
  String get themeSystem;

  /// Option de thème : affichage clair.
  ///
  /// In fr, this message translates to:
  /// **'Clair'**
  String get themeLight;

  /// Option de thème : affichage sombre.
  ///
  /// In fr, this message translates to:
  /// **'Sombre'**
  String get themeDark;

  /// No description provided for @appVersion.
  ///
  /// In fr, this message translates to:
  /// **'Version {version}'**
  String appVersion(String version);

  /// Description de l'application dans la fenêtre À propos.
  ///
  /// In fr, this message translates to:
  /// **'Application citoyenne de gestion des files d\'attente pour les banques et les établissements de santé au Burundi.'**
  String get aboutBody;

  /// Titre de l'écran de détail du ticket.
  ///
  /// In fr, this message translates to:
  /// **'Détails du ticket'**
  String get ticketDetailsTitle;

  /// Libellé au-dessus du numéro sur la carte pass.
  ///
  /// In fr, this message translates to:
  /// **'Votre numéro de ticket'**
  String get passYourNumber;

  /// Libellé du guichet assigné sur la carte pass.
  ///
  /// In fr, this message translates to:
  /// **'Guichet'**
  String get passDesk;

  /// Guichet pas encore attribué.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get passDeskPending;

  /// Explication quand le ticket n'a pas encore de QR code.
  ///
  /// In fr, this message translates to:
  /// **'Le QR code apparaîtra dès la synchronisation du ticket.'**
  String get passPendingQr;

  /// Invitation à ouvrir l'écran de détail depuis la carte.
  ///
  /// In fr, this message translates to:
  /// **'Voir le détail du ticket'**
  String get passOpenDetails;

  /// Étiquette d'accessibilité de la carte ticket.
  ///
  /// In fr, this message translates to:
  /// **'Ticket {number}, position {position} dans la file'**
  String ticketSemantics(String number, int position);

  /// Titre de la section file d'attente.
  ///
  /// In fr, this message translates to:
  /// **'File d\'attente'**
  String get detailsQueue;

  /// Titre de la section institution.
  ///
  /// In fr, this message translates to:
  /// **'Institution'**
  String get detailsInstitution;

  /// No description provided for @detailsName.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get detailsName;

  /// Libellé de l'agence.
  ///
  /// In fr, this message translates to:
  /// **'Agence'**
  String get detailsAgency;

  /// Libellé de l'adresse de l'agence.
  ///
  /// In fr, this message translates to:
  /// **'Adresse'**
  String get detailsAddress;

  /// Titre de la section ticket.
  ///
  /// In fr, this message translates to:
  /// **'Ticket'**
  String get detailsTicket;

  /// Nombre de personnes devant le client.
  ///
  /// In fr, this message translates to:
  /// **'Personnes devant vous'**
  String get detailsPeopleAhead;

  /// Numéro actuellement appelé au guichet.
  ///
  /// In fr, this message translates to:
  /// **'Numéro appelé'**
  String get detailsCalledNumber;

  /// Guichet attribué au ticket.
  ///
  /// In fr, this message translates to:
  /// **'Guichet'**
  String get detailsCounter;

  /// Date et heure d'émission du ticket.
  ///
  /// In fr, this message translates to:
  /// **'Émis le'**
  String get detailsIssuedAt;

  /// Numéro du ticket.
  ///
  /// In fr, this message translates to:
  /// **'Numéro'**
  String get detailsNumber;

  /// Statut courant du ticket.
  ///
  /// In fr, this message translates to:
  /// **'Statut'**
  String get detailsStatus;

  /// Bouton de rafraîchissement manuel.
  ///
  /// In fr, this message translates to:
  /// **'Actualiser le suivi'**
  String get detailsRefresh;

  /// État du bouton pendant le rafraîchissement.
  ///
  /// In fr, this message translates to:
  /// **'Actualisation…'**
  String get detailsRefreshing;

  /// Bouton ouvrant les notifications du ticket.
  ///
  /// In fr, this message translates to:
  /// **'Notifications du ticket'**
  String get detailsNotifications;

  /// Liste vide de notifications.
  ///
  /// In fr, this message translates to:
  /// **'Aucune notification pour ce ticket.'**
  String get detailsNotificationsEmpty;

  /// Action d'annulation du ticket.
  ///
  /// In fr, this message translates to:
  /// **'Annuler le ticket'**
  String get detailsCancel;

  /// Confirmation d'annulation.
  ///
  /// In fr, this message translates to:
  /// **'Annuler le ticket {number} ?'**
  String detailsCancelTitle(String number);

  /// Conséquence de l'annulation.
  ///
  /// In fr, this message translates to:
  /// **'Votre place sera libérée immédiatement. Cette action est définitive : il faudra reprendre un ticket à l\'accueil.'**
  String get detailsCancelBody;

  /// Bouton d'abandon de l'annulation.
  ///
  /// In fr, this message translates to:
  /// **'Conserver mon ticket'**
  String get detailsCancelKeep;

  /// Confirmation définitive de l'annulation.
  ///
  /// In fr, this message translates to:
  /// **'Oui, annuler'**
  String get detailsCancelConfirm;

  /// Message affiché après annulation.
  ///
  /// In fr, this message translates to:
  /// **'Ticket annulé'**
  String get detailsCancelled;

  /// Titre du bloc QR code.
  ///
  /// In fr, this message translates to:
  /// **'Pass de validation'**
  String get detailsQrTitle;

  /// Titre de l'écran de choix du service.
  ///
  /// In fr, this message translates to:
  /// **'Services'**
  String get servicesTitle;

  /// Invitation à choisir un service.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez le service qui correspond à votre demande.'**
  String get servicesChooseHint;

  /// Liste de services vide.
  ///
  /// In fr, this message translates to:
  /// **'Aucun service disponible pour cette agence.'**
  String get servicesEmpty;

  /// Service introuvable (lien obsolète).
  ///
  /// In fr, this message translates to:
  /// **'Ce service n\'est plus proposé par cette agence. Choisissez-en un autre.'**
  String get serviceUnavailable;

  /// Retour au choix du service.
  ///
  /// In fr, this message translates to:
  /// **'Changer de service'**
  String get changeService;

  /// No description provided for @rdvChange.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get rdvChange;

  /// Service demandé, affiché sur la feuille du ticket.
  ///
  /// In fr, this message translates to:
  /// **'Service'**
  String get detailsService;

  /// Temps d'attente estimé pour ce service, en minutes.
  ///
  /// In fr, this message translates to:
  /// **'≈ {minutes} min'**
  String serviceEstimatedWait(int minutes);

  /// Libellé de l'attente estimée affichée avant la prise de ticket.
  ///
  /// In fr, this message translates to:
  /// **'Attente estimée'**
  String get serviceEstimatedWaitLabel;

  /// Affiché quand le temps d'attente estimé n'est pas connu.
  ///
  /// In fr, this message translates to:
  /// **'Estimation…'**
  String get serviceEstimatedWaitUnavailable;

  /// Confirmation d'annulation depuis l'accueil.
  ///
  /// In fr, this message translates to:
  /// **'Voulez-vous annuler le ticket ?'**
  String get ticketCancelQuestion;

  /// Conséquence de l'annulation depuis l'accueil.
  ///
  /// In fr, this message translates to:
  /// **'Le ticket {number} sera retiré de la file et votre place sera perdue.'**
  String ticketCancelBody(String number);

  /// Retour à l'accueil depuis la confirmation de ticket.
  ///
  /// In fr, this message translates to:
  /// **'Retour au tableau de bord'**
  String get backToDashboard;

  /// Pastille affichée quand le client est déjà passé au guichet.
  ///
  /// In fr, this message translates to:
  /// **'Terminé'**
  String get ticketServed;

  /// Bouton d'abandon de la présentation initiale.
  ///
  /// In fr, this message translates to:
  /// **'Passer'**
  String get onboardingSkip;

  /// Bouton d'avancement dans la présentation.
  ///
  /// In fr, this message translates to:
  /// **'Suivant'**
  String get onboardingNext;

  /// Bouton de retour dans la présentation.
  ///
  /// In fr, this message translates to:
  /// **'Précédent'**
  String get onboardingBack;

  /// Bouton final de la présentation.
  ///
  /// In fr, this message translates to:
  /// **'Commencer'**
  String get onboardingStart;

  /// Titre du premier écran de présentation.
  ///
  /// In fr, this message translates to:
  /// **'Fini les files d\'attente interminables.'**
  String get onboardingTitle1;

  /// Texte du premier écran de présentation.
  ///
  /// In fr, this message translates to:
  /// **'Prenez votre ticket à distance et suivez l\'évolution de la file en temps réel depuis votre téléphone.'**
  String get onboardingBody1;

  /// Titre du deuxième écran de présentation.
  ///
  /// In fr, this message translates to:
  /// **'Arrivez juste à temps.'**
  String get onboardingTitle2;

  /// Texte du deuxième écran de présentation.
  ///
  /// In fr, this message translates to:
  /// **'Visualisez le nombre de personnes avant vous et recevez une alerte dès que votre tour approche.'**
  String get onboardingBody2;

  /// Titre du troisième écran de présentation.
  ///
  /// In fr, this message translates to:
  /// **'Déjà un ticket papier ? Scannez-le.'**
  String get onboardingTitle3;

  /// Texte du troisième écran de présentation.
  ///
  /// In fr, this message translates to:
  /// **'Scannez son QR code : votre position et l\'attente estimée s\'affichent sur votre mobile, où que vous soyez.'**
  String get onboardingBody3;

  /// No description provided for @ticketServedNote.
  ///
  /// In fr, this message translates to:
  /// **'Votre passage est terminé. Vous pouvez reprendre un ticket à tout moment.'**
  String get ticketServedNote;

  /// No description provided for @notifTicketConfirmedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Votre ticket {number} est confirmé'**
  String notifTicketConfirmedTitle(String number);

  /// No description provided for @notifTicketConfirmedBody.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes inscrit dans la file {service} de l’agence {agency}.'**
  String notifTicketConfirmedBody(String service, String agency);

  /// No description provided for @notifProgressTitle.
  ///
  /// In fr, this message translates to:
  /// **'Encore {count} personnes avant votre tour'**
  String notifProgressTitle(int count);

  /// No description provided for @notifProgressBody.
  ///
  /// In fr, this message translates to:
  /// **'Temps d’attente estimé : {minutes} minutes. Préparez vos documents.'**
  String notifProgressBody(int minutes);

  /// No description provided for @notifProgressBodyNoEta.
  ///
  /// In fr, this message translates to:
  /// **'Encore {count} personnes avant vous. Préparez vos documents.'**
  String notifProgressBodyNoEta(Object count);

  /// No description provided for @notifApproachingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Votre tour approche !'**
  String get notifApproachingTitle;

  /// No description provided for @notifApproachingBody.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Il ne reste qu’une personne avant vous.} other{Il ne reste que {count} personnes avant vous.}} Rapprochez-vous de l’agence.'**
  String notifApproachingBody(int count);

  /// No description provided for @notifCalledTitle.
  ///
  /// In fr, this message translates to:
  /// **'C’est votre tour !'**
  String get notifCalledTitle;

  /// No description provided for @notifCalledBody.
  ///
  /// In fr, this message translates to:
  /// **'Le ticket {number} est appelé au {counter}. Présentez-vous immédiatement.'**
  String notifCalledBody(String number, String counter);

  /// No description provided for @notifReminderTitle.
  ///
  /// In fr, this message translates to:
  /// **'Votre ticket est toujours appelé'**
  String get notifReminderTitle;

  /// No description provided for @notifReminderBody.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez rejoindre le {counter} sans attendre.'**
  String notifReminderBody(String counter);

  /// No description provided for @notifAbsentTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez été marqué absent'**
  String get notifAbsentTitle;

  /// No description provided for @notifAbsentBody.
  ///
  /// In fr, this message translates to:
  /// **'Le ticket {number} a été marqué absent. Consultez l’application pour vérifier les possibilités de reprise.'**
  String notifAbsentBody(String number);

  /// No description provided for @notifResumedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Votre ticket a été réactivé'**
  String get notifResumedTitle;

  /// No description provided for @notifResumedBody.
  ///
  /// In fr, this message translates to:
  /// **'Le ticket {number} est de nouveau dans la file d’attente.'**
  String notifResumedBody(String number);

  /// No description provided for @notifServedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Votre passage est terminé'**
  String get notifServedTitle;

  /// No description provided for @notifServedBody.
  ///
  /// In fr, this message translates to:
  /// **'Merci d’avoir utilisé TONDE !'**
  String get notifServedBody;

  /// No description provided for @notifCounterFallback.
  ///
  /// In fr, this message translates to:
  /// **'guichet'**
  String get notifCounterFallback;

  /// No description provided for @notifCenterEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune notification pour le moment'**
  String get notifCenterEmpty;

  /// No description provided for @notifCenterEmptyBody.
  ///
  /// In fr, this message translates to:
  /// **'Vous serez prévenu à chaque étape de votre file d’attente.'**
  String get notifCenterEmptyBody;

  /// No description provided for @moreNotifications.
  ///
  /// In fr, this message translates to:
  /// **'Notifications'**
  String get moreNotifications;

  /// No description provided for @moreNotificationsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Alertes de file d’attente et appels au guichet'**
  String get moreNotificationsSubtitle;

  /// No description provided for @moreCallSound.
  ///
  /// In fr, this message translates to:
  /// **'Son à l’appel'**
  String get moreCallSound;

  /// No description provided for @moreCallSoundSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Fait sonner le téléphone quand votre numéro est appelé'**
  String get moreCallSoundSubtitle;

  /// No description provided for @notifDelete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la notification'**
  String get notifDelete;

  /// No description provided for @notifUnreadCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune non lue} =1{1 non lue} other{{count} non lues}}'**
  String notifUnreadCount(int count);

  /// No description provided for @profilePhotoTitle.
  ///
  /// In fr, this message translates to:
  /// **'Photo de profil'**
  String get profilePhotoTitle;

  /// No description provided for @profilePhotoHint.
  ///
  /// In fr, this message translates to:
  /// **'Touchez la photo pour la changer'**
  String get profilePhotoHint;

  /// No description provided for @profilePhotoCamera.
  ///
  /// In fr, this message translates to:
  /// **'Prendre une photo'**
  String get profilePhotoCamera;

  /// No description provided for @profilePhotoGallery.
  ///
  /// In fr, this message translates to:
  /// **'Choisir dans la galerie'**
  String get profilePhotoGallery;

  /// No description provided for @profilePhotoRemove.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la photo'**
  String get profilePhotoRemove;

  /// No description provided for @profilePhotoUpdated.
  ///
  /// In fr, this message translates to:
  /// **'Photo de profil mise à jour'**
  String get profilePhotoUpdated;

  /// No description provided for @profilePhotoRemoved.
  ///
  /// In fr, this message translates to:
  /// **'Photo de profil supprimée'**
  String get profilePhotoRemoved;

  /// No description provided for @profilePhotoFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de mettre à jour la photo de profil'**
  String get profilePhotoFailed;

  /// Validation locale avant envoi, pour éviter un aller-retour réseau sur une adresse manifestement fausse.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez une adresse e-mail valide.'**
  String get emailInvalid;

  /// Erreur de transport (pas de réseau, délai dépassé) : distincte d'un refus du serveur.
  ///
  /// In fr, this message translates to:
  /// **'Serveur injoignable. Vérifiez votre connexion.'**
  String get networkError;

  /// No description provided for @organizationTypeOther.
  ///
  /// In fr, this message translates to:
  /// **'Autre'**
  String get organizationTypeOther;

  /// Statut d'un ticket dont le service est rendu ou annulé.
  ///
  /// In fr, this message translates to:
  /// **'Terminé'**
  String get trackingStatusDone;

  /// No description provided for @accountDisabled.
  ///
  /// In fr, this message translates to:
  /// **'Ce compte a été désactivé. Contactez votre organisation.'**
  String get accountDisabled;

  /// No description provided for @accountLocked.
  ///
  /// In fr, this message translates to:
  /// **'Trop de tentatives. Réessayez dans quelques minutes.'**
  String get accountLocked;

  /// No description provided for @authErrorGeneric.
  ///
  /// In fr, this message translates to:
  /// **'La connexion a échoué. Réessayez.'**
  String get authErrorGeneric;

  /// No description provided for @authServerError.
  ///
  /// In fr, this message translates to:
  /// **'Le serveur rencontre un problème temporaire. Réessayez dans un instant.'**
  String get authServerError;

  /// No description provided for @passwordTooShort.
  ///
  /// In fr, this message translates to:
  /// **'Le mot de passe doit contenir au moins 8 caractères.'**
  String get passwordTooShort;

  /// No description provided for @assistanceMyTicket.
  ///
  /// In fr, this message translates to:
  /// **'Mon ticket'**
  String get assistanceMyTicket;

  /// No description provided for @assistanceFaq.
  ///
  /// In fr, this message translates to:
  /// **'Questions fréquentes'**
  String get assistanceFaq;

  /// No description provided for @assistanceContact.
  ///
  /// In fr, this message translates to:
  /// **'Nous contacter'**
  String get assistanceContact;

  /// No description provided for @assistanceGiveFeedback.
  ///
  /// In fr, this message translates to:
  /// **'Donner mon avis'**
  String get assistanceGiveFeedback;

  /// No description provided for @assistanceGiveFeedbackBody.
  ///
  /// In fr, this message translates to:
  /// **'Dites-nous comment s\'est passé votre passage.'**
  String get assistanceGiveFeedbackBody;

  /// No description provided for @assistanceReportBug.
  ///
  /// In fr, this message translates to:
  /// **'Signaler un problème'**
  String get assistanceReportBug;

  /// No description provided for @assistanceReportBugBody.
  ///
  /// In fr, this message translates to:
  /// **'Quelque chose ne fonctionne pas ? Décrivez-le.'**
  String get assistanceReportBugBody;

  /// No description provided for @assistanceMyFeedback.
  ///
  /// In fr, this message translates to:
  /// **'Mes retours'**
  String get assistanceMyFeedback;

  /// No description provided for @assistanceMyFeedbackBody.
  ///
  /// In fr, this message translates to:
  /// **'Suivez ce que vous nous avez envoyé.'**
  String get assistanceMyFeedbackBody;

  /// No description provided for @assistanceFeedbackSection.
  ///
  /// In fr, this message translates to:
  /// **'Avis et retours'**
  String get assistanceFeedbackSection;

  /// No description provided for @assistanceServiceStatus.
  ///
  /// In fr, this message translates to:
  /// **'État du service'**
  String get assistanceServiceStatus;

  /// No description provided for @helpCenterTitle.
  ///
  /// In fr, this message translates to:
  /// **'Centre d\'aide'**
  String get helpCenterTitle;

  /// No description provided for @helpCenterQuestion.
  ///
  /// In fr, this message translates to:
  /// **'Comment pouvons-nous vous aider ?'**
  String get helpCenterQuestion;

  /// No description provided for @helpInstitutionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Contacter mon institution'**
  String get helpInstitutionTitle;

  /// No description provided for @helpInstitutionBody.
  ///
  /// In fr, this message translates to:
  /// **'Une question concernant votre ticket ou le service de l\'agence.'**
  String get helpInstitutionBody;

  /// No description provided for @helpInstitutionAction.
  ///
  /// In fr, this message translates to:
  /// **'Appeler l\'institution'**
  String get helpInstitutionAction;

  /// No description provided for @helpTondeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Contacter TONDE'**
  String get helpTondeTitle;

  /// No description provided for @helpTondeBody.
  ///
  /// In fr, this message translates to:
  /// **'Un problème technique avec l\'application ou votre compte.'**
  String get helpTondeBody;

  /// No description provided for @helpTondeAction.
  ///
  /// In fr, this message translates to:
  /// **'Contacter le support'**
  String get helpTondeAction;

  /// No description provided for @helpFaqBody.
  ///
  /// In fr, this message translates to:
  /// **'Consultez les réponses aux questions courantes.'**
  String get helpFaqBody;

  /// No description provided for @helpFaqAction.
  ///
  /// In fr, this message translates to:
  /// **'Consulter la FAQ'**
  String get helpFaqAction;

  /// No description provided for @helpFeedbackTitle.
  ///
  /// In fr, this message translates to:
  /// **'Votre avis compte'**
  String get helpFeedbackTitle;

  /// No description provided for @helpFeedbackBody.
  ///
  /// In fr, this message translates to:
  /// **'Dites-nous ce que vous voulez voir s\'améliorer dans TONDE.'**
  String get helpFeedbackBody;

  /// No description provided for @supportTondeSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Support technique de l\'application'**
  String get supportTondeSubtitle;

  /// No description provided for @supportAlwaysOpen.
  ///
  /// In fr, this message translates to:
  /// **'Disponible 24 h/24, 7 j/7'**
  String get supportAlwaysOpen;

  /// No description provided for @supportChooseInstitution.
  ///
  /// In fr, this message translates to:
  /// **'Choisir mon institution'**
  String get supportChooseInstitution;

  /// No description provided for @supportInstitutionEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune institution liée à votre compte.'**
  String get supportInstitutionEmpty;

  /// No description provided for @supportInstitutionEmptyBody.
  ///
  /// In fr, this message translates to:
  /// **'Prenez un ticket ou parcourez les institutions pour trouver leurs coordonnées.'**
  String get supportInstitutionEmptyBody;

  /// No description provided for @supportBrowseInstitutions.
  ///
  /// In fr, this message translates to:
  /// **'Parcourir les institutions'**
  String get supportBrowseInstitutions;

  /// No description provided for @supportInstitutionNoChannel.
  ///
  /// In fr, this message translates to:
  /// **'Cette institution n\'a pas publié de coordonnées.'**
  String get supportInstitutionNoChannel;

  /// No description provided for @supportInstitutionNoChannelBody.
  ///
  /// In fr, this message translates to:
  /// **'Présentez-vous à l\'agence : le personnel vous répondra sur place.'**
  String get supportInstitutionNoChannelBody;

  /// No description provided for @supportCallInstitution.
  ///
  /// In fr, this message translates to:
  /// **'Appeler l\'institution'**
  String get supportCallInstitution;

  /// No description provided for @supportLoadFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les coordonnées.'**
  String get supportLoadFailed;

  /// No description provided for @supportClose.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get supportClose;

  /// No description provided for @faqIntro.
  ///
  /// In fr, this message translates to:
  /// **'Les réponses aux questions qu\'on nous pose le plus.'**
  String get faqIntro;

  /// No description provided for @feedbackIntro.
  ///
  /// In fr, this message translates to:
  /// **'Dites-nous ce qui marche, ce qui bloque, ou ce qui manque.'**
  String get feedbackIntro;

  /// No description provided for @feedbackThanksTitle.
  ///
  /// In fr, this message translates to:
  /// **'Merci !'**
  String get feedbackThanksTitle;

  /// No description provided for @feedbackThanksBody.
  ///
  /// In fr, this message translates to:
  /// **'Votre message est bien arrivé. Nous le lisons tous les jours.'**
  String get feedbackThanksBody;

  /// No description provided for @serviceReachable.
  ///
  /// In fr, this message translates to:
  /// **'Service joignable'**
  String get serviceReachable;

  /// No description provided for @serviceUnreachable.
  ///
  /// In fr, this message translates to:
  /// **'Service injoignable'**
  String get serviceUnreachable;

  /// No description provided for @faqTakeTicketTitle.
  ///
  /// In fr, this message translates to:
  /// **'Comment prendre un ticket ?'**
  String get faqTakeTicketTitle;

  /// No description provided for @faqTakeTicketBody.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrez l\'accueil, choisissez l\'organisation, l\'agence et le service, puis confirmez. Votre ticket apparaît aussitôt avec votre position.'**
  String get faqTakeTicketBody;

  /// No description provided for @faqAbsentTitle.
  ///
  /// In fr, this message translates to:
  /// **'Je n\'ai pas entendu mon appel, que faire ?'**
  String get faqAbsentTitle;

  /// No description provided for @faqAbsentBody.
  ///
  /// In fr, this message translates to:
  /// **'Votre ticket passe en « absent » mais garde sa place un moment. Depuis l\'accueil, appuyez sur « Reprendre mon ticket » avant l\'heure affichée : vous retrouvez la file, à la fin de votre priorité.'**
  String get faqAbsentBody;

  /// No description provided for @faqExpiredTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mon ticket a expiré'**
  String get faqExpiredTitle;

  /// No description provided for @faqExpiredBody.
  ///
  /// In fr, this message translates to:
  /// **'Un ticket non réclamé à temps quitte la file. Prenez-en un nouveau : votre position sera calculée sur la file du moment.'**
  String get faqExpiredBody;

  /// No description provided for @faqPausedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Le guichet est en pause'**
  String get faqPausedTitle;

  /// No description provided for @faqPausedBody.
  ///
  /// In fr, this message translates to:
  /// **'L\'heure de reprise s\'affiche sous le nom du guichet. Votre position ne bouge pas pendant la pause : seul le temps d\'attente estimé est reporté.'**
  String get faqPausedBody;

  /// No description provided for @faqNotificationsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Je ne reçois pas de notifications'**
  String get faqNotificationsTitle;

  /// No description provided for @faqNotificationsBody.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez que les notifications sont autorisées pour TONDE dans les réglages du téléphone, et que le mode silencieux n\'est pas actif. L\'application reste utilisable sans elles : le suivi s\'affiche à l\'écran.'**
  String get faqNotificationsBody;

  /// No description provided for @faqTwoTicketsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Puis-je prendre deux tickets ?'**
  String get faqTwoTicketsTitle;

  /// No description provided for @faqTwoTicketsBody.
  ///
  /// In fr, this message translates to:
  /// **'Non. Un seul ticket actif par compte, toutes organisations confondues : c\'est ce qui garantit que la file reste honnête pour tout le monde.'**
  String get faqTwoTicketsBody;

  /// No description provided for @feedbackReviewTitle.
  ///
  /// In fr, this message translates to:
  /// **'Donner mon avis'**
  String get feedbackReviewTitle;

  /// No description provided for @feedbackBugTitle.
  ///
  /// In fr, this message translates to:
  /// **'Signaler un problème'**
  String get feedbackBugTitle;

  /// No description provided for @feedbackCategory.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie'**
  String get feedbackCategory;

  /// No description provided for @feedbackCategoryReview.
  ///
  /// In fr, this message translates to:
  /// **'Avis'**
  String get feedbackCategoryReview;

  /// No description provided for @feedbackCategoryBug.
  ///
  /// In fr, this message translates to:
  /// **'Problème'**
  String get feedbackCategoryBug;

  /// No description provided for @feedbackCategorySuggestion.
  ///
  /// In fr, this message translates to:
  /// **'Suggestion'**
  String get feedbackCategorySuggestion;

  /// No description provided for @feedbackRating.
  ///
  /// In fr, this message translates to:
  /// **'Votre note'**
  String get feedbackRating;

  /// No description provided for @feedbackRatingHint.
  ///
  /// In fr, this message translates to:
  /// **'Facultatif'**
  String get feedbackRatingHint;

  /// No description provided for @feedbackMessage.
  ///
  /// In fr, this message translates to:
  /// **'Votre message'**
  String get feedbackMessage;

  /// No description provided for @feedbackMessageHint.
  ///
  /// In fr, this message translates to:
  /// **'Décrivez ce qui s\'est passé, en quelques phrases.'**
  String get feedbackMessageHint;

  /// No description provided for @feedbackMessageCounter.
  ///
  /// In fr, this message translates to:
  /// **'{count}/1000'**
  String feedbackMessageCounter(int count);

  /// No description provided for @feedbackMessageTooShort.
  ///
  /// In fr, this message translates to:
  /// **'Encore {count} caractères.'**
  String feedbackMessageTooShort(int count);

  /// No description provided for @feedbackSubmit.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer'**
  String get feedbackSubmit;

  /// No description provided for @feedbackSent.
  ///
  /// In fr, this message translates to:
  /// **'Merci, votre retour est envoyé.'**
  String get feedbackSent;

  /// No description provided for @feedbackRateLimited.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez envoyé plusieurs retours récemment. Réessayez dans une heure.'**
  String get feedbackRateLimited;

  /// No description provided for @feedbackAlreadySent.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez déjà signalé ce ticket dans cette catégorie.'**
  String get feedbackAlreadySent;

  /// No description provided for @feedbackFailed.
  ///
  /// In fr, this message translates to:
  /// **'L\'envoi a échoué. Réessayez.'**
  String get feedbackFailed;

  /// No description provided for @feedbackPrivacyNote.
  ///
  /// In fr, this message translates to:
  /// **'Votre retour est associé à votre compte et n\'est jamais publié.'**
  String get feedbackPrivacyNote;

  /// No description provided for @feedbackHistoryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mes retours'**
  String get feedbackHistoryTitle;

  /// No description provided for @feedbackHistoryEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun retour envoyé'**
  String get feedbackHistoryEmpty;

  /// No description provided for @feedbackHistoryEmptyBody.
  ///
  /// In fr, this message translates to:
  /// **'Vos avis et signalements apparaîtront ici, avec leur état de traitement.'**
  String get feedbackHistoryEmptyBody;

  /// No description provided for @feedbackStatusReceived.
  ///
  /// In fr, this message translates to:
  /// **'Reçu'**
  String get feedbackStatusReceived;

  /// No description provided for @feedbackStatusRead.
  ///
  /// In fr, this message translates to:
  /// **'Lu'**
  String get feedbackStatusRead;

  /// No description provided for @feedbackStatusResolved.
  ///
  /// In fr, this message translates to:
  /// **'Traité'**
  String get feedbackStatusResolved;

  /// No description provided for @contactWhatsApp.
  ///
  /// In fr, this message translates to:
  /// **'WhatsApp'**
  String get contactWhatsApp;

  /// No description provided for @contactCall.
  ///
  /// In fr, this message translates to:
  /// **'Appeler'**
  String get contactCall;

  /// No description provided for @contactEmail.
  ///
  /// In fr, this message translates to:
  /// **'E-mail'**
  String get contactEmail;

  /// No description provided for @contactNoChannel.
  ///
  /// In fr, this message translates to:
  /// **'Aucun moyen de contact n\'est configuré pour cette organisation.'**
  String get contactNoChannel;

  /// No description provided for @contactOpenFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'ouvrir cette application.'**
  String get contactOpenFailed;

  /// No description provided for @errOfflineDetail.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez votre connexion, puis réessayez. Rien n\'a été perdu.'**
  String get errOfflineDetail;

  /// No description provided for @errTicketActive.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez déjà un ticket en cours.'**
  String get errTicketActive;

  /// No description provided for @errTicketActiveDetail.
  ///
  /// In fr, this message translates to:
  /// **'Un seul ticket à la fois. Suivez celui-ci, ou annulez-le avant d\'en prendre un autre.'**
  String get errTicketActiveDetail;

  /// No description provided for @errBranchClosed.
  ///
  /// In fr, this message translates to:
  /// **'Cette agence est fermée.'**
  String get errBranchClosed;

  /// No description provided for @errBranchClosedDetail.
  ///
  /// In fr, this message translates to:
  /// **'Les tickets ne peuvent être pris que pendant les heures d\'ouverture.'**
  String get errBranchClosedDetail;

  /// No description provided for @errDailyLimit.
  ///
  /// In fr, this message translates to:
  /// **'La limite de tickets du jour est atteinte.'**
  String get errDailyLimit;

  /// No description provided for @errDailyLimitDetail.
  ///
  /// In fr, this message translates to:
  /// **'Réessayez demain, ou choisissez une autre agence.'**
  String get errDailyLimitDetail;

  /// No description provided for @errRateLimited.
  ///
  /// In fr, this message translates to:
  /// **'Trop de tentatives.'**
  String get errRateLimited;

  /// No description provided for @errRateLimitedDetail.
  ///
  /// In fr, this message translates to:
  /// **'Patientez un instant avant de réessayer.'**
  String get errRateLimitedDetail;

  /// No description provided for @errGracePeriod.
  ///
  /// In fr, this message translates to:
  /// **'Votre ticket n\'est pas encore reprenable.'**
  String get errGracePeriod;

  /// No description provided for @errGracePeriodDetail.
  ///
  /// In fr, this message translates to:
  /// **'Le guichet vient de vous appeler. Attendez la fin du délai, puis réessayez.'**
  String get errGracePeriodDetail;

  /// No description provided for @errTicketGone.
  ///
  /// In fr, this message translates to:
  /// **'Ce ticket n\'existe plus.'**
  String get errTicketGone;

  /// No description provided for @errTicketGoneDetail.
  ///
  /// In fr, this message translates to:
  /// **'Il a peut-être été clôturé entre-temps. Prenez-en un nouveau si besoin.'**
  String get errTicketGoneDetail;

  /// No description provided for @errServer.
  ///
  /// In fr, this message translates to:
  /// **'Le service a rencontré un problème.'**
  String get errServer;

  /// No description provided for @errServerDetail.
  ///
  /// In fr, this message translates to:
  /// **'Ce n\'est pas de votre fait. Réessayez dans un instant.'**
  String get errServerDetail;

  /// No description provided for @errValidation.
  ///
  /// In fr, this message translates to:
  /// **'Certaines informations sont invalides.'**
  String get errValidation;

  /// No description provided for @errForbidden.
  ///
  /// In fr, this message translates to:
  /// **'Cette action n\'est pas autorisée pour votre compte.'**
  String get errForbidden;

  /// No description provided for @errUnexpected.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur inattendue est survenue.'**
  String get errUnexpected;

  /// No description provided for @errUnexpectedDetail.
  ///
  /// In fr, this message translates to:
  /// **'Réessayez. Si cela persiste, signalez-le depuis l\'assistance.'**
  String get errUnexpectedDetail;

  /// No description provided for @errInProgress.
  ///
  /// In fr, this message translates to:
  /// **'Une demande identique est déjà en cours.'**
  String get errInProgress;

  /// No description provided for @errTechnicalDetails.
  ///
  /// In fr, this message translates to:
  /// **'Détails techniques'**
  String get errTechnicalDetails;

  /// No description provided for @actionChooseService.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un service'**
  String get actionChooseService;

  /// No description provided for @actionTakeNewTicket.
  ///
  /// In fr, this message translates to:
  /// **'Prendre un ticket'**
  String get actionTakeNewTicket;

  /// No description provided for @actionWait.
  ///
  /// In fr, this message translates to:
  /// **'Patientez'**
  String get actionWait;

  /// No description provided for @errRateLimitedSeconds.
  ///
  /// In fr, this message translates to:
  /// **'Trop de tentatives. Patientez {seconds} secondes.'**
  String errRateLimitedSeconds(int seconds);

  /// No description provided for @errIncident.
  ///
  /// In fr, this message translates to:
  /// **'Référence : {id}'**
  String errIncident(String id);

  /// Titre du widget d'écran d'accueil quand aucun ticket n'est actif.
  ///
  /// In fr, this message translates to:
  /// **'Aucun ticket'**
  String get widgetEmptyTitle;

  /// Invitation du widget d'écran d'accueil quand aucun ticket n'est actif.
  ///
  /// In fr, this message translates to:
  /// **'Touchez pour en prendre un'**
  String get widgetEmptyBody;

  /// Position dans la file, telle qu'affichée par le widget d'écran d'accueil.
  ///
  /// In fr, this message translates to:
  /// **'Position {position}'**
  String widgetPosition(int position);

  /// Attente estimée, telle qu'affichée par le widget d'écran d'accueil.
  ///
  /// In fr, this message translates to:
  /// **'≈ {minutes} min'**
  String widgetEta(int minutes);

  /// Heure de dernière mise à jour du widget d'écran d'accueil.
  ///
  /// In fr, this message translates to:
  /// **'Mis à jour à {time}'**
  String widgetUpdated(String time);

  /// Widget : un guichet de la file est en pause, heure de reprise inconnue.
  ///
  /// In fr, this message translates to:
  /// **'Guichet en pause'**
  String get widgetCounterPaused;

  /// Widget : un guichet de la file est en pause jusqu'à une heure connue.
  ///
  /// In fr, this message translates to:
  /// **'Pause jusqu\'à {time}'**
  String widgetCounterPausedUntil(String time);

  /// Entrée de menu qui propose d'épingler le widget.
  ///
  /// In fr, this message translates to:
  /// **'Widget d\'écran d\'accueil'**
  String get moreHomeWidget;

  /// Sous-titre de l'entrée de menu du widget.
  ///
  /// In fr, this message translates to:
  /// **'Votre ticket visible sans ouvrir l\'application'**
  String get moreHomeWidgetSubtitle;

  /// Message affiché après une demande d'épinglage du widget.
  ///
  /// In fr, this message translates to:
  /// **'Confirmez l\'ajout dans la fenêtre du lanceur.'**
  String get homeWidgetPinConfirm;

  /// Message affiché quand le lanceur refuse l'épinglage.
  ///
  /// In fr, this message translates to:
  /// **'Votre lanceur ne permet pas d\'ajouter le widget depuis l\'application. Ajoutez-le depuis l\'écran d\'accueil.'**
  String get homeWidgetPinUnsupported;

  /// Titre de la proposition d'épingler le widget, sur l'écran de confirmation d'un ticket.
  ///
  /// In fr, this message translates to:
  /// **'Suivez votre position depuis l\'accueil'**
  String get homeWidgetInviteTitle;

  /// Corps de la proposition d'épingler le widget.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez le widget TONDE pour voir votre numéro, votre position et l\'attente sans ouvrir l\'application.'**
  String get homeWidgetInviteBody;

  /// Bouton qui demande l'épinglage du widget.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter le widget'**
  String get homeWidgetInviteAccept;

  /// Bouton qui écarte la proposition d'épingler le widget.
  ///
  /// In fr, this message translates to:
  /// **'Plus tard'**
  String get homeWidgetInviteLater;

  /// Sous-titre de l'entrée de menu quand le widget est déjà posé sur l'écran d'accueil.
  ///
  /// In fr, this message translates to:
  /// **'Déjà sur votre écran d\'accueil'**
  String get moreHomeWidgetAdded;

  /// Message affiché quand on appuie sur l'entrée widget alors qu'il est déjà posé.
  ///
  /// In fr, this message translates to:
  /// **'Le widget est déjà sur votre écran d\'accueil. Pour le retirer, maintenez-le appuyé.'**
  String get homeWidgetAlreadyPlaced;

  /// Titre du pass ticket plein écran.
  ///
  /// In fr, this message translates to:
  /// **'Votre ticket'**
  String get passTitle;

  /// Badge indiquant que la position est poussée en temps réel par le serveur.
  ///
  /// In fr, this message translates to:
  /// **'En direct'**
  String get passLive;

  /// Heure de prise du ticket, {time} est une heure au format HH:mm.
  ///
  /// In fr, this message translates to:
  /// **'Pris à {time}'**
  String passTakenAt(String time);

  /// Heure approximative de passage, {time} est une heure HH:mm arrondie aux 5 minutes.
  ///
  /// In fr, this message translates to:
  /// **'Passage prévu vers {time}'**
  String passEtaClock(String time);

  /// Libellé d'accessibilité du QR code du pass, qui l'ouvre en plein écran.
  ///
  /// In fr, this message translates to:
  /// **'Agrandir le QR code'**
  String get passQrEnlarge;

  /// Titre de la section de progression de la file sur le pass ticket.
  ///
  /// In fr, this message translates to:
  /// **'Votre progression'**
  String get passProgressTitle;

  /// Légende sous le nom du guichet tant que le ticket n'a pas été appelé.
  ///
  /// In fr, this message translates to:
  /// **'En attente d\'appel'**
  String get passAwaitingCall;

  /// Bouton qui ouvre l'écran de suivi détaillé du ticket.
  ///
  /// In fr, this message translates to:
  /// **'Voir les détails'**
  String get passViewDetails;

  /// Badge du pass quand aucune mise à jour de la file n'est disponible.
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne'**
  String get passOffline;

  /// Titre de l'écran de scan d'un ticket papier.
  ///
  /// In fr, this message translates to:
  /// **'Scanner un ticket papier'**
  String get scanTitle;

  /// Consigne sous le cadre de visée.
  ///
  /// In fr, this message translates to:
  /// **'Placez le QR code du ticket dans le cadre'**
  String get scanHint;

  /// Bouton qui allume la lampe du téléphone pendant le scan.
  ///
  /// In fr, this message translates to:
  /// **'Lampe'**
  String get scanTorch;

  /// Message quand le QR scanné n'est pas un ticket.
  ///
  /// In fr, this message translates to:
  /// **'Ce QR code n\'est pas un ticket TONDE.'**
  String get scanNotTonde;

  /// Titre quand la caméra est refusée.
  ///
  /// In fr, this message translates to:
  /// **'Accès à la caméra refusé'**
  String get scanPermissionTitle;

  /// Explication quand la caméra est refusée.
  ///
  /// In fr, this message translates to:
  /// **'Autorisez la caméra dans les réglages du téléphone pour scanner votre ticket.'**
  String get scanPermissionBody;

  /// Message quand aucune caméra n'est utilisable.
  ///
  /// In fr, this message translates to:
  /// **'La caméra n\'est pas disponible sur cet appareil.'**
  String get scanUnavailable;

  /// Titre de l'écran qui affiche un ticket papier scanné.
  ///
  /// In fr, this message translates to:
  /// **'Ticket papier'**
  String get scannedTitle;

  /// Avertissement honnête : le ticket scanné n'est pas rattaché au compte.
  ///
  /// In fr, this message translates to:
  /// **'Lecture seule : ce ticket n\'est pas lié à votre compte, vous ne recevrez pas d\'alerte. Tirez vers le bas pour actualiser.'**
  String get scannedReadOnly;

  /// Titre quand le QR ne correspond à aucun ticket.
  ///
  /// In fr, this message translates to:
  /// **'Ticket introuvable'**
  String get scannedNotFoundTitle;

  /// Explication quand le ticket scanné est inconnu ou expiré.
  ///
  /// In fr, this message translates to:
  /// **'Ce ticket n\'existe pas ou date de plus de 24 heures.'**
  String get scannedNotFoundBody;

  /// Bouton pour relancer le scan.
  ///
  /// In fr, this message translates to:
  /// **'Scanner un autre ticket'**
  String get scanAgain;

  /// Bouton d'accueil qui ouvre le scan d'un ticket papier.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai un ticket papier'**
  String get homeScanAction;

  /// Bilan après passage : attente réelle entre la prise du ticket et l'appel.
  ///
  /// In fr, this message translates to:
  /// **'{minutes} min d\'attente'**
  String closureWaited(int minutes);

  /// Bilan après passage : durée réelle du service au guichet.
  ///
  /// In fr, this message translates to:
  /// **'{minutes} min au guichet'**
  String closureAtCounter(int minutes);

  /// Titre du journal des tickets terminés (onglet Tickets).
  ///
  /// In fr, this message translates to:
  /// **'Mes passages'**
  String get historyTitle;

  /// Journal des passages : attente moyenne réelle sur les passages servis.
  ///
  /// In fr, this message translates to:
  /// **'Attente moyenne : {minutes} min'**
  String historyAverageWait(int minutes);

  /// Journal des passages : ticket servi, sans durée connue.
  ///
  /// In fr, this message translates to:
  /// **'Servi'**
  String get historyServed;

  /// Journal des passages : ticket annulé ou expiré.
  ///
  /// In fr, this message translates to:
  /// **'Annulé'**
  String get historyCancelled;

  /// Absence : temps restant de la fenêtre de reprise, à la seconde.
  ///
  /// In fr, this message translates to:
  /// **'Encore {remaining} pour reprendre votre place'**
  String absentTimeLeft(String remaining);

  /// Absence : une nouvelle absence clôturerait le ticket.
  ///
  /// In fr, this message translates to:
  /// **'Dernière chance : une nouvelle absence annulera votre ticket.'**
  String get absentLastChance;

  /// Absence : le serveur refuse le retour en file (plafond atteint).
  ///
  /// In fr, this message translates to:
  /// **'Absences répétées : le retour en file n\'est plus possible. Annulez ce ticket pour en prendre un nouveau.'**
  String get absentRecoveryRefused;

  /// Lien vers la réinitialisation, sur l'écran de connexion.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe oublié ?'**
  String get forgotPasswordLink;

  /// Titre de l'écran de demande de réinitialisation.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe oublié'**
  String get forgotPasswordTitle;

  /// Explication en tête de l'écran de demande.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez l\'adresse e-mail de votre compte. Nous vous enverrons un lien pour choisir un nouveau mot de passe.'**
  String get forgotPasswordIntro;

  /// Bouton : demander le lien de réinitialisation.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer le lien'**
  String get forgotPasswordSend;

  /// Passer à la saisie du lien reçu par e-mail.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai reçu le lien'**
  String get forgotPasswordHaveLink;

  /// Titre de la confirmation neutre après la demande.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez vos e-mails'**
  String get forgotPasswordSentTitle;

  /// Confirmation neutre : ne dit jamais si le compte existe.
  ///
  /// In fr, this message translates to:
  /// **'Si un compte existe pour {email}, un lien vient d\'y être envoyé. Il est valable 30 minutes. Pensez à vérifier vos indésirables, puis copiez le lien et collez-le ici.'**
  String forgotPasswordSentBody(String email);

  /// Revenir au formulaire de demande.
  ///
  /// In fr, this message translates to:
  /// **'Renvoyer ou changer d\'adresse'**
  String get forgotPasswordResend;

  /// Lien de retour vers l'écran de connexion.
  ///
  /// In fr, this message translates to:
  /// **'Retour à la connexion'**
  String get backToLogin;

  /// Titre de l'écran de réinitialisation.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau mot de passe'**
  String get resetPasswordTitle;

  /// Explication quand le lien doit être collé.
  ///
  /// In fr, this message translates to:
  /// **'Collez le lien reçu par e-mail, puis choisissez votre nouveau mot de passe.'**
  String get resetPasswordIntro;

  /// Explication quand le lien a été ouvert directement.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez votre nouveau mot de passe.'**
  String get resetPasswordIntroFromLink;

  /// Le jeton est venu de l'adresse ouverte.
  ///
  /// In fr, this message translates to:
  /// **'Lien de réinitialisation reconnu'**
  String get resetLinkDetected;

  /// Champ où coller le lien de réinitialisation.
  ///
  /// In fr, this message translates to:
  /// **'Lien reçu par e-mail'**
  String get resetTokenLabel;

  /// Bouton : coller le presse-papiers dans le champ du lien.
  ///
  /// In fr, this message translates to:
  /// **'Coller le lien'**
  String get resetPasteLink;

  /// Le texte collé ne contient pas de jeton plausible.
  ///
  /// In fr, this message translates to:
  /// **'Ce n\'est pas un lien de réinitialisation Tonde. Copiez le lien entier depuis l\'e-mail.'**
  String get resetTokenInvalidFormat;

  /// Champ du nouveau mot de passe.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau mot de passe'**
  String get newPasswordLabel;

  /// Aide sous le champ du nouveau mot de passe.
  ///
  /// In fr, this message translates to:
  /// **'8 caractères au minimum.'**
  String get newPasswordHelper;

  /// Champ de confirmation du nouveau mot de passe.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer le mot de passe'**
  String get confirmPasswordLabel;

  /// Validation : confirmation différente.
  ///
  /// In fr, this message translates to:
  /// **'Les deux mots de passe ne correspondent pas.'**
  String get passwordsDoNotMatch;

  /// Validation : limite bcrypt du serveur.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe trop long : 72 octets au maximum.'**
  String get passwordTooLong;

  /// Erreur INVALID_RESET_TOKEN.
  ///
  /// In fr, this message translates to:
  /// **'Ce lien a expiré ou a déjà servi. Demandez-en un nouveau : il reste valable 30 minutes.'**
  String get resetTokenExpired;

  /// Erreur PASSWORD_NOT_SET.
  ///
  /// In fr, this message translates to:
  /// **'Ce compte se connecte sans mot de passe (code reçu par SMS). Utilisez votre numéro de téléphone pour vous connecter.'**
  String get resetPasswordNotSet;

  /// Après un lien refusé : refaire la demande.
  ///
  /// In fr, this message translates to:
  /// **'Demander un nouveau lien'**
  String get resetRequestNewLink;

  /// Bouton : valider le nouveau mot de passe.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer le mot de passe'**
  String get resetPasswordSubmit;

  /// Bandeau de connexion après une réinitialisation réussie.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe modifié. Connectez-vous avec le nouveau ; vos autres appareils ont été déconnectés.'**
  String get passwordResetDone;

  /// Titre du bandeau de message diffusé par l'agence.
  ///
  /// In fr, this message translates to:
  /// **'Message de l\'agence'**
  String get agencyMessageTitle;

  /// Titre du bandeau de message, avec le nom de l'agence.
  ///
  /// In fr, this message translates to:
  /// **'Message · {agency}'**
  String agencyMessageFrom(String agency);

  /// Rappel sur le pass d'un ticket papier rattaché.
  ///
  /// In fr, this message translates to:
  /// **'Ticket papier ajouté à votre compte. Gardez le papier : le guichet peut vous le demander.'**
  String get paperTicketNote;

  /// Ticket papier scanné mais non rattachable.
  ///
  /// In fr, this message translates to:
  /// **'Ticket papier déjà lié à un compte, ou clos. Lecture seule : vous ne recevrez pas d\'alerte pour ce ticket.'**
  String get scannedPaperNotClaimable;

  /// Le QR scanné est celui du ticket déjà suivi.
  ///
  /// In fr, this message translates to:
  /// **'C\'est votre ticket {number} : il est déjà suivi dans l\'application.'**
  String scannedIsYours(String number);

  /// Ouvrir le suivi du ticket actif.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir mon ticket'**
  String get claimOpenMyTicket;

  /// Confirmation après rattachement d'un ticket papier.
  ///
  /// In fr, this message translates to:
  /// **'Ticket ajouté : vous serez alerté à l\'appel.'**
  String get claimDone;

  /// Explication au-dessus du bouton de rattachement.
  ///
  /// In fr, this message translates to:
  /// **'Ce ticket papier n\'est lié à aucun compte. Ajoutez-le pour suivre votre place et être alerté à l\'appel, même loin du guichet.'**
  String get claimBody;

  /// Bouton : rattacher le ticket papier au compte.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter à mon compte'**
  String get claimButton;

  /// Refus : un ticket est déjà actif.
  ///
  /// In fr, this message translates to:
  /// **'Vous suivez déjà le ticket {number}. Annulez-le d\'abord pour ajouter celui-ci.'**
  String claimAlreadyActive(String number);

  /// Refus TICKET_NOT_CLAIMABLE.
  ///
  /// In fr, this message translates to:
  /// **'Ce ticket ne peut plus être ajouté : il est déjà lié à un compte ou n\'est plus actif.'**
  String get claimNotClaimable;

  /// Rattachement impossible hors ligne.
  ///
  /// In fr, this message translates to:
  /// **'Pas de connexion. L\'ajout au compte demande Internet ; réessayez une fois connecté.'**
  String get claimOffline;

  /// Échec générique du rattachement.
  ///
  /// In fr, this message translates to:
  /// **'L\'ajout a échoué. Réessayez dans un instant.'**
  String get claimFailed;

  /// Salutation de l'accueil, avec le prénom.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour, {name}'**
  String homeGreeting(String name);

  /// Sous-titre de la tuile de compte (onglet Plus).
  ///
  /// In fr, this message translates to:
  /// **'Photo, nom et coordonnées'**
  String get moreAccountSubtitle;

  /// Titre de la liste des organisations.
  ///
  /// In fr, this message translates to:
  /// **'Organisations'**
  String get organizationsTitle;

  /// Libellé de la ligne qui donne l'état exact du ticket.
  ///
  /// In fr, this message translates to:
  /// **'État'**
  String get stateLabel;

  /// Le client est le prochain à être appelé (personne devant lui).
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes le prochain'**
  String get stateNext;

  /// Valeur de la ligne État quand le ticket est appelé.
  ///
  /// In fr, this message translates to:
  /// **'Appelé maintenant'**
  String get stateCalledValue;

  /// Consigne quand le ticket est appelé à un guichet connu.
  ///
  /// In fr, this message translates to:
  /// **'Présentez-vous au {counter} avec votre ticket.'**
  String stateCalledBody(String counter);

  /// Guichet pas encore transmis : le client le lit sur l'écran d'appel.
  ///
  /// In fr, this message translates to:
  /// **'Voir l\'écran d\'appel'**
  String get stateCounterOnScreen;

  /// Le client est pris en charge au guichet.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes au guichet'**
  String get stateAtCounterTitle;

  /// Valeur courte de la ligne État pendant la prise en charge.
  ///
  /// In fr, this message translates to:
  /// **'Au guichet'**
  String get stateAtCounterValue;

  /// Prise en charge en cours à un guichet connu.
  ///
  /// In fr, this message translates to:
  /// **'Prise en charge en cours au {counter}.'**
  String stateAtCounterBody(String counter);

  /// Prise en charge en cours, guichet inconnu.
  ///
  /// In fr, this message translates to:
  /// **'Prise en charge en cours.'**
  String get stateAtCounterBodyNoCounter;

  /// Explication de l'état absent.
  ///
  /// In fr, this message translates to:
  /// **'Votre numéro a été appelé en votre absence.'**
  String get stateAbsentBody;

  /// Explication d'un passage terminé.
  ///
  /// In fr, this message translates to:
  /// **'Merci de votre visite. Vous pouvez reprendre un ticket à tout moment.'**
  String get stateDoneBody;

  /// Explication d'un ticket annulé ou expiré.
  ///
  /// In fr, this message translates to:
  /// **'Ce ticket n\'est plus dans la file.'**
  String get stateCancelledBody;

  /// Bouton : ouvrir le pass (QR) quand le client est appelé ou au guichet.
  ///
  /// In fr, this message translates to:
  /// **'Afficher mon ticket'**
  String get showMyTicket;

  /// Notification : plus personne devant le client.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes le prochain !'**
  String get notifNextTitle;

  /// Notification : plus personne devant le client.
  ///
  /// In fr, this message translates to:
  /// **'Le ticket {number} sera appelé au prochain tour. Restez près des guichets.'**
  String notifNextBody(String number);

  /// Notification : le guichet où se présenter a changé.
  ///
  /// In fr, this message translates to:
  /// **'Changement de guichet'**
  String get notifCounterChangedTitle;

  /// Notification : le guichet où se présenter a changé.
  ///
  /// In fr, this message translates to:
  /// **'Le ticket {number} est désormais attendu au {counter}.'**
  String notifCounterChangedBody(String number, String counter);

  /// Notification : le ticket a été annulé ou a expiré.
  ///
  /// In fr, this message translates to:
  /// **'Votre ticket a été annulé'**
  String get notifCancelledTitle;

  /// Notification : le ticket a été annulé ou a expiré.
  ///
  /// In fr, this message translates to:
  /// **'Le ticket {number} n\'est plus dans la file. Reprenez un ticket si besoin.'**
  String notifCancelledBody(String number);

  /// Notification de suivi en direct : personnes devant le client.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 personne devant vous} other{{count} personnes devant vous}}'**
  String liveAheadTitle(int count);

  /// Notification de suivi en direct : numéro puis détail.
  ///
  /// In fr, this message translates to:
  /// **'Ticket {number} · {detail}'**
  String liveTicketLine(String number, String detail);

  /// Notification de suivi en direct : attente estimée.
  ///
  /// In fr, this message translates to:
  /// **'environ {minutes} min d\'attente'**
  String liveEta(int minutes);

  /// Titre de la section qui regroupe les pages légales dans l'onglet Plus.
  ///
  /// In fr, this message translates to:
  /// **'Informations légales'**
  String get legalSection;

  /// Lien vers la politique de confidentialité publique.
  ///
  /// In fr, this message translates to:
  /// **'Politique de confidentialité'**
  String get legalPrivacy;

  /// Lien vers les conditions d'utilisation publiques.
  ///
  /// In fr, this message translates to:
  /// **'Conditions d\'utilisation'**
  String get legalTerms;

  /// Lien vers les mentions légales publiques.
  ///
  /// In fr, this message translates to:
  /// **'Mentions légales'**
  String get legalNotice;

  /// Lien vers la page des licences et de la propriété intellectuelle.
  ///
  /// In fr, this message translates to:
  /// **'Licences'**
  String get legalLicenses;

  /// Message affiché quand aucun navigateur ne peut ouvrir une page légale.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'ouvrir cette page.'**
  String get legalOpenError;

  /// Entrée de l'onglet Plus qui supprime définitivement le compte.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer mon compte'**
  String get deleteAccount;

  /// Titre de la confirmation de suppression de compte.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer définitivement mon compte ?'**
  String get deleteAccountConfirmTitle;

  /// Explication affichée avant la suppression définitive du compte.
  ///
  /// In fr, this message translates to:
  /// **'Vos données personnelles seront anonymisées, votre ticket en cours annulé et votre session fermée. Saisissez votre mot de passe pour confirmer.'**
  String get deleteAccountConfirmBody;

  /// Champ de confirmation : mot de passe du compte ou code OTP reçu par SMS.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get deleteAccountSecret;

  /// Bouton qui confirme la suppression du compte.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer définitivement'**
  String get deleteAccountConfirm;

  /// Message affiché après une suppression réussie.
  ///
  /// In fr, this message translates to:
  /// **'Compte supprimé.'**
  String get deleteAccountSuccess;

  /// Message d'erreur de suppression de compte.
  ///
  /// In fr, this message translates to:
  /// **'Suppression impossible : {reason}'**
  String deleteAccountError(String reason);

  /// Mot de passe refusé lors de la suppression du compte.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe incorrect ou manquant.'**
  String get deleteAccountBadPassword;

  /// Compte sans mot de passe (inscrit par SMS) : la suppression passe par l'assistance.
  ///
  /// In fr, this message translates to:
  /// **'Ce compte n\'a pas de mot de passe. Contactez l\'assistance TONDE pour le supprimer.'**
  String get deleteAccountNeedsSupport;

  /// Libellé affiché quand une fonction n'est pas encore activée.
  ///
  /// In fr, this message translates to:
  /// **'Bientôt disponible'**
  String get featureComingSoon;

  /// Explication quand la réinitialisation du mot de passe est désactivée.
  ///
  /// In fr, this message translates to:
  /// **'Le mot de passe oublié sera disponible dans une prochaine version.'**
  String get comingSoonPasswordReset;

  /// Explication quand la vérification de l'adresse e-mail est désactivée.
  ///
  /// In fr, this message translates to:
  /// **'La vérification de l\'adresse e-mail sera disponible dans une prochaine version.'**
  String get comingSoonEmailVerification;

  /// Explication quand la connexion par code SMS est désactivée.
  ///
  /// In fr, this message translates to:
  /// **'La connexion par code SMS sera disponible dans une prochaine version.'**
  String get comingSoonPhoneOtp;

  /// Titre de la connexion par code SMS.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter par SMS'**
  String get phoneSignInTitle;

  /// Introduction de la connexion par code SMS.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez votre numéro de téléphone : nous vous enverrons un code de 6 chiffres.'**
  String get phoneSignInSubtitle;

  /// Libellé du champ de numéro de téléphone.
  ///
  /// In fr, this message translates to:
  /// **'Numéro de téléphone'**
  String get phoneLabel;

  /// Libellé du champ du code de vérification.
  ///
  /// In fr, this message translates to:
  /// **'Code de vérification'**
  String get otpLabel;

  /// Bouton d'envoi du code SMS.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer le code'**
  String get sendOtpButton;

  /// Titre de confirmation d'un code envoyé.
  ///
  /// In fr, this message translates to:
  /// **'Code envoyé'**
  String get otpRequestedTitle;

  /// Confirmation d'un code envoyé, avec le numéro destinataire.
  ///
  /// In fr, this message translates to:
  /// **'Un code de 6 chiffres vient d\'être envoyé à {phone}. Saisissez-le pour vous connecter.'**
  String otpRequestedBody(String phone);

  /// Bouton de connexion après saisie du code.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get otpVerifyButton;

  /// Bouton de renvoi du code SMS.
  ///
  /// In fr, this message translates to:
  /// **'Renvoyer le code'**
  String get otpResend;

  /// Libellé de décompte avant renvoi du code.
  ///
  /// In fr, this message translates to:
  /// **'Renvoyer dans {seconds} s'**
  String otpResendIn(String seconds);

  /// Message quand le code est refusé.
  ///
  /// In fr, this message translates to:
  /// **'Le code est incorrect ou a expiré.'**
  String get otpInvalid;

  /// Message quand trop de codes ont été demandés.
  ///
  /// In fr, this message translates to:
  /// **'Trop de tentatives. Réessayez dans {seconds} s.'**
  String otpRateLimited(String seconds);

  /// Titre de l'écran de vérification d'adresse e-mail.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez votre e-mail'**
  String get emailVerificationTitle;

  /// Introduction de la vérification d'adresse e-mail.
  ///
  /// In fr, this message translates to:
  /// **'Nous avons envoyé un message à {email}. Confirmez votre adresse pour activer votre compte.'**
  String emailVerificationBody(String email);

  /// Bouton de renvoi de l'e-mail de vérification.
  ///
  /// In fr, this message translates to:
  /// **'Renvoyer l\'e-mail'**
  String get emailVerificationResend;

  /// Bouton lancé après vérification de l'adresse.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai vérifié mon adresse'**
  String get emailVerificationCheck;

  /// Note affichée sur l'inscription quand la vérification est désactivée.
  ///
  /// In fr, this message translates to:
  /// **'Aucune vérification d\'e-mail pour le moment : votre compte est créé immédiatement.'**
  String get registerVerificationNote;

  /// Action de marquer toutes les notifications comme lues.
  ///
  /// In fr, this message translates to:
  /// **'Tout marquer comme lu'**
  String get notifMarkAllRead;

  /// Action de vider l'historique des notifications.
  ///
  /// In fr, this message translates to:
  /// **'Tout effacer'**
  String get notifClearAll;

  /// Titre de la section des notifications du jour.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui'**
  String get notifSectionToday;

  /// Titre de la section des notifications d'hier.
  ///
  /// In fr, this message translates to:
  /// **'Hier'**
  String get notifSectionYesterday;

  /// Titre de la section des notifications plus anciennes.
  ///
  /// In fr, this message translates to:
  /// **'Plus tôt'**
  String get notifSectionEarlier;

  /// Message affiché quand toutes les notifications sont lues.
  ///
  /// In fr, this message translates to:
  /// **'Tout est lu'**
  String get notifAllRead;

  /// Titre de la présentation sur l'appel au guichet.
  ///
  /// In fr, this message translates to:
  /// **'On vous appelle au guichet.'**
  String get onboardingTitleCall;

  /// Texte de la présentation sur l'appel au guichet.
  ///
  /// In fr, this message translates to:
  /// **'Votre téléphone sonne en plein écran dès qu\'on appelle votre numéro, même si vous êtes dans une autre application.'**
  String get onboardingBodyCall;

  /// Message quand le numéro de téléphone est invalide.
  ///
  /// In fr, this message translates to:
  /// **'Numéro de téléphone invalide.'**
  String get phoneInvalid;

  /// Message quand le code n'a pas le bon nombre de chiffres.
  ///
  /// In fr, this message translates to:
  /// **'Le code doit comporter 6 chiffres.'**
  String get otpLengthInvalid;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle réservation'**
  String get rdvNewBooking;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle réservation'**
  String get rdvNewBookingTitle;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Agence'**
  String get rdvStepAgency;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Service'**
  String get rdvStepService;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Créneau'**
  String get rdvStepSlot;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Choisir une date'**
  String get rdvPickDate;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Aucune agence disponible.'**
  String get rdvNoAgency;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Aucun service pour cette agence.'**
  String get rdvNoService;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Aucun créneau ce jour. Essayez une autre date.'**
  String get rdvNoSlots;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Complet'**
  String get rdvSlotFull;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Places restantes'**
  String get rdvSlotRemaining;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Réservation confirmée'**
  String get rdvBookingConfirmed;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Votre rendez-vous est réservé. Vous le retrouverez dans l\'onglet Rendez-vous.'**
  String get rdvBookingConfirmedBody;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Échec de la réservation'**
  String get rdvBookingFailed;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Détails du rendez-vous'**
  String get rdvDetailTitle;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Voir les détails'**
  String get rdvViewDetail;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Durée'**
  String get rdvDuration;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'min'**
  String get rdvMinutesUnit;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Créé le'**
  String get rdvCreatedOn;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Rappel envoyé'**
  String get rdvReminderSent;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Annulé le'**
  String get rdvCancelledOn;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Fermé'**
  String get rdvSlotClosed;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Visiteur'**
  String get rdvVisitor;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Quand'**
  String get rdvSectionWhen;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui'**
  String get rdvToday;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Demain'**
  String get rdvTomorrow;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Essayez un autre jour ou une autre agence.'**
  String get rdvNoSlotsHint;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Voulez-vous vraiment annuler ce rendez-vous ? La place sera immédiatement libérée.'**
  String get rdvCancelConfirmBody;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get rdvCancelConfirmYes;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Conserver'**
  String get rdvCancelConfirmNo;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Rendez-vous annulé'**
  String get rdvCancelled;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Échec de l\'annulation'**
  String get rdvCancelFailed;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Ce rendez-vous est clos. Vous ne pouvez plus l\'annuler.'**
  String get rdvClosedNotice;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Votre rendez-vous est confirmé. Présentez-vous à l\'agence à l\'heure du créneau.'**
  String get rdvUpcomingNotice;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Date'**
  String get rdvStepDate;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Choisissez d’abord une date pour voir les créneaux.'**
  String get rdvChooseDateHint;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get rdvContinue;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Choisissez un créneau pour continuer.'**
  String get rdvChooseSlotHint;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Date'**
  String get rdvSummaryDate;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get rdvBack;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Récapitulatif'**
  String get rdvConfirmTitle;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez les détails avant de confirmer.'**
  String get rdvConfirmSummary;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Confirmer le rendez-vous'**
  String get rdvConfirmBook;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Historique'**
  String get rdvHistoryTab;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'À venir'**
  String get rdvUpcomingTab;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Aucun rendez-vous passé'**
  String get rdvEmptyHistoryTitle;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Vos rendez-vous terminés ou annulés apparaîtront ici.'**
  String get rdvEmptyHistoryMessage;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger'**
  String get rdvErrorTitle;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Durée'**
  String get rdvSlotDuration;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Agence'**
  String get rdvSummaryAgency;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Service'**
  String get rdvSummaryService;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Créneau'**
  String get rdvSummarySlot;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez votre connexion puis réessayez.'**
  String get rdvErrorHint;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle réservation'**
  String get rdvEmptyHistoryAction;

  /// Accusé de réservation selon le statut renvoyé par le backend (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Demande envoyée'**
  String get rdvBookingPendingTitle;

  /// Accusé de réservation selon le statut renvoyé par le backend (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Votre demande est en attente de confirmation par l\'agence. Vous la retrouverez dans l\'onglet Rendez-vous.'**
  String get rdvBookingPendingBody;

  /// Texte du flux de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Adresse'**
  String get rdvSummaryAddress;

  /// Texte du calendrier de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Date choisie'**
  String get rdvCalendarSelectedLabel;

  /// Texte du calendrier de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Disponible'**
  String get rdvCalendarLegendAvailable;

  /// Texte du calendrier de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Fermé'**
  String get rdvCalendarLegendClosed;

  /// Texte du calendrier de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Disponibilité non communiquée'**
  String get rdvCalendarLegendUnknown;

  /// Texte du calendrier de réservation (lot B).
  ///
  /// In fr, this message translates to:
  /// **'Aucune date disponible ce mois-ci.'**
  String get rdvCalendarEmptyMonth;

  /// No description provided for @rdvModeMine.
  ///
  /// In fr, this message translates to:
  /// **'Mes RDV'**
  String get rdvModeMine;

  /// No description provided for @rdvModeSlots.
  ///
  /// In fr, this message translates to:
  /// **'Créneaux'**
  String get rdvModeSlots;

  /// No description provided for @rdvReferenceCode.
  ///
  /// In fr, this message translates to:
  /// **'Code RDV'**
  String get rdvReferenceCode;

  /// No description provided for @rdvArrivalNotice.
  ///
  /// In fr, this message translates to:
  /// **'Présentez-vous 10 min avant à l\'accueil ou scannez votre code RDV'**
  String get rdvArrivalNotice;

  /// No description provided for @rdvDirections.
  ///
  /// In fr, this message translates to:
  /// **'Itinéraire'**
  String get rdvDirections;

  /// No description provided for @rdvReschedule.
  ///
  /// In fr, this message translates to:
  /// **'Reprogrammer'**
  String get rdvReschedule;

  /// No description provided for @rdvRescheduleTitle.
  ///
  /// In fr, this message translates to:
  /// **'Reprogrammer le rendez-vous'**
  String get rdvRescheduleTitle;

  /// No description provided for @rdvRescheduleSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Rendez-vous reprogrammé'**
  String get rdvRescheduleSuccess;

  /// No description provided for @rdvRescheduleFailed.
  ///
  /// In fr, this message translates to:
  /// **'Échec de la reprogrammation'**
  String get rdvRescheduleFailed;

  /// No description provided for @rdvConvertToTicket.
  ///
  /// In fr, this message translates to:
  /// **'Transformer en ticket à l\'arrivée'**
  String get rdvConvertToTicket;

  /// No description provided for @rdvConvertSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Ticket créé dans la file d\'attente'**
  String get rdvConvertSuccess;

  /// No description provided for @rdvConvertTicketNumber.
  ///
  /// In fr, this message translates to:
  /// **'Votre numéro de ticket'**
  String get rdvConvertTicketNumber;

  /// No description provided for @rdvViewMyTicket.
  ///
  /// In fr, this message translates to:
  /// **'Voir mon ticket'**
  String get rdvViewMyTicket;

  /// No description provided for @rdvConvertFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de convertir ce rendez-vous'**
  String get rdvConvertFailed;

  /// No description provided for @rdvCancelShort.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get rdvCancelShort;

  /// No description provided for @rdvFlowTitle.
  ///
  /// In fr, this message translates to:
  /// **'Prendre un RDV'**
  String get rdvFlowTitle;

  /// No description provided for @rdvStep1Title.
  ///
  /// In fr, this message translates to:
  /// **'Institution, agence et service'**
  String get rdvStep1Title;

  /// No description provided for @rdvStep2Title.
  ///
  /// In fr, this message translates to:
  /// **'Date et heure'**
  String get rdvStep2Title;

  /// No description provided for @rdvStep3Title.
  ///
  /// In fr, this message translates to:
  /// **'Vos informations'**
  String get rdvStep3Title;

  /// No description provided for @rdvStep4Title.
  ///
  /// In fr, this message translates to:
  /// **'RDV confirmé'**
  String get rdvStep4Title;

  /// No description provided for @rdvStepShort1.
  ///
  /// In fr, this message translates to:
  /// **'Service'**
  String get rdvStepShort1;

  /// No description provided for @rdvStepShort2.
  ///
  /// In fr, this message translates to:
  /// **'Créneau'**
  String get rdvStepShort2;

  /// No description provided for @rdvStepShort3.
  ///
  /// In fr, this message translates to:
  /// **'Infos'**
  String get rdvStepShort3;

  /// No description provided for @rdvStepShort4.
  ///
  /// In fr, this message translates to:
  /// **'Confirmé'**
  String get rdvStepShort4;

  /// No description provided for @rdvInstitutionLabel.
  ///
  /// In fr, this message translates to:
  /// **'Institution'**
  String get rdvInstitutionLabel;

  /// No description provided for @rdvChooseInstitutionHint.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez une institution pour commencer'**
  String get rdvChooseInstitutionHint;

  /// No description provided for @rdvAvgDurationLabel.
  ///
  /// In fr, this message translates to:
  /// **'Durée moyenne'**
  String get rdvAvgDurationLabel;

  /// No description provided for @rdvDocumentsHint.
  ///
  /// In fr, this message translates to:
  /// **'Pièce d\'identité et référence de dossier si demandés.'**
  String get rdvDocumentsHint;

  /// No description provided for @rdvMorning.
  ///
  /// In fr, this message translates to:
  /// **'Matin'**
  String get rdvMorning;

  /// No description provided for @rdvAfternoon.
  ///
  /// In fr, this message translates to:
  /// **'Après-midi'**
  String get rdvAfternoon;

  /// No description provided for @rdvSlotAvailable.
  ///
  /// In fr, this message translates to:
  /// **'Disponible'**
  String get rdvSlotAvailable;

  /// No description provided for @rdvUpdatedJustNow.
  ///
  /// In fr, this message translates to:
  /// **'Créneaux mis à jour à l\'instant'**
  String get rdvUpdatedJustNow;

  /// No description provided for @rdvSlotsFromCache.
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne — affichage des derniers créneaux connus'**
  String get rdvSlotsFromCache;

  /// No description provided for @rdvNoSlotsThisWeek.
  ///
  /// In fr, this message translates to:
  /// **'Aucun créneau disponible cette semaine'**
  String get rdvNoSlotsThisWeek;

  /// No description provided for @rdvTakeOnSiteTicket.
  ///
  /// In fr, this message translates to:
  /// **'Prendre un ticket sur place'**
  String get rdvTakeOnSiteTicket;

  /// No description provided for @rdvNotifyIfSlotOpens.
  ///
  /// In fr, this message translates to:
  /// **'Me prévenir si un créneau se libère'**
  String get rdvNotifyIfSlotOpens;

  /// No description provided for @rdvAlertSubscribed.
  ///
  /// In fr, this message translates to:
  /// **'Vous serez prévenu via la cloche de notifications si un créneau se libère.'**
  String get rdvAlertSubscribed;

  /// No description provided for @rdvAlertAlreadyOpenNow.
  ///
  /// In fr, this message translates to:
  /// **'Des créneaux sont déjà disponibles — choisissez directement une date.'**
  String get rdvAlertAlreadyOpenNow;

  /// No description provided for @rdvAlertFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'enregistrer l\'alerte pour le moment'**
  String get rdvAlertFailed;

  /// No description provided for @rdvFullNameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom complet'**
  String get rdvFullNameLabel;

  /// No description provided for @rdvPhoneLabel.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get rdvPhoneLabel;

  /// No description provided for @rdvNotesLabel.
  ///
  /// In fr, this message translates to:
  /// **'Motif ou notes (optionnel)'**
  String get rdvNotesLabel;

  /// No description provided for @rdvAddToCalendar.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter au calendrier du téléphone'**
  String get rdvAddToCalendar;

  /// No description provided for @rdvAddedToCalendar.
  ///
  /// In fr, this message translates to:
  /// **'Événement ajouté au calendrier'**
  String get rdvAddedToCalendar;

  /// No description provided for @rdvCalendarAddFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'ouvrir le calendrier du téléphone'**
  String get rdvCalendarAddFailed;

  /// No description provided for @rdvViewMyRdv.
  ///
  /// In fr, this message translates to:
  /// **'Voir mes RDV'**
  String get rdvViewMyRdv;

  /// No description provided for @rdvShareReceipt.
  ///
  /// In fr, this message translates to:
  /// **'Partager / Exporter le reçu'**
  String get rdvShareReceipt;

  /// No description provided for @rdvReceiptTitle.
  ///
  /// In fr, this message translates to:
  /// **'Reçu de rendez-vous'**
  String get rdvReceiptTitle;

  /// No description provided for @rdvErrSlotFull.
  ///
  /// In fr, this message translates to:
  /// **'Ce créneau vient d\'être pris. Choisissez-en un autre.'**
  String get rdvErrSlotFull;

  /// No description provided for @rdvErrAlreadyActive.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez déjà un RDV actif pour ce service.'**
  String get rdvErrAlreadyActive;

  /// No description provided for @rdvErrNotCancellable.
  ///
  /// In fr, this message translates to:
  /// **'Ce rendez-vous ne peut plus être annulé.'**
  String get rdvErrNotCancellable;

  /// No description provided for @rdvErrNotToday.
  ///
  /// In fr, this message translates to:
  /// **'La conversion en ticket est possible uniquement le jour du rendez-vous.'**
  String get rdvErrNotToday;

  /// No description provided for @rdvErrNotConfirmed.
  ///
  /// In fr, this message translates to:
  /// **'Seul un rendez-vous confirmé peut être transformé en ticket.'**
  String get rdvErrNotConfirmed;

  /// No description provided for @rdvErrOfflineRetry.
  ///
  /// In fr, this message translates to:
  /// **'Pas de connexion. Vérifiez votre réseau puis réessayez.'**
  String get rdvErrOfflineRetry;

  /// No description provided for @rdvErrForbidden.
  ///
  /// In fr, this message translates to:
  /// **'Action non autorisée pour ce compte.'**
  String get rdvErrForbidden;

  /// No description provided for @rdvSearchSlotsHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une institution ou un service'**
  String get rdvSearchSlotsHint;

  /// No description provided for @rdvChipThisWeek.
  ///
  /// In fr, this message translates to:
  /// **'Cette semaine'**
  String get rdvChipThisWeek;

  /// No description provided for @rdvChipSectorUniversity.
  ///
  /// In fr, this message translates to:
  /// **'Université'**
  String get rdvChipSectorUniversity;

  /// No description provided for @rdvProximityChip.
  ///
  /// In fr, this message translates to:
  /// **'À proximité'**
  String get rdvProximityChip;

  /// No description provided for @rdvProximityUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Position indisponible — affichage sans distance'**
  String get rdvProximityUnavailable;

  /// No description provided for @rdvBadgeOpen.
  ///
  /// In fr, this message translates to:
  /// **'Créneaux ouverts'**
  String get rdvBadgeOpen;

  /// No description provided for @rdvBadgeFullWeek.
  ///
  /// In fr, this message translates to:
  /// **'Complet cette semaine'**
  String get rdvBadgeFullWeek;

  /// No description provided for @rdvExplorerEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun service ne correspond à votre recherche'**
  String get rdvExplorerEmpty;

  /// No description provided for @rdvSeeSlotsCta.
  ///
  /// In fr, this message translates to:
  /// **'Voir les créneaux / Prendre RDV'**
  String get rdvSeeSlotsCta;

  /// No description provided for @rdvTakeTicketCta.
  ///
  /// In fr, this message translates to:
  /// **'Prendre un ticket'**
  String get rdvTakeTicketCta;

  /// No description provided for @rdvSlotSelectorTitle.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un créneau'**
  String get rdvSlotSelectorTitle;

  /// No description provided for @rdvMyOrgsFilterAll.
  ///
  /// In fr, this message translates to:
  /// **'Toutes'**
  String get rdvMyOrgsFilterAll;

  /// No description provided for @rdvAgencyLabel.
  ///
  /// In fr, this message translates to:
  /// **'Agence'**
  String get rdvAgencyLabel;

  /// No description provided for @rdvPendingInfoShort.
  ///
  /// In fr, this message translates to:
  /// **'Confirmé sous 15 min maximum par l\'agence'**
  String get rdvPendingInfoShort;

  /// No description provided for @rdvSlotGridEmptyDay.
  ///
  /// In fr, this message translates to:
  /// **'Aucun créneau à cette date'**
  String get rdvSlotGridEmptyDay;

  /// No description provided for @rdvUpdatedAgo.
  ///
  /// In fr, this message translates to:
  /// **'Créneaux mis à jour il y a {minutes} min'**
  String rdvUpdatedAgo(int minutes);

  /// No description provided for @rdvFreeTomorrowAt.
  ///
  /// In fr, this message translates to:
  /// **'Libre demain à {time}'**
  String rdvFreeTomorrowAt(String time);

  /// No description provided for @rdvFreeTodayAt.
  ///
  /// In fr, this message translates to:
  /// **'Libre aujourd\'hui à {time}'**
  String rdvFreeTodayAt(String time);

  /// No description provided for @rdvFreeOnDateAt.
  ///
  /// In fr, this message translates to:
  /// **'Libre le {date} à {time}'**
  String rdvFreeOnDateAt(String date, String time);

  /// No description provided for @rdvSlotsTodayCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 créneau aujourd\'hui} other{{count} créneaux aujourd\'hui}}'**
  String rdvSlotsTodayCount(int count);

  /// No description provided for @rdvRequirementsLabel.
  ///
  /// In fr, this message translates to:
  /// **'Prérequis'**
  String get rdvRequirementsLabel;

  /// No description provided for @rdvReminderScheduled.
  ///
  /// In fr, this message translates to:
  /// **'Rappel programmé 10 min avant le rendez-vous'**
  String get rdvReminderScheduled;

  /// No description provided for @rdvPreparingTicket.
  ///
  /// In fr, this message translates to:
  /// **'Création du ticket en cours…'**
  String get rdvPreparingTicket;

  /// No description provided for @rdvDirectionsUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Itinéraire indisponible pour cette agence'**
  String get rdvDirectionsUnavailable;

  /// No description provided for @explorerByInstitution.
  ///
  /// In fr, this message translates to:
  /// **'Par institution'**
  String get explorerByInstitution;

  /// No description provided for @explorerByService.
  ///
  /// In fr, this message translates to:
  /// **'Par service'**
  String get explorerByService;

  /// No description provided for @explorerOpenNow.
  ///
  /// In fr, this message translates to:
  /// **'Ouvert maintenant'**
  String get explorerOpenNow;

  /// No description provided for @institutionViewCta.
  ///
  /// In fr, this message translates to:
  /// **'Voir l\'entreprise'**
  String get institutionViewCta;

  /// No description provided for @orgHoursTab.
  ///
  /// In fr, this message translates to:
  /// **'Horaires'**
  String get orgHoursTab;

  /// No description provided for @orgInfoTab.
  ///
  /// In fr, this message translates to:
  /// **'Infos'**
  String get orgInfoTab;

  /// No description provided for @orgClosedDay.
  ///
  /// In fr, this message translates to:
  /// **'Fermé'**
  String get orgClosedDay;

  /// No description provided for @orgTodaySuffix.
  ///
  /// In fr, this message translates to:
  /// **'(aujourd\'hui)'**
  String get orgTodaySuffix;

  /// No description provided for @nextSlotShortLabel.
  ///
  /// In fr, this message translates to:
  /// **'Prochain créneau'**
  String get nextSlotShortLabel;

  /// No description provided for @serviceDocsCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} pièces'**
  String serviceDocsCount(int count);

  /// No description provided for @moreServicesCount.
  ///
  /// In fr, this message translates to:
  /// **'+{count} autres'**
  String moreServicesCount(int count);

  /// No description provided for @servicePrepareTitle.
  ///
  /// In fr, this message translates to:
  /// **'Pièces à apporter'**
  String get servicePrepareTitle;

  /// No description provided for @serviceDocsReady.
  ///
  /// In fr, this message translates to:
  /// **'{done}/{total} prêtes'**
  String serviceDocsReady(int done, int total);

  /// No description provided for @serviceDocsEmptyHint.
  ///
  /// In fr, this message translates to:
  /// **'Aucune pièce particulière renseignée. Munissez-vous d\'une pièce d\'identité par précaution.'**
  String get serviceDocsEmptyHint;

  /// No description provided for @serviceHowItWorksTitle.
  ///
  /// In fr, this message translates to:
  /// **'Comment ça se passe'**
  String get serviceHowItWorksTitle;

  /// No description provided for @serviceGeneralFlowNote.
  ///
  /// In fr, this message translates to:
  /// **'Présentez-vous avec votre ticket ou votre QR code à l\'accueil. L\'agent vérifie vos documents avant de vous servir.'**
  String get serviceGeneralFlowNote;

  /// No description provided for @queueNowCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} en file actuellement'**
  String queueNowCount(int count);

  /// No description provided for @noOpenInstitutionsNow.
  ///
  /// In fr, this message translates to:
  /// **'Aucune institution ouverte maintenant'**
  String get noOpenInstitutionsNow;

  /// No description provided for @serviceChooseSlotCta.
  ///
  /// In fr, this message translates to:
  /// **'Créneaux & RDV'**
  String get serviceChooseSlotCta;

  /// No description provided for @rdvCarouselHint.
  ///
  /// In fr, this message translates to:
  /// **'Faites glisser ou sélectionnez un jour'**
  String get rdvCarouselHint;

  /// No description provided for @rdvSeeCalendar.
  ///
  /// In fr, this message translates to:
  /// **'Voir le calendrier'**
  String get rdvSeeCalendar;

  /// No description provided for @explorerFiltersTitle.
  ///
  /// In fr, this message translates to:
  /// **'Filtres et affichage'**
  String get explorerFiltersTitle;

  /// No description provided for @explorerResetFilters.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser'**
  String get explorerResetFilters;

  /// No description provided for @rdvSelectSlotTitle.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez un créneau'**
  String get rdvSelectSlotTitle;

  /// No description provided for @rdvSlotPlaces.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 place} other{{count} places}}'**
  String rdvSlotPlaces(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr', 'rn'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
    case 'rn':
      return AppLocalizationsRn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
