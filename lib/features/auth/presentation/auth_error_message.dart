import 'package:tonde/core/errors/app_exception.dart';
import 'package:tonde/features/auth/domain/auth_service.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Message affichable pour un échec d'authentification.
///
/// Les deux écrans concernés affichaient auparavant un message unique
/// (« identifiants incorrects ») pour TOUTE erreur : un serveur injoignable, un
/// compte désactivé et un mot de passe faux se ressemblaient. L'utilisateur
/// changeait alors son mot de passe pour rien, ou réessayait indéfiniment une
/// connexion impossible.
///
/// Le message du serveur n'est utilisé qu'en dernier recours : le backend
/// répond en français, l'application parle trois langues.
String authErrorMessage(AppLocalizations l10n, Object? error) {
  return switch (error) {
    null => '',
    InvalidCredentialsException() => l10n.invalidCredentials,
    AccountDisabledException() => l10n.accountDisabled,
    AccountLockedException() => l10n.accountLocked,
    EmailAlreadyTakenException() => l10n.emailTaken,
    InvalidOtpException() => l10n.otpInvalid,
    NetworkException() || RequestTimeoutException() => l10n.networkError,
    // Panne serveur (500 / SERVER_ERROR) : le message brut du backend est en
    // français et technique. On le remplace par un libellé localisé, jamais
    // par la phrase française recopiée au milieu d'une interface anglaise.
    ApiException(:final statusCode, :final code)
        when statusCode >= 500 || code == 'SERVER_ERROR' =>
      l10n.authServerError,
    // Erreur métier 4xx (validation serveur : mot de passe trop court, nom
    // trop bref…) : le message porte la contrainte exacte, on le conserve.
    ApiException(:final statusCode, :final serverMessage?)
        when statusCode >= 400 && statusCode < 500 =>
      serverMessage,
    ApiException() => l10n.authErrorGeneric,
    _ => l10n.authErrorGeneric,
  };
}
