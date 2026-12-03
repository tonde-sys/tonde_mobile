import 'dart:typed_data';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:tonde/features/notifications/domain/entities/tonde_notification.dart';
import 'package:tonde/features/notifications/domain/notification_service.dart';

/// Notifications système (bannière, tiroir, son) via Android.
///
/// Deux canaux seulement, parce qu'ils n'ont pas le même poids pour
/// l'utilisateur : le suivi de file peut attendre, l'appel au guichet non.
/// Android laisse ensuite le client couper l'un sans perdre l'autre.
final class LocalNotificationService implements NotificationService {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// Canaux versionnés : Android fige les réglages d'un canal à sa création.
  ///
  /// Les canaux `tonde_queue_progress` / `tonde_queue_urgent` de la v1 ont été
  /// créés sans sonnerie personnalisée ni motif de vibration ; les modifier sur
  /// place est impossible, et un appareil déjà installé les garderait à vie.
  /// Changer d'identifiant est le seul moyen d'appliquer les nouveaux réglages
  /// sans désinstaller l'application. Le suffixe doit rester aligné avec
  /// `fcm_gateway.CHANNEL_URGENT` côté backend.
  static const String progressChannelId = 'tonde_queue_progress_v2';
  static const String urgentChannelId = 'tonde_queue_urgent_v2';

  /// Sonnerie d'appel, livrée en ressource native (`res/raw/ticket_called.mp3`).
  ///
  /// Un canal de notification ne sait pas lire un asset Flutter : il lui faut
  /// un fichier du paquet Android. C'est ce qui permet à la sonnerie de retentir
  /// écran verrouillé, application fermée — cas où aucun code Dart ne tourne.
  static const String urgentSound = 'ticket_called';

  /// Trois impulsions longues : reconnaissable en poche, distinct d'une
  /// notification ordinaire. Doit rester identique au motif de `MainActivity`.
  static final Int64List urgentVibrationPattern = Int64List.fromList(
    <int>[0, 400, 220, 400, 220, 400],
  );

  /// Petite icône de la barre d'état.
  ///
  /// Android n'affiche que le canal alpha de cette icône : elle est donc
  /// dérivée du tracé du logo TONDE (le chemin et ses trois nœuds), pas de
  /// l'icône de lancement — cette dernière, colorée, serait rendue en aplat
  /// blanc, c'est-à-dire un carré.
  ///
  /// Le nom doit rester identique à `fcm_gateway.SMALL_ICON` côté backend :
  /// c'est le serveur qui désigne l'icône des push reçus application fermée.
  static const String smallIcon = 'ic_stat_tonde';

  /// Grande icône, affichée dans la notification dépliée : le logo complet,
  /// en couleur.
  static const String largeIcon = 'tonde_logo';

  final FlutterLocalNotificationsPlugin _plugin;

  /// Initialisation en cours ou terminée, `null` tant qu'aucune n'a abouti.
  Future<void>? _initialization;

  bool _permissionGranted = false;
  int _nextId = 1000;

  /// Prépare les canaux, une seule fois.
  ///
  /// L'échec reste **réessayable** : l'initialisation est lancée en tâche de
  /// fond au démarrage, et un échec à cet instant ne doit pas condamner les
  /// notifications de toute la session. La marquer comme faite avant d'avoir
  /// réussi rendait la panne définitive et silencieuse.
  @override
  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(smallIcon),
        ),
      );

      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.createNotificationChannel(
        AndroidNotificationChannel(
          progressChannelId,
          'Suivi de la file',
          description:
              'Confirmation du ticket, progression et fin de votre passage.',
          importance: Importance.defaultImportance,
          // Le suivi ne sonne pas : un rappel de position qui interrompt une
          // conversation est une gêne, pas un service. Seul l'appel au guichet
          // justifie de sortir le client de ce qu'il fait.
          playSound: false,
          enableVibration: false,
        ),
      );
      await android?.createNotificationChannel(
        AndroidNotificationChannel(
          urgentChannelId,
          'Appel au guichet',
          description:
              'Votre tour, appel au guichet et rappel de présentation.',
          importance: Importance.max,
          playSound: true,
          sound: const RawResourceAndroidNotificationSound(urgentSound),
          enableVibration: true,
          vibrationPattern: urgentVibrationPattern,
          // `notification` et non `alarm` : la sonnerie reste soumise au mode
          // silencieux, choix produit assumé. En mode vibreur, c'est la
          // vibration du canal qui prévient — elle, fonctionne.
          audioAttributesUsage: AudioAttributesUsage.notification,
        ),
      );
    } on Object {
      // La prochaine demande retentera : on oublie la tentative.
      _initialization = null;
      rethrow;
    }
  }

  @override
  Future<bool> requestPermission() async {
    try {
      await initialize();
    } on Object {
      // Sans canaux, demander l'autorisation n'aurait aucun effet : mieux vaut
      // répondre franchement que laisser l'appelant croire que c'est réglé.
      return false;
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    // Android 13+ demande une autorisation explicite ; en dessous, la méthode
    // renvoie true sans rien afficher.
    final granted = await android?.requestNotificationsPermission() ?? true;
    _permissionGranted = granted;
    return granted;
  }

  @override
  Future<void> show(TondeNotification notification) async {
    try {
      await initialize();
    } on Object {
      // Sans canaux, il n'y a rien à afficher — et une alerte manquée ne doit
      // jamais interrompre le suivi de la file, qui reste la source de vérité
      // à l'écran.
      return;
    }
    if (!_permissionGranted) {
      // Sans autorisation, `show` échouerait silencieusement : on évite un
      // aller-retour inutile vers le système.
      final granted = await requestPermission();
      if (!granted) {
        return;
      }
    }

    await _plugin.show(
      id: _nextId++,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          notification.urgent ? urgentChannelId : progressChannelId,
          notification.urgent ? 'Appel au guichet' : 'Suivi de la file',
          channelDescription: 'Notifications de votre file d’attente TONDE.',
          icon: smallIcon,
          largeIcon: const DrawableResourceAndroidBitmap(largeIcon),
          importance: notification.urgent
              ? Importance.max
              : Importance.defaultImportance,
          priority: notification.urgent
              ? Priority.high
              : Priority.defaultPriority,
          // L'appel doit être lisible sans déverrouiller : le numéro de ticket
          // et le guichet ne sont pas des données sensibles, et un client qui
          // doit déverrouiller pour lire son numéro rate son tour.
          visibility: NotificationVisibility.public,
          // Sonnerie et vibration portées par la notification elle-même : quand
          // l'application est ouverte, `CallAlertController` les produit ; quand
          // elle ne l'est pas, c'est le système qui s'en charge, et il ne lit
          // que ces champs.
          playSound: notification.urgent,
          sound: notification.urgent
              ? const RawResourceAndroidNotificationSound(urgentSound)
              : null,
          enableVibration: notification.urgent,
          vibrationPattern: notification.urgent ? urgentVibrationPattern : null,
          audioAttributesUsage: AudioAttributesUsage.notification,
          // Le numéro de ticket reste visible dans le tiroir : c'est le seul
          // repère utile quand plusieurs notifications se suivent.
          styleInformation: BigTextStyleInformation(notification.body),
        ),
      ),
      payload: notification.ticketNumber,
    );
  }
}
