import 'package:tonde/features/auth/domain/user.dart';

/// Accès à la session : connexion, inscription, déconnexion.
///
/// L'identifiant de connexion est l'**e-mail** : c'est ce que le backend
/// accepte (`POST /auth/login`), et c'est la seule adresse que le compte porte
/// de façon certaine. Le mock de démonstration suit le même contrat pour que
/// les écrans et les tests ne dépendent pas du mode d'exécution.
abstract interface class AuthService {
  /// Retourne l'utilisateur connecté, ou null si personne n'est connecté.
  ///
  /// En mode backend, la session est restaurée depuis le refresh token : un
  /// utilisateur qui rouvre l'application n'a pas à ressaisir son mot de passe.
  Future<User?> currentUser();

  /// Authentifie [email] avec [password].
  ///
  /// Lève [InvalidCredentialsException] si les identifiants sont refusés.
  Future<User> login({required String email, required String password});

  /// Crée un compte et connecte l'utilisateur.
  ///
  /// Lève [EmailAlreadyTakenException] si l'adresse est déjà utilisée.
  Future<User> register({
    required String name,
    required String email,
    required String password,
  });

  /// Met à jour les informations du profil de l'utilisateur connecté.
  ///
  /// Renvoie le profil mis à jour. Les champs non fournis sont conservés.
  /// Lève [NotAuthenticatedException] si aucun utilisateur n'est connecté.
  ///
  /// Tous les champs restent dans la signature parce que l'écran de profil les
  /// présente, mais le backend ne sait aujourd'hui modifier que le nom : les
  /// implémentations qui parlent au serveur n'envoient que celui-ci et
  /// renvoient le profil tel que le serveur le voit.
  Future<User> updateProfile({
    String? name,
    String? email,
    String? phone,
    String? role,
    String? organization,
  });

  /// Déconnecte l'utilisateur courant.
  Future<void> logout();

  /// Demande un lien de réinitialisation du mot de passe pour [email].
  ///
  /// La réponse est volontairement **neutre** : le serveur dit la même chose
  /// que l'adresse ait un compte ou non (`POST /auth/forgot-password`). Un
  /// message « adresse inconnue » permettrait de sonder qui est inscrit. Le
  /// seul échec possible est donc technique (réseau, trop de demandes).
  Future<void> requestPasswordReset({required String email});

  /// Remplace le mot de passe à l'aide du jeton reçu par e-mail.
  ///
  /// Le jeton est à usage unique et expire au bout de 30 minutes. Toutes les
  /// sessions ouvertes du compte sont fermées par le serveur.
  ///
  /// Lève [InvalidResetTokenException] si le jeton est inconnu, expiré ou déjà
  /// utilisé, et [PasswordNotSetException] si le compte n'a jamais eu de mot
  /// de passe (inscription par téléphone).
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  });

  /// Demande un code de vérification par SMS pour [phone].
  ///
  /// Le serveur envoie un code à 6 chiffres ; le compte est créé ou connecté
  /// au moment de la vérification (`POST /auth/register/phone` +
  /// `POST /auth/verify-otp`). La réponse est neutre, comme pour le mot de
  /// passe oublié : on ne dit jamais si le numéro est déjà inscrit.
  Future<void> requestPhoneOtp({
    required String phone,
    String? deviceId,
  });

  /// Vérifie le code SMS et connecte l'utilisateur.
  ///
  /// Lève [InvalidOtpException] si le code est mauvais ou expiré,
  /// [PhoneRateLimitedException] si trop de codes ont été demandés ou que le
  /// numéro est temporairement bloqué.
  Future<User> verifyPhoneOtp({
    required String phone,
    required String otp,
    String? deviceId,
  });

  /// Anonymise définitivement le compte courant côté serveur.
  ///
  /// Le backend exige la confirmation exacte « SUPPRIMER » et, selon le type
  /// de compte, soit le mot de passe, soit un code OTP. Les jetons locaux sont
  /// effacés seulement après une réponse réussie.
  Future<void> deleteAccount({
    required String confirmation,
    String? password,
    String? otp,
  });
}

/// Levée quand les identifiants de connexion sont refusés.
final class InvalidCredentialsException implements Exception {
  const InvalidCredentialsException();
}

/// Levée quand le compte existe mais a été désactivé par un administrateur.
///
/// Distincte de [InvalidCredentialsException] : réessayer ne servira à rien, et
/// un message « mot de passe incorrect » enverrait l'utilisateur réinitialiser
/// un mot de passe qui n'a aucun problème.
final class AccountDisabledException implements Exception {
  const AccountDisabledException();
}

/// Levée quand le compte est temporairement bloqué après trop d'échecs.
///
/// Le serveur bloque pour une durée limitée : l'écran doit dire d'attendre, pas
/// de vérifier ses identifiants.
final class AccountLockedException implements Exception {
  const AccountLockedException();
}

/// Levée quand l'adresse e-mail demandée est déjà utilisée.
final class EmailAlreadyTakenException implements Exception {
  const EmailAlreadyTakenException();
}

/// Levée quand le lien de réinitialisation est inconnu, expiré ou déjà utilisé.
///
/// Distincte d'une panne : il faut redemander un lien, pas réessayer.
final class InvalidResetTokenException implements Exception {
  const InvalidResetTokenException();
}

/// Levée quand le compte n'a pas de mot de passe à réinitialiser.
///
/// Un compte créé par téléphone (code SMS) se connecte sans mot de passe : le
/// lien ne peut rien remplacer.
final class PasswordNotSetException implements Exception {
  const PasswordNotSetException();
}

/// Levée quand une action requiert une session active.
final class NotAuthenticatedException implements Exception {
  const NotAuthenticatedException();
}

/// Levée quand un code SMS est refusé : mauvais code, code expiré, ou
/// nombre de tentatives dépassé côté serveur.
final class InvalidOtpException implements Exception {
  const InvalidOtpException();
}

/// Levée quand trop de codes SMS ont été demandés pour un numéro, ou que le
/// numéro est temporairement bloqué par le serveur.
///
/// [retryAfterSeconds] permet à l'écran de lancer un décompte au lieu de
/// laisser l'utilisateur réessayer immédiatement dans le vide.
final class PhoneRateLimitedException implements Exception {
  const PhoneRateLimitedException({this.retryAfterSeconds});

  final int? retryAfterSeconds;
}
