import 'package:flutter/material.dart';

/// Jetons sémantiques TONDE — source unique des couleurs d'état.
///
/// Règle : aucune couleur d'état ne se recopie en dur dans `lib/features/` —
/// les widgets lisent ici. Un test (`test/app/theme/tonde_colors_test.dart`)
/// le vérifie sur tout le dossier features. Les couleurs de **marque**
/// (primary/secondary) restent dans `AppColors` : celles-ci décrivent un
/// état, pas la marque.
///
/// Les valeurs reprennent la palette du Design System TONDE déjà posée par
/// `QueueStatusBadge` (ambre / rouge / émeraude / rose / gris) — le badge
/// reste la référence, il lit désormais ces jetons au lieu de les porter.
abstract final class TondeColors {
  /// Succès / en cours : prise en charge, retour positif, flux direct.
  static const Color success = Color(0xFF1D9E75);

  /// Attente : ticket en file, mise à jour en mode secours.
  static const Color warning = Color(0xFFBA7517);

  /// Alerte : ticket appelé au guichet — l'état qui doit capturer l'œil.
  static const Color danger = Color(0xFFE24B4A);

  /// Absence : client non présenté. Rose, distinct du rouge d'appel pour
  /// ne pas confondre « on t'attend » avec « tu as manqué ton tour ».
  static const Color absent = Color(0xFFD4537E);

  /// Neutre : service terminé, message reçu — rien à signaler.
  static const Color neutral = Color(0xFF6B7280);

  /// Étoile pleine du feedback.
  static const Color star = Color(0xFFF5B301);

  // — Pairs fond/texte, lisible en clair comme en sombre —
  // La teinte dépend de la luminosité du thème : un même hex sur les deux
  // modes serait illisible (ambre sur blanc, marron sur noir).

  /// Ambre « synchronisation en attente / hors-ligne ».
  static Color pendingBackground(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xFF3A2E12)
      : const Color(0xFFFFF3D6);

  /// Texte et icône sur [pendingBackground].
  static Color pendingForeground(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xFFFFD98A)
      : const Color(0xFF7A4E00);

  /// Pastille « agence ouverte ».
  static Color openBackground(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xFF17402A)
      : const Color(0xFFE7F7EE);

  /// Texte et point sur [openBackground].
  static Color openForeground(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xFF7CE3A6)
      : const Color(0xFF11643A);

  /// Pastille « agence fermée ».
  static Color closedBackground(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xFF40201F)
      : const Color(0xFFFDECEC);

  /// Texte et point sur [closedBackground].
  static Color closedForeground(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xFFFFB4B4)
      : const Color(0xFF8A2020);

  // — Surfaces du pass ticket (coupon détachable) —
  // Le pass imite un ticket papier : les encoches de perforation sont peintes
  // de la couleur de page pour donner l'illusion d'un vrai coupon.

  /// Fond de page autour du coupon.
  static Color passBackground(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xFF000000)
      : const Color(0xFFF2F2F7);

  /// Corps du coupon.
  static Color passCard(Brightness brightness) =>
      brightness == Brightness.dark ? const Color(0xFF1C1C1E) : Colors.white;

  /// Encre (texte et icônes) sur le coupon.
  static Color passInk(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xFFF8FAFC)
      : const Color(0xFF192B55);

  /// Liseré et ligne de perforation sur le coupon.
  static Color passOutline(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xFF38383A)
      : const Color(0xFFE3E3E8);

  /// Dégradé de marque (bannière d'accueil, connexion, ticket scanné).
  ///
  /// Bleu vers bleu nuit, identique en clair et en sombre : le texte blanc y
  /// reste lisible partout, et la carte garde sa présence sur fond noir au
  /// lieu de virer au pastel.
  static const List<Color> brandGradient = [
    Color(0xFF2F6BF0),
    Color(0xFF1C3A99),
  ];

  /// Bout du dégradé d'en-tête : [primary] assombri vers le bleu nuit.
  static Color passDeepBlue(Color primary) =>
      Color.lerp(primary, const Color(0xFF0B1E5B), 0.38)!;

  /// Pastille d'état du badge de l'en-tête, posée sur le dégradé bleu :
  /// surface toujours sombre, donc indépendante du thème. L'ambre — même
  /// teinte que [pendingForeground] en sombre — dit « sync en attente ».
  static const Color passDotPending = Color(0xFFFFD98A);

  /// Vert vif du badge de l'en-tête : plus lumineux que [success] pour
  /// rester lisible sur le bleu.
  static const Color passDotLive = Color(0xFF4ADE80);
}
