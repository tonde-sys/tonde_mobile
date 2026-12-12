import 'package:tonde/core/offline/local_cache.dart';
import 'package:tonde/features/auth/data/user_codec.dart';
import 'package:tonde/features/auth/domain/auth_service.dart';
import 'package:tonde/features/auth/domain/user.dart';

/// Service fictif de démonstration : les comptes vivent en mémoire.
///
/// Actif **uniquement** quand aucune base URL n'est fournie à la compilation
/// (`TONDE_API_BASE_URL` vide) : dès qu'elle est renseignée, c'est
/// `ApiAuthService` qui prend le relais, sans qu'aucun écran ne change.
///
/// La session est restaurée depuis le cache local quand un [LocalCache] est
/// fourni : sans cela, une application relancée sans réseau retomberait sur
/// l'écran de connexion et le ticket stocké deviendrait inaccessible.
///
/// Depuis l'alignement sur le backend, l'identifiant de connexion est l'e-mail —
/// comme côté serveur. Le compte de démonstration utilise donc l'adresse
/// réelle de Vizane plutôt qu'un « nom d'utilisateur » qui n'existe nulle part
/// en base.
final class MockAuthService implements AuthService {
  MockAuthService({
    this.latency = const Duration(milliseconds: 500),
    LocalCache? cache,
  }) : _cache = cache;

  static const String sessionKey = 'session.user';

  /// Compte de démonstration : e-mail → mot de passe.
  static const String demoEmail = 'kananijospin63@gmail.com';
  static const String demoPassword = '12345';

  /// Délai artificiel pour rendre l'authentification perceptible en démo.
  final Duration latency;

  final LocalCache? _cache;

  /// Comptes de démonstration fournis par Vizane.
  final Map<String, String> _passwords = {demoEmail: demoPassword};

  /// Profils de démonstration : e-mail (normalisé) → User complet.
  final Map<String, User> _profiles = {
    demoEmail: const User(
      id: 'demo-jospin',
      name: 'Jospin Kanani',
      email: demoEmail,
      phone: '+257 79490806',
      role: 'Client',
      organization: 'TONDE - Bujumbura',
      createdAt: '2026-01-15',
    ),
  };

  User? _current;

  Future<void> _wait() => Future<void>.delayed(latency);

  String _normalize(String email) => email.trim().toLowerCase();

  @override
  Future<User?> currentUser() async {
    await _wait();
    final current = _current;
    if (current != null) {
      return current;
    }
    final cache = _cache;
    if (cache == null) {
      return null;
    }
    final restored = userFromJson(await cache.read(sessionKey));
    _current = restored;
    return restored;
  }

  @override
  Future<User> login({
    required String email,
    required String password,
  }) async {
    await _wait();
    final key = _normalize(email);
    if (_passwords[key] != password) {
      throw const InvalidCredentialsException();
    }
    final user = _profiles[key]!;
    await _setCurrent(user);
    return user;
  }

  @override
  Future<User> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await _wait();
    final key = _normalize(email);
    if (_passwords.containsKey(key)) {
      throw const EmailAlreadyTakenException();
    }
    _passwords[key] = password;
    final now = DateTime.now().toIso8601String().split('T').first;
    final user = User(
      id: 'demo-${_profiles.length + 1}',
      name: name.trim(),
      email: key,
      createdAt: now,
    );
    _profiles[key] = user;
    await _setCurrent(user);
    return user;
  }

  @override
  Future<User> updateProfile({
    String? name,
    String? email,
    String? phone,
    String? role,
    String? organization,
  }) async {
    await _wait();
    final current = _current;
    if (current == null) {
      throw const NotAuthenticatedException();
    }
    final updated = current.copyWith(
      name: name?.trim(),
      email: email?.trim(),
      phone: phone?.trim(),
      role: role?.trim(),
      organization: organization?.trim(),
    );
    final key = updated.email;
    if (key != null) {
      _profiles[key] = updated;
    }
    await _setCurrent(updated);
    return updated;
  }

  @override
  Future<void> logout() async {
    await _wait();
    await _setCurrent(null);
  }

  /// Jeton de démonstration « reçu par e-mail ».
  ///
  /// Sans serveur, aucun e-mail ne part : la démo accepte ce jeton fixe pour
  /// montrer le parcours complet, et seulement après une demande.
  static const String demoResetToken = 'demo-reinitialisation-tonde-2026';

  /// Adresse pour laquelle un lien de démonstration a été « envoyé ».
  String? _resetRequestedFor;

  @override
  Future<void> requestPasswordReset({required String email}) async {
    await _wait();
    // Même neutralité que le serveur : on ne dit jamais si le compte existe.
    final normalized = _normalize(email);
    _resetRequestedFor = _passwords.containsKey(normalized) ? normalized : null;
  }

  @override
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    await _wait();
    final email = _resetRequestedFor;
    if (email == null || token.trim() != demoResetToken) {
      throw const InvalidResetTokenException();
    }
    _passwords[email] = newPassword;
    // Usage unique, comme côté serveur.
    _resetRequestedFor = null;
  }

  /// Code de démonstration « reçu par SMS ».
  ///
  /// Comme le serveur en développement renvoie toujours `123456`, la démo
  /// accepte ce code pour montrer le parcours complet sans passer par un
  /// vrai SMS.
  static const String demoOtp = '123456';

  /// Numéro pour lequel un code de démonstration a été « envoyé ».
  String? _otpRequestedFor;

  @override
  Future<void> requestPhoneOtp({
    required String phone,
    String? deviceId,
  }) async {
    await _wait();
    _otpRequestedFor = phone.trim();
  }

  @override
  Future<User> verifyPhoneOtp({
    required String phone,
    required String otp,
    String? deviceId,
  }) async {
    await _wait();
    if (_otpRequestedFor == null || otp.trim() != demoOtp) {
      throw const InvalidOtpException();
    }
    // Pas de mot de passe : un compte par téléphone se connecte par code.
    final digits = phone.trim().replaceAll(RegExp(r'[^0-9]'), '');
    final user = User(
      id: 'demo-phone-${_profiles.length + 1}',
      name: digits.isEmpty ? 'Client SMS' : 'Client $digits',
      email: null,
      phone: phone.trim(),
      role: 'Client',
      createdAt: DateTime.now().toIso8601String().split('T').first,
    );
    // Conserve le profil pour la suite de la session : le compte existe bien,
    // il n'a juste pas d'adresse e-mail.
    _phoneProfiles[phone.trim()] = user;
    await _setCurrent(user);
    return user;
  }

  /// Comptes par téléphone : numéro (normalisé) → profil.
  final Map<String, User> _phoneProfiles = <String, User>{};

  @override
  Future<void> deleteAccount({
    required String confirmation,
    String? password,
    String? otp,
  }) async {
    await _wait();
    await _setCurrent(null);
  }

  /// Met à jour la session en mémoire et, si un cache est disponible, la
  /// version persistée qui permet de rouvrir l'application hors ligne.
  Future<void> _setCurrent(User? user) async {
    _current = user;
    final cache = _cache;
    if (cache == null) {
      return;
    }
    await cache.write(sessionKey, user == null ? null : userToJson(user));
  }
}
