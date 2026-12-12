import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/core/config/app_config.dart';
import 'package:tonde/core/config/app_config_provider.dart';

/// Fonctions du compte que le back-end ne propose pas encore.
///
/// Le back-end est sur Render : il n'a ni e-mail vérifié ni code SMS, donc
/// ces fonctions sont construites mais désactivées. Chaque champ correspond
/// à un repère de compilation (`TONDE_FEATURE_*`) : activer le repère rend
/// la fonction opérationnelle, sans toucher au code de l'application.
///
/// Centralisé ici pour que les écrans ne lisent pas les repères un par un :
/// un test peut écraser `appConfigProvider` et tout suit.
@immutable
final class AuthFeatures {
  const AuthFeatures({
    required this.passwordReset,
    required this.emailVerification,
    required this.phoneOtp,
  });

  /// Mot de passe oublié et réinitialisation.
  final bool passwordReset;

  /// Vérification du compte par e-mail après inscription.
  final bool emailVerification;

  /// Inscription et connexion par code SMS.
  final bool phoneOtp;

  factory AuthFeatures.fromConfig(AppConfig config) {
    return AuthFeatures(
      passwordReset: config.passwordResetEnabled,
      emailVerification: config.emailVerificationEnabled,
      phoneOtp: config.phoneOtpEnabled,
    );
  }
}

final authFeaturesProvider = Provider<AuthFeatures>((ref) {
  return AuthFeatures.fromConfig(ref.read(appConfigProvider));
});
