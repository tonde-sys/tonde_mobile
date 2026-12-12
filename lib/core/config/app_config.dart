/// Version affichée à l'utilisateur et envoyée au serveur.
///
/// La CI fournit `TONDE_APP_VERSION` depuis le tag publié, ce qui rend le
/// numéro infaillible en release. La valeur par défaut ne sert qu'aux builds
/// locaux ; un test vérifie qu'elle reste alignée sur `pubspec.yaml`.
///
/// Elle était recopiée à la main et était restée à `1.0.1` pendant sept
/// versions : l'écran « À propos », les retours clients et la table des
/// appareils annonçaient tous une version fausse, ce qui rendait impossible le
/// diagnostic d'un push non reçu.
///
/// Le numéro de build (`+N`) n'est pas montré.
  const String kAppVersion = String.fromEnvironment(
    'TONDE_APP_VERSION',
    defaultValue: '1.1.1',
  );

/// Environnements d'exécution de l'application.
enum AppEnvironment {
  dev,
  staging,
  prod;

  static AppEnvironment fromName(String name) {
    return AppEnvironment.values.firstWhere(
      (environment) => environment.name == name,
      orElse: () => throw ArgumentError.value(
        name,
        'TONDE_ENVIRONMENT',
        'Environnement inconnu (attendu : dev, staging ou prod).',
      ),
    );
  }
}

/// Configuration non secrète fournie à la compilation via `--dart-define`.
class AppConfig {
  const AppConfig._({
    required this.environment,
    required this.apiBaseUrl,
    required this.enableHttpLogging,
    required this.supportWhatsApp,
    required this.supportPhone,
    required this.supportEmail,
    required this.passwordResetEnabled,
    required this.emailVerificationEnabled,
    required this.phoneOtpEnabled,
  });

  factory AppConfig.fromEnvironment() {
    return AppConfig.parse(
      environmentName: const String.fromEnvironment(
        'TONDE_ENVIRONMENT',
        defaultValue: 'dev',
      ),
      apiBaseUrlRaw: const String.fromEnvironment('TONDE_API_BASE_URL'),
      enableHttpLogging: const bool.fromEnvironment(
        'TONDE_HTTP_LOGGING',
        defaultValue: false,
      ),
      // Aucune valeur par défaut : un numéro de support inventé vaudrait moins
      // que pas de numéro du tout, parce qu'il enverrait les gens appeler
      // quelqu'un qui n'a rien à voir avec TONDE.
      supportWhatsAppRaw: const String.fromEnvironment(
        'TONDE_SUPPORT_WHATSAPP',
      ),
      supportPhoneRaw: const String.fromEnvironment('TONDE_SUPPORT_PHONE'),
      supportEmailRaw: const String.fromEnvironment('TONDE_SUPPORT_EMAIL'),
      // Fonctions du back-end : le back-end est sur Render, donc aujourd'hui
      // il n'a ni e-mail vérifié ni OTP. Les écrans sont déjà construits ;
      // ces repères permettent de les activer d'un coup quand le back-end
      // aura quitté Render pour un VPS (email + OTP + code SMS).
      passwordResetEnabled: const bool.fromEnvironment(
        'TONDE_FEATURE_PASSWORD_RESET',
        defaultValue: false,
      ),
      emailVerificationEnabled: const bool.fromEnvironment(
        'TONDE_FEATURE_EMAIL_VERIFICATION',
        defaultValue: false,
      ),
      phoneOtpEnabled: const bool.fromEnvironment(
        'TONDE_FEATURE_PHONE_OTP',
        defaultValue: false,
      ),
    );
  }

  /// Construit la configuration depuis des valeurs brutes, pour les tests.
  factory AppConfig.parse({
    required String environmentName,
    required String apiBaseUrlRaw,
    required bool enableHttpLogging,
    String supportWhatsAppRaw = '',
    String supportPhoneRaw = '',
    String supportEmailRaw = '',
    bool passwordResetEnabled = false,
    bool emailVerificationEnabled = false,
    bool phoneOtpEnabled = false,
  }) {
    final environment = AppEnvironment.fromName(environmentName);
    Uri? apiBaseUrl;
    if (apiBaseUrlRaw.isNotEmpty) {
      apiBaseUrl = Uri.tryParse(apiBaseUrlRaw);
      if (apiBaseUrl == null || !apiBaseUrl.hasAuthority) {
        throw ArgumentError.value(
          apiBaseUrlRaw,
          'TONDE_API_BASE_URL',
          'URL invalide.',
        );
      }
      final isLocal =
          apiBaseUrl.host == 'localhost' || apiBaseUrl.host == '127.0.0.1';
      if (apiBaseUrl.scheme != 'https' &&
          !(isLocal && apiBaseUrl.scheme == 'http')) {
        throw ArgumentError.value(
          apiBaseUrlRaw,
          'TONDE_API_BASE_URL',
          'Le schéma doit être https (http toléré uniquement en local).',
        );
      }
    }
    return AppConfig._(
      environment: environment,
      apiBaseUrl: apiBaseUrl,
      enableHttpLogging: enableHttpLogging,
      supportWhatsApp: _digitsOrEmpty(supportWhatsAppRaw),
      supportPhone: _digitsOrEmpty(supportPhoneRaw),
      supportEmail: supportEmailRaw.trim(),
      passwordResetEnabled: passwordResetEnabled,
      emailVerificationEnabled: emailVerificationEnabled,
      phoneOtpEnabled: phoneOtpEnabled,
    );
  }

  /// URL publique utilisée quand aucun `--dart-define` n'est fourni.
  /// Les pages légales doivent rester joignables dans un build local.
  // `Uri(...)` n'est pas constructible en const : ce champ est donc `final`,
  // mais il reste immuable et partagé par toutes les configurations.
  static final Uri fallbackLegalBase = Uri(
    scheme: 'https',
    host: 'tonde-api-bdi.onrender.com',
  );

  /// URL d'une page légale publique, servie par le backend.
  Uri legalUri(String path) {
    final base = apiBaseUrl ?? fallbackLegalBase;
    return base.replace(path: path.startsWith('/') ? path : '/$path');
  }

  final AppEnvironment environment;

  /// Base URL de l'API. Nulle tant que le backend n'est pas configuré.
  final Uri? apiBaseUrl;

  final bool enableHttpLogging;

  /// Numéro WhatsApp du support, chiffres seuls (`257…`), vide si non configuré.
  final String supportWhatsApp;

  /// Numéro de téléphone du support, vide si non configuré.
  final String supportPhone;

  /// Adresse e-mail du support, vide si non configurée.
  final String supportEmail;

  /// Mot de passe oublié disponible. Désactivé tant que le back-end n'a
  /// pas les routes d'envoi de lien de réinitialisation.
  final bool passwordResetEnabled;

  /// Vérification du compte par e-mail disponible.
  final bool emailVerificationEnabled;

  /// Enregistrement et connexion par code SMS (OTP) disponibles.
  final bool phoneOtpEnabled;

  /// Vrai dès qu'au moins un canal de contact est configuré.
  bool get hasSupportContact =>
      supportWhatsApp.isNotEmpty ||
      supportPhone.isNotEmpty ||
      supportEmail.isNotEmpty;

  bool get isApiConfigured => apiBaseUrl != null;

  /// Racine versionnée de l'API (`https://…/api/v1`).
  ///
  /// Centralisée ici parce que trois consommateurs doivent parler au même
  /// endroit : le client HTTP, le WebSocket et les tests. Laisser chacun
  /// concaténer `/api/v1` produisait deux variantes selon qu'une barre oblique
  /// finale traînait ou non — et une seule des deux atteignait le serveur.
  Uri? get apiRoot {
    final base = apiBaseUrl;
    if (base == null) {
      return null;
    }
    final prefix = base.path.endsWith('/')
        ? base.path.substring(0, base.path.length - 1)
        : base.path;
    return base.replace(path: '$prefix/api/v1');
  }
}

/// Ne garde que les chiffres d'un numéro saisi avec des espaces, des tirets ou
/// un `+`. Les liens `tel:` et `wa.me` n'acceptent rien d'autre.
String _digitsOrEmpty(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  return digits;
}
