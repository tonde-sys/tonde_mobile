import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/features/organizations/presentation/controllers/organizations_controller.dart';
import 'package:tonde/features/tickets/presentation/controllers/home_widget_driver.dart';
import 'package:tonde/features/tickets/presentation/controllers/ticket_controller.dart';
import 'package:tonde/features/tracking/presentation/controllers/queue_tracking_controller.dart';

/// Remet la plateforme d'accord avec le serveur au retour au premier plan.
///
/// Pendant que l'application dort, le monde continue : le guichet appelle,
/// le ticket expire, une agence ouvre, un autre appareil du même compte
/// reprend le ticket. Le WebSocket, lui, est mort — Android ferme les
/// connexions d'une application en arrière-plan. Sans cette relecture, le
/// client retrouvait un écran figé sur l'état d'il y a vingt minutes :
///
///   - un ticket affiché « en attente » alors qu'il a été appelé, donc un
///     client qui ne se présente pas et perd sa place ;
///   - un ticket affiché actif alors qu'il a été clôturé, donc l'impossibilité
///     apparente d'en reprendre un — et la conviction qu'un doublon existe ;
///   - une agence affichée fermée alors qu'elle vient d'ouvrir.
///
/// Le rafraîchissement est volontairement large : trois lectures, toutes
/// mises en cache côté serveur, et il ne se produit qu'au retour au premier
/// plan — jamais en boucle.
final lifecycleRefreshProvider = Provider<void>((ref) {
  final observer = _ForegroundRefresher(ref);
  WidgetsBinding.instance.addObserver(observer);
  ref.onDispose(() => WidgetsBinding.instance.removeObserver(observer));
});

class _ForegroundRefresher with WidgetsBindingObserver {
  _ForegroundRefresher(this._ref);

  final Ref _ref;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      return;
    }
    // Le ticket d'abord : c'est lui qui décide de ce que le client peut faire.
    _ref.invalidate(activeTicketProvider);
    // Puis le flux temps réel : le socket a été coupé par le système pendant
    // la veille, et il ne se rouvrira pas tout seul. L'invalider rouvre une
    // connexion propre, avec un snapshot complet à la clé.
    _ref.invalidate(queueTrackingProvider);
    // Enfin les listes : horaires d'ouverture, services et files ont pu changer.
    _ref.invalidate(organizationsProvider);
    _ref.invalidate(agenciesProvider);
    _ref.invalidate(servicesProvider);
    // Le widget a pu être posé ou retiré depuis le lanceur pendant que
    // l'application dormait. Sans cette relecture, l'entrée « Plus » et la
    // carte d'invitation resteraient sur leur réponse du démarrage.
    _ref.invalidate(homeWidgetPlacedProvider);
  }
}
