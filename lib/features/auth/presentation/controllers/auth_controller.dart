import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/features/auth/data/auth_service_provider.dart';
import 'package:tonde/features/auth/domain/user.dart';
import 'package:tonde/features/auth/presentation/auth_features.dart';
import 'package:tonde/features/notifications/data/push_registrar.dart';

/// Utilisateur connecté (null si personne n'est connecté).
final authControllerProvider = AsyncNotifierProvider<AuthNotifier, User?>(
  AuthNotifier.new,
);

class AuthNotifier extends AsyncNotifier<User?> {
  @override
  Future<User?> build() {
    return ref.watch(authServiceProvider).currentUser();
  }

  /// Utilisateur en attente de vérification d'adresse e-mail.
  ///
  /// Quand la vérification est activée, l'inscription ouvre la session côté
  /// serveur mais l'application ne la considère comme établie qu'après
  /// confirmation de l'adresse : sans cela le routeur renverrait l'utilisateur
  /// à l'accueil dès l'inscription, et l'écran de vérification serait
  /// contourné.
  User? _pendingVerificationUser;

  Future<void> login({required String email, required String password}) async {
    if (state.isLoading) {
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () =>
          ref.read(authServiceProvider).login(email: email, password: password),
    );
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (state.isLoading) {
      return;
    }
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () => ref
          .read(authServiceProvider)
          .register(name: name, email: email, password: password),
    );
    if (result.hasError) {
      state = AsyncError(
        result.error!,
        result.stackTrace ?? StackTrace.current,
      );
      return;
    }
    final user = result.value!;
    if (ref.read(authFeaturesProvider).emailVerification) {
      // Vérification requise : la session reste fermée dans l'application
      // jusqu'à la confirmation. Le serveur a déjà ouvert la session ; elle
      // est conservée en attente.
      _pendingVerificationUser = user;
      state = const AsyncData(null);
    } else {
      state = AsyncData(user);
    }
  }

  /// Efface une erreur d'authentification affichée sans fermer une éventuelle
  /// session valide.
  ///
  /// Appelé à l'ouverture d'un écran d'authentification, au passage de la
  /// connexion à l'inscription (et inversement) et lorsqu'une validation
  /// locale échoue : une ancienne erreur 500 ne doit jamais rester collée sur
  /// un formulaire différent ou vierge.
  void clearError() {
    if (!ref.mounted || !state.hasError) return;
    state = AsyncData(state.value);
  }

  /// Conserve la session ouverte après la vérification de l'adresse.
  ///
  /// Le routeur observe la bascule « non authentifié → authentifié » et rammène
  /// l'utilisateur à l'accueil.
  Future<void> completeVerification() async {
    final user = _pendingVerificationUser;
    if (user == null) {
      return;
    }
    _pendingVerificationUser = null;
    state = AsyncData(user);
  }

  /// Adresse en attente de vérification, ou null.
  String? get pendingVerificationEmail => _pendingVerificationUser?.email;

  /// Connecte l'utilisateur avec un code SMS (`POST /auth/verify-otp`).
  ///
  /// L'état du contrôleur suit la même voie qu'une connexion par e-mail : les
  /// écrans qui observent la session voient la session s'ouvrir, sans
  /// distinction sur le mode d'authentification.
  Future<void> phoneSignIn({required String phone, required String otp}) async {
    if (state.isLoading) {
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () =>
          ref.read(authServiceProvider).verifyPhoneOtp(phone: phone, otp: otp),
    );
  }

  /// Met à jour les informations du profil de l'utilisateur connecté.
  ///
  /// Ne renvoie pas d'erreur si le statut courant est en chargement : la
  /// mise à jour est une opération explicite, pas un simple reflet d'état.
  Future<void> updateProfile({
    String? name,
    String? email,
    String? phone,
    String? role,
    String? organization,
  }) async {
    final current = state.value;
    if (current == null) {
      return;
    }
    final updated = await AsyncValue.guard(
      () => ref
          .read(authServiceProvider)
          .updateProfile(
            name: name,
            email: email,
            phone: phone,
            role: role,
            organization: organization,
          ),
    );
    if (updated.hasError) {
      state = AsyncError(
        updated.error!,
        updated.stackTrace ?? StackTrace.current,
      );
      return;
    }
    state = AsyncData(updated.value);
  }

  Future<void> logout() async {
    // Le jeton push est coupé AVANT la fermeture de session : l'endpoint
    // d'enregistrement exige un accès valide. Sans cet ordre, l'appareil
    // garderait le jeton du compte déconnecté et continuerait à recevoir ses
    // appels au guichet — visible par le prochain utilisateur du téléphone.
    await ref.read(pushRegistrarProvider).unregister();
    await ref.read(authServiceProvider).logout();
    state = const AsyncData(null);
  }

  /// Suppression définitive du compte, après confirmation dans l'interface.
  ///
  /// Ordre inverse de la déconnexion, volontairement : la suppression peut
  /// être refusée (mot de passe erroné, réseau coupé). Couper le push avant
  /// laisserait alors un compte toujours ouvert qui ne sonne plus quand le
  /// guichet appelle. Le serveur retire lui-même les appareils du compte
  /// dans la même transaction ; il ne reste ensuite qu'à oublier le jeton
  /// local (l'appel serveur de `unregister` échoue sans bruit).
  Future<void> deleteAccount({required String password}) async {
    await ref
        .read(authServiceProvider)
        .deleteAccount(confirmation: 'SUPPRIMER', password: password);
    await ref.read(pushRegistrarProvider).unregister();
    state = const AsyncData(null);
  }
}

/// Adresse en attente de vérification d'e-mail.
///
/// Suivie séparément de la session : pendant la vérification, la session est
/// techniquement ouverte côté serveur mais l'application ne l'a pas encore
/// adoptée, donc l'état de session reste « personne ».
final pendingVerificationProvider = Provider<String?>((ref) {
  ref.watch(authControllerProvider);
  return ref.read(authControllerProvider.notifier).pendingVerificationEmail;
});
