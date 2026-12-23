/// Chemins de navigation de l'application.
abstract final class AppRoutes {
  /// Écran d'attente affiché tant que la session n'est pas résolue.
  ///
  /// Il n'est visible qu'au tout premier lancement, ou lorsque la réponse du
  /// serveur tarde : c'est lui qui empêche l'écran de connexion d'apparaître
  /// puis de disparaître quand un utilisateur est déjà connecté.
  static const String startup = '/demarrage';

  static const String home = '/';
  static const String login = '/connexion';
  static const String register = '/inscription';

  /// Demande d'un lien de réinitialisation (`?email=` pour pré-remplir).
  static const String forgotPassword = '/mot-de-passe-oublie';

  /// Choix du nouveau mot de passe (`?token=` quand le lien est ouvert).
  static const String resetPassword = '/reinitialiser-mot-de-passe';

  /// Chemin du lien envoyé par le serveur (`PASSWORD_RESET_URL`). Déclaré
  /// aussi dans l'application : le jour où ce domaine ouvre l'application
  /// (App Links), le lien de l'e-mail arrive directement au bon écran.
  static const String resetPasswordWeb = '/reset-password';

  /// Connexion juste après une réinitialisation réussie.
  static const String loginAfterReset = '/connexion?reinitialise=1';

  /// Connexion par code SMS (`?phone=` pour pré-remplir le numéro).
  static const String phoneSignIn = '/connexion-sms';

  /// Vérification de l'adresse e-mail après inscription (`?email=`).
  static const String emailVerification = '/verifier-email';

  static String emailVerificationPath(String? email) =>
      email == null || email.isEmpty
      ? emailVerification
      : Uri(
          path: emailVerification,
          queryParameters: {'email': email},
        ).toString();

  /// Connexion par SMS (`?phone=` pour pré-remplir le numéro).
  static String phoneSignInPath({String? phone}) =>
      phone == null || phone.isEmpty
      ? phoneSignIn
      : Uri(path: phoneSignIn, queryParameters: {'phone': phone}).toString();

  /// Routes accessibles sans session.
  ///
  /// `emailVerification` n'en fait pas partie : elle n'est atteinte qu'après
  /// une inscription, donc avec une session déjà ouverte. Y ajouter la route
  /// renverrait l'utilisateur vers l'accueil dès qu'il est authentifié — ce
  /// qui ferait passer l'écran de vérification à côté de lui.
  static const Set<String> publicAuthRoutes = {
    login,
    register,
    forgotPassword,
    resetPassword,
    resetPasswordWeb,
    phoneSignIn,
  };

  static String forgotPasswordPath({String? email}) =>
      email == null || email.isEmpty
      ? forgotPassword
      : Uri(path: forgotPassword, queryParameters: {'email': email}).toString();
  static const String organizations = '/organizations';
  static const String organizationDetail = '/organizations/:id';

  /// Étape 1 : les services de l'agence choisie.
  static const String agencyServices =
      '/organizations/:organizationId/agencies/:agencyId';

  /// Étape 2 : confirmation de la prise de ticket pour un service donné.
  static const String agencyTicket =
      '/organizations/:organizationId/agencies/:agencyId/services/:serviceId';

  /// Parcours A « Prendre un RDV » (paramètres optionnels en query :
  /// `organizationId`, `agencyId`, `serviceId`).
  static const String bookingNew = '/rendez-vous/nouveau';

  static String bookingNewPath({
    String? organizationId,
    String? agencyId,
    String? serviceId,
  }) {
    final params = <String, String>{
      'organizationId': ?organizationId,
      'agencyId': ?agencyId,
      'serviceId': ?serviceId,
    };
    return Uri(
      path: bookingNew,
      queryParameters: params.isEmpty ? null : params,
    ).toString();
  }

  static const String foundation = '/socle';
  static const String profile = '/profil';
  static const String profileEdit = '/profil/modifier';
  static const String queueTracking = '/tickets/suivi';

  /// Historique des notifications, ouvert depuis la cloche de l'accueil.
  ///
  /// Ce n'est pas un onglet de la barre basse : l'onglet Rendez-vous y a
  /// remplacé Notifications (lot B). La cloche de l'accueil y donne accès.
  static const String notifications = '/notifications';

  /// Formulaire de retour. La catégorie passe en paramètre de requête
  /// (`?categorie=bug`) plutôt qu'en `extra` : un lien partagé ou rouvert
  /// après redémarrage garde ainsi la bonne catégorie, alors que `extra` est
  /// perdu dès que la route est reconstruite.
  static const String feedbackNew = '/assistance/avis';

  /// Historique « Mes retours ».
  static const String myFeedback = '/assistance/mes-retours';

  /// Questions fréquentes du centre d'aide.
  static const String faq = '/assistance/faq';

  /// Scan du QR d'un ticket papier (lecture seule).
  static const String scan = '/scan';

  /// État public d'un ticket papier scanné, par son jeton QR.
  static const String scannedTicket = '/scan/:token';

  static String scannedTicketPath(String token) =>
      '/scan/${Uri.encodeComponent(token)}';

  static String organizationDetailPath(String organizationId) =>
      '/organizations/$organizationId';

  static String agencyServicesPath({
    required String organizationId,
    required String agencyId,
  }) => '/organizations/$organizationId/agencies/$agencyId';

  static String agencyTicketPath({
    required String organizationId,
    required String agencyId,
    required String serviceId,
  }) => '/organizations/$organizationId/agencies/$agencyId/services/$serviceId';
}
