import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Index de l'onglet actif du `DashboardShell` (0 Accueil, 1 Tickets, 2 RDV,
/// 3 Assistance, 4 Plus).
///
/// Exposé hors du widget pour permettre à une notification push ou de la cloche
/// d'ouvrir directement l'onglet Rendez-vous depuis n'importe quel écran.
final dashboardTabProvider = NotifierProvider<DashboardTabNotifier, int>(
  DashboardTabNotifier.new,
);

class DashboardTabNotifier extends Notifier<int> {
  static const int home = 0;
  static const int tickets = 1;
  static const int rendezvous = 2;
  static const int assistance = 3;
  static const int more = 4;

  @override
  int build() => 0;

  void select(int index) {
    if (index >= 0 && index <= 4) {
      state = index;
    }
  }
}
