/// Échelle de rayons TONDE.
///
/// Une seule échelle, consignée dans `docs/UX-DESIGN.md` §3.3 : tout nouveau
/// rayon prend une valeur ici, jamais un chiffre en dur. L'adoption se fait
/// fichier par fichier au fil des lots — les valeurs sont identiques à celles
/// déjà en place, le changement est donc purement structurel.
abstract final class TondeRadius {
  /// Champs, éléments compacts.
  static const double sm = 10;

  /// Boutons, lignes de liste imbriquées.
  static const double md = 12;

  /// Cartes, pastilles d'état, bannières courtes.
  static const double lg = 16;

  /// Feuille ticket.
  static const double xl = 20;

  /// Bannière héro, pass de ticket.
  static const double xxl = 24;

  /// Forme de comprimé (badges, pilules).
  static const double pill = 999;
}
