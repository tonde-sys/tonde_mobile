import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Horloge du parcours de réservation (RDV & créneaux).
///
/// Le parcours se repère dans le temps : jour courant, mois affiché par le
/// calendrier, « aujourd'hui » / « demain » sous le champ de date. Lire
/// `DateTime.now()` directement dans les écrans rendrait ces libellés — et
/// donc les captures — dépendants de la date d'exécution. L'horloge est donc
/// injectée : l'application utilise le temps réel, les tests et les captures
/// la figent.
final rdvClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);
