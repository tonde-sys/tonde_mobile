import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Ce qu'un appui sur une notification demande d'ouvrir.
///
/// Le payload ne transporte que l'identifiant du ticket et le type d'événement :
/// c'est le strict nécessaire pour retrouver le bon écran, et rien qui
/// identifie la personne (voir `fcm_gateway.build_message` côté serveur).
@immutable
final class PushTap {
  const PushTap({this.ticketId = '', this.type, this.bookingId});

  final String ticketId;
  final String? type;

  /// Renseigné quand le push concerne un rendez-vous plutôt qu'un ticket.
  final String? bookingId;

  bool get isSlotAvailable => type == 'slot_available';

  bool get isBookingEvent =>
      bookingId != null ||
      isSlotAvailable ||
      (ticketId.isEmpty && (type?.startsWith('booking') ?? false));

  /// Lit un payload FCM. Retourne null si le message ne désigne ni un ticket
  /// ni un rendez-vous / créneau (un appui sans cible ne doit pas ouvrir un
  /// écran au hasard).
  static PushTap? fromData(Map<String, dynamic> data) {
    final ticketId = data['ticket_id'];
    final type = data['type'] is String ? data['type'] as String : null;
    final bookingId =
        data['booking_id'] is String &&
            (data['booking_id'] as String).isNotEmpty
        ? data['booking_id'] as String
        : null;
    if (ticketId is String && ticketId.isNotEmpty) {
      return PushTap(ticketId: ticketId, type: type);
    }
    if (type == 'slot_available' ||
        bookingId != null ||
        (type != null && type.startsWith('booking'))) {
      return PushTap(ticketId: '', type: type, bookingId: bookingId);
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is PushTap &&
      other.ticketId == ticketId &&
      other.type == type &&
      other.bookingId == bookingId;

  @override
  int get hashCode => Object.hash(ticketId, type, bookingId);

  @override
  String toString() => 'PushTap($ticketId, $type, $bookingId)';
}

/// Accès aux notifications push de la plateforme.
///
/// L'interface existe pour que le reste de l'application — enregistrement du
/// jeton, navigation à l'appui — soit testable sans Firebase ni appareil. Les
/// tests et les aperçus reçoivent [NoopPushService] ; `main()` branche
/// l'implémentation réelle.
abstract interface class PushService {
  /// Prépare le service.
  ///
  /// Retourne `false` quand la configuration Firebase manque — par exemple un
  /// build sans `google-services.json`. Ce n'est pas une erreur : l'application
  /// démarre sans push, ce qui vaut mieux qu'un écran blanc.
  Future<bool> initialize();

  /// Jeton de l'appareil, ou null si les push ne sont pas disponibles.
  Future<String?> token();

  /// Nouveaux jetons émis par la plateforme (réinstallation, restauration).
  Stream<String?> get tokenRefreshes;

  /// Invalide le jeton courant.
  ///
  /// Appelé à la déconnexion : sans cela, l'appareil continuerait à recevoir
  /// les appels au guichet du compte qui vient de se déconnecter.
  Future<void> deleteToken();

  /// Appuis sur une notification alors que l'application tournait déjà.
  Stream<PushTap> get taps;

  /// Appui qui a lancé l'application (elle était terminée).
  Future<PushTap?> initialTap();
}

/// Implémentation inerte : aucune initialisation, aucun jeton, aucun appui.
///
/// C'est la valeur par défaut des providers, donc celle que voient les tests et
/// les aperçus. Elle évite d'avoir à simuler une plateforme mobile.
final class NoopPushService implements PushService {
  const NoopPushService();

  @override
  Future<bool> initialize() async => false;

  @override
  Future<String?> token() async => null;

  @override
  Stream<String?> get tokenRefreshes => const Stream<String?>.empty();

  @override
  Future<void> deleteToken() async {}

  @override
  Stream<PushTap> get taps => const Stream<PushTap>.empty();

  @override
  Future<PushTap?> initialTap() async => null;
}

/// Handler de fond exigé par FlutterFire.
///
/// Il doit être une fonction de premier niveau et porter `vm:entry-point`,
/// sinon il n'est pas compilé dans l'isolate que le système réveille.
///
/// Le backend envoie toujours un bloc `notification` : c'est Android qui
/// affiche la bannière, avec l'icône et le canal qu'il désigne. Ce handler
/// n'affiche donc rien lui-même — le faire produirait une seconde
/// notification pour le même événement.
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp();
  }
}

/// Implémentation réelle, adossée à Firebase Cloud Messaging.
final class FirebasePushService implements PushService {
  FirebasePushService({FirebaseMessaging? messaging}) : _injected = messaging;

  final FirebaseMessaging? _injected;

  /// Résolu à la première utilisation, jamais à la construction.
  ///
  /// `main()` crée ce service avant `runApp` : rien de ce qui touche à
  /// Firebase ne doit pouvoir retarder la première image, ni échouer parce que
  /// le SDK natif n'est pas encore prêt.
  late final FirebaseMessaging _messaging =
      _injected ?? FirebaseMessaging.instance;

  /// Plafond d'initialisation du SDK natif.
  ///
  /// Ne protège pas d'un blocage du thread natif Android — aucun minuteur Dart
  /// ne le peut, puisque Flutter partage ce thread avec la boucle d'événements.
  /// En revanche, une initialisation seulement lente ne retient plus `token()`
  /// indéfiniment.
  static const Duration initializationBudget = Duration(seconds: 10);

  /// Initialisation en cours ou terminée.
  ///
  /// `main()` la lance sans toujours l'attendre (le SDK natif peut dépasser la
  /// seconde sur un téléphone lent). Tout ce qui a besoin de Firebase s'y
  /// raccroche, plutôt que de supposer que l'initialisation a déjà eu lieu :
  /// c'est ce qui évite qu'un jeton soit silencieusement abandonné.
  Future<bool>? _initialization;

  bool _ready = false;

  /// Vrai une fois Firebase initialisé et le handler de fond enregistré.
  bool get isReady => _ready;

  @override
  Future<bool> initialize() => _initialization ??= _initialize();

  /// Une seule tentative par lancement.
  ///
  /// Un échec ici vient d'une configuration absente ou d'un Play Services
  /// manquant, pas d'une panne passagère : réessayer en boucle ne changerait
  /// rien et retarderait chaque appel.
  Future<bool> _initialize() async {
    if (_ready) {
      return true;
    }
    final watch = Stopwatch()..start();
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp().timeout(initializationBudget);
      }

      // iOS n'a pas d'équivalent au POST_NOTIFICATIONS d'Android : la demande
      // d'autorisation passe par Firebase. Sur Android c'est déjà
      // LocalNotificationService qui la porte, au moment de la première prise
      // de ticket — redemander ici ouvrirait un second dialogue.
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
        // Premier plan : pas de bannière, l'écran de suivi est déjà à l'écran
        // et se met à jour par le WebSocket. Le son viendra de l'application
        // (L3), pas du système, pour n'être joué qu'une fois.
        await _messaging.setForegroundNotificationPresentationOptions(
          alert: false,
          badge: true,
          sound: false,
        );
      }

      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
      _ready = true;
      // Trace conservée en release : c'est la seule façon de savoir, sur le
      // téléphone d'un utilisateur, si l'initialisation Firebase a abouti ou
      // si elle est restée en chemin. Une ligne, une fois par lancement.
      debugPrint('TONDE_PUSH ready=true in ${watch.elapsedMilliseconds}ms');
      return true;
    } on Object catch (error, stackTrace) {
      // Configuration absente, Play Services manquant, autorisation refusée :
      // l'application continue sans push. L'erreur est remontée plutôt que
      // masquée, mais elle ne doit pas s'échapper : `initialize()` est aussi
      // appelé depuis des `unawaited`, où elle deviendrait une exception non
      // gérée qui fait tomber la zone.
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'tonde',
          context: ErrorDescription('initialisation des notifications push'),
        ),
      );
      debugPrint(
        'TONDE_PUSH ready=false in ${watch.elapsedMilliseconds}ms ($error)',
      );
      return false;
    }
  }

  @override
  Future<String?> token() async {
    // Attendre l'initialisation plutôt que renvoyer null : un jeton manquant
    // ici ne serait jamais redemandé, et l'appareil resterait muet jusqu'au
    // prochain démarrage.
    if (!await initialize()) {
      return null;
    }
    try {
      // `getToken()` est déprécié au profit de `register()` / `onRegistered`,
      // qui renvoie un Firebase Installation ID (FID). Le backend envoie
      // aujourd'hui `{token: <jeton>}` à l'API FCM v1, et le FID n'y est pas
      // encore équivalent de façon documentée. On garde donc le jeton tant que
      // l'envoi n'a pas été basculé et vérifié : la migration ne touchera que
      // cette classe.
      // ignore: deprecated_member_use
      return await _messaging.getToken();
    } on Object {
      // Pas de Google Play Services, ou jeton refusé : pas de push, pas d'échec.
      return null;
    }
  }

  @override
  Stream<String?> get tokenRefreshes async* {
    if (!await initialize()) {
      return;
    }
    // ignore: deprecated_member_use
    yield* _messaging.onTokenRefresh;
  }

  @override
  Future<void> deleteToken() async {
    // Volontairement pas d'`await initialize()` : la déconnexion ne doit pas
    // attendre le SDK natif. Le serveur a déjà oublié cet appareil (il reçoit
    // `device_token`), et un jeton local orphelin ne joint plus aucun compte.
    if (!_ready) {
      return;
    }
    try {
      // ignore: deprecated_member_use
      await _messaging.deleteToken();
    } on Object {
      // Le serveur a déjà oublié le jeton ; l'échec local est sans conséquence.
    }
  }

  @override
  Stream<PushTap> get taps async* {
    // Un flux qui attend l'initialisation plutôt qu'un flux vide : sinon un
    // abonnement pris avant que Firebase soit prêt resterait muet pour toute
    // la session, et un appui sur une notification n'ouvrirait rien.
    if (!await initialize()) {
      return;
    }
    yield* FirebaseMessaging.onMessageOpenedApp
        .map((message) => PushTap.fromData(message.data))
        .where((tap) => tap != null)
        .cast<PushTap>();
  }

  @override
  Future<PushTap?> initialTap() async {
    if (!await initialize()) {
      return null;
    }
    try {
      final message = await _messaging.getInitialMessage();
      if (message == null) {
        return null;
      }
      return PushTap.fromData(message.data);
    } on Object {
      return null;
    }
  }
}
