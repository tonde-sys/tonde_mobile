import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/core/network/dio_provider.dart';
import 'package:tonde/features/organizations/presentation/controllers/organizations_controller.dart';
import 'package:tonde/features/tickets/presentation/controllers/home_widget_driver.dart';
import 'package:tonde/features/tickets/presentation/controllers/ticket_controller.dart';
import 'package:tonde/features/tracking/presentation/controllers/queue_tracking_controller.dart';

import 'connectivity_provider.dart';

/// Une sonde qui dépasse ce délai est considérée comme un échec.
final backgroundProbeTimeoutProvider = Provider<Duration>((ref) {
  return const Duration(seconds: 4);
});

typedef BackendProbe = Future<bool> Function({required Duration timeout});

/// Injectable pour les tests : la reconnexion doit pouvoir être simulée sans
/// ouvrir de socket ni dépendre d'un serveur réel.
final backendProbeProvider = Provider<BackendProbe>((ref) {
  final client = ref.watch(apiClientProvider);
  return ({required Duration timeout}) =>
      client.isBackendReachable(timeout: timeout);
});

/// Dernière sonde réussie. Exposé pour le diagnostique et les tests.
final backendReachableProvider =
    NotifierProvider<BackendReachableNotifier, bool>(
      BackendReachableNotifier.new,
    );

class BackendReachableNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

/// Dernier rafraîchissement déclenché par une reconnexion.
final lastBackgroundRefreshProvider =
    NotifierProvider<LastBackgroundRefreshNotifier, DateTime?>(
      LastBackgroundRefreshNotifier.new,
    );

class LastBackgroundRefreshNotifier extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;

  void mark() => state = DateTime.now();
}

/// Relit l'état serveur qui a pu changer pendant la coupure.
///
/// L'ordre importe : le ticket d'abord, parce que c'est lui qui décide des
/// actions possibles ; le flux temps réel ensuite, parce que le socket est
/// mort pendant la veille ; les listes enfin, parce que horaires et files ont
/// pu changer. `TicketNotifier.build()` rejoue lui-même un ticket en attente
/// de synchronisation dès que le réseau est revenu.
void refreshServerState(Ref ref) {
  ref.invalidate(activeTicketProvider);
  ref.invalidate(queueTrackingProvider);
  ref.invalidate(organizationsProvider);
  ref.invalidate(agenciesProvider);
  ref.invalidate(servicesProvider);
  ref.invalidate(homeWidgetPlacedProvider);
  ref.read(lastBackgroundRefreshProvider.notifier).mark();
}

/// Rafraîchissement automatique au retour de connexion.
///
/// `connectivity_plus` annonce un changement de réseau, pas la disponibilité
/// d'internet : un téléphone peut être « connecté » à un WiFi sans route vers
/// le backend. La sonde `/health` est donc la seule preuve acceptée. Tant
/// qu'elle échoue, on attend la prochaine notification de réseau ou le retour
/// au premier plan ; dès qu'elle réussit, on relit tout l'état serveur, même
/// si l'application est en arrière-plan.
///
/// Aucun timer périodique n'est utilisé ici : les tests de widgets exigent
/// qu'aucun minuteur ne survive à la destruction de l'arbre, et surtout un
/// timer qui sonde en boucle réveillerait le backend pour rien. Les signaux
/// réels suffisent — `connectivity_plus` émet aussi quand l'application est
/// en arrière-plan tant que le processus est vivant.
///
/// Un `WidgetsBindingObserver` couvre le cas où le réseau est revenu pendant
/// que l'application dormait : au retour au premier plan, une sonde est
/// faite et un rafraîchissement est déclenché si le serveur répond.
final backgroundRefreshControllerProvider =
    Provider<BackgroundRefreshController>((ref) {
      final controller = BackgroundRefreshController(ref);
      ref.onDispose(controller.dispose);
      return controller;
    });

final backgroundRefreshProvider = Provider<void>((ref) {
  ref.watch(backgroundRefreshControllerProvider).start();
});

class BackgroundRefreshController with WidgetsBindingObserver {
  BackgroundRefreshController(this._ref);

  final Ref _ref;

  Future<void>? _inFlight;
  bool _started = false;
  bool _wasReachable = false;
  bool _wasBackgrounded = false;

  void start() {
    if (_started) {
      return;
    }
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    _ref.listen(connectivityProvider, (previous, next) {
      if (next.value == null) {
        return;
      }
      // Première mesure : on note l'état sans sonder. Un démarrage avec un
      // réseau déjà là n'a rien à rattraper, et sonder ici ferait échouer les
      // tests de widgets sans backend.
      if (previous == null || previous.value == null) {
        _wasReachable = hasConnection(next.value!);
        return;
      }
      unawaited(check());
    });
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _wasBackgrounded = true;
      return;
    }
    if (state == AppLifecycleState.resumed && _wasBackgrounded) {
      _wasBackgrounded = false;
      // Le réseau est peut-être revenu sans changement d'interface pendant la
      // veille. On sonde, et on ne rafraîchit que si le serveur répond.
      unawaited(check());
    }
  }

  /// Sonde courante, sans doublon si un changement réseau et le retour au
  /// premier plan tombent en même temps.
  Future<void> check() {
    final inFlight = _inFlight;
    if (inFlight != null) {
      return inFlight;
    }
    final future = _check();
    _inFlight = future;
    return future.whenComplete(() {
      _inFlight = null;
    });
  }

  Future<void> _check() async {
    if (!_ref.mounted) {
      return;
    }
    final results = _ref.read(connectivityProvider).value;
    if (results != null && !hasConnection(results)) {
      _wasReachable = false;
      if (_ref.mounted) {
        _ref.read(backendReachableProvider.notifier).set(false);
      }
      return;
    }

    final reachable = await _ref.read(backendProbeProvider)(
      timeout: _ref.read(backgroundProbeTimeoutProvider),
    );
    if (!_ref.mounted) {
      return;
    }
    _ref.read(backendReachableProvider.notifier).set(reachable);

    if (!reachable) {
      _wasReachable = false;
      return;
    }

    final recovered = !_wasReachable;
    _wasReachable = true;
    if (recovered) {
      refreshServerState(_ref);
    }
  }
}
