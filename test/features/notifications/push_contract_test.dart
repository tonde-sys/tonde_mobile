import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/features/notifications/data/local_notification_service.dart';

/// Contrat entre le mobile et le backend pour les push.
///
/// Ces trois chaînes traversent le réseau : le serveur les écrit dans le
/// message FCM, l'application doit les avoir créées. Une divergence ne casse
/// aucun test de rendu — elle fait simplement arriver l'appel du guichet dans
/// un canal de repli, sans son ni importance maximale.
void main() {
  test('les canaux et les icônes sont ceux qu’annonce le backend', () {
    // Miroir de `app/services/fcm_gateway.py` : CHANNEL_URGENT,
    // CHANNEL_PROGRESS et SMALL_ICON.
    expect(LocalNotificationService.progressChannelId, 'tonde_queue_progress_v2');
    expect(LocalNotificationService.urgentChannelId, 'tonde_queue_urgent_v2');
    expect(LocalNotificationService.smallIcon, 'ic_stat_tonde');
    // Grande icône : le logo complet, en couleur.
    expect(LocalNotificationService.largeIcon, 'tonde_logo');
  });

  test('la sonnerie d’appel est une ressource native, pas un asset', () {
    // Un canal Android ne sait pas lire un asset Flutter : la sonnerie doit
    // exister dans `res/raw/` sous ce nom exact, sinon l'appel est muet.
    expect(LocalNotificationService.urgentSound, 'ticket_called');
    // Le motif doit commencer par un délai nul (vibration immédiate), contenir
    // au moins une impulsion, et se terminer sur une vibration — une longueur
    // paire signifie « finit en vibrant », une longueur impaire « finit en
    // silence ».
    final pattern = LocalNotificationService.urgentVibrationPattern;
    expect(pattern.first, 0);
    expect(pattern.length, greaterThanOrEqualTo(4));
    expect(pattern.length.isEven, isTrue);
    expect(pattern.any((value) => value > 0), isTrue);
  });

  test('une seule entrée par ticket : même étiquette que les push', () {
    // Miroir de `fcm_gateway.build_message` : `tag = f"ticket-{ticket_id}"`,
    // et Firebase affiche un push étiqueté sous l'identifiant 0. Une alerte
    // locale du même ticket prend donc sa place au lieu de s'y ajouter.
    expect(
      LocalNotificationService.ticketTag(ticketNumber: 'A-012', ticketId: 'tk-1'),
      'ticket-tk-1',
    );
    expect(LocalNotificationService.ticketSlotId, 0);
    // Ticket pris hors ligne, pas encore d'identifiant serveur.
    expect(
      LocalNotificationService.ticketTag(ticketNumber: 'A-012'),
      'ticket-A-012',
    );
  });

  test('le canal intermédiaire ne se confond pas avec l’appel', () {
    expect(LocalNotificationService.alertChannelId, 'tonde_queue_alerts_v1');
    expect(
      LocalNotificationService.alertChannelId,
      isNot(LocalNotificationService.urgentChannelId),
    );
    expect(
      LocalNotificationService.alertVibrationPattern.length,
      lessThan(LocalNotificationService.urgentVibrationPattern.length),
    );
  });
}
