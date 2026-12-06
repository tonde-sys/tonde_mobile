import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/core/connectivity/background_refresh.dart';

/// Ancien point d'entrée conservé pour ne pas casser les imports existants.
///
/// La logique de rafraîchissement au retour au premier plan a été fusionnée
/// avec la détection de retour de connexion : dans les deux cas il faut sonder
/// le backend avant de relire l'état serveur, sinon on affiche le cache local
/// comme s'il était frais. Voir [backgroundRefreshProvider].
final lifecycleRefreshProvider = Provider<void>((ref) {
  ref.watch(backgroundRefreshProvider);
});
