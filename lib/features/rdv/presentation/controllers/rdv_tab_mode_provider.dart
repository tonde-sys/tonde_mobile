import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mode de l'onglet Rendez-vous : `0` = « Mes RDV », `1` = « Créneaux ».
final rdvTabModeProvider = NotifierProvider<RdvTabModeNotifier, int>(
  RdvTabModeNotifier.new,
);

class RdvTabModeNotifier extends Notifier<int> {
  static const int myRdv = 0;
  static const int slotsExplorer = 1;

  @override
  int build() => 0;

  void select(int mode) {
    state = mode == 1 ? 1 : 0;
  }
}
