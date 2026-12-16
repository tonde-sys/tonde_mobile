import 'package:flutter/material.dart';

/// Palette de marque TONDE.
///
/// Un bleu franc et un seul : la marque se reconnaît à sa couleur, pas à une
/// multitude de teintes. Les neutres reprennent l'échelle de gris des
/// interfaces iOS (fond groupé, étiquettes secondaires, séparateurs) — c'est
/// elle qui donne la sensation de calme et de netteté recherchée.
abstract final class AppColors {
  /// Bleu de marque, en clair.
  static const Color primary = Color(0xFF2563EB);

  /// Bleu de marque en sombre : plus lumineux, pour garder le contraste sur
  /// fond noir sans virer au pastel.
  static const Color primaryDark = Color(0xFF3B82F6);

  /// Bout sombre des dégradés de marque (bannière, connexion).
  static const Color primaryDeep = Color(0xFF1E3A8A);

  /// Ancienne teinte secondaire (bleu ardoise), gardée pour compatibilité.
  static const Color secondary = Color(0xFF1E293B);

  // — Neutres clairs —
  static const Color lightBackground = Color(0xFFF2F2F7);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightFill = Color(0xFFE9E9EF);
  static const Color lightLabel = Color(0xFF111114);
  static const Color lightSecondaryLabel = Color(0xFF6C6C72);
  static const Color lightSeparator = Color(0xFFE3E3E8);
  static const Color lightOutline = Color(0xFFC7C7CC);

  // — Neutres sombres —
  // Fond profond mais pas pur noir : un noir légèrement teinté évite le
  // contraste trop brutal et garde un rendu soutenu. Les labels sont assez
  // clairs pour une lisibilité parfaite sur les deux thèmes.
  static const Color darkBackground = Color(0xFF0E0E12);
  static const Color darkCard = Color(0xFF17171B);
  static const Color darkElevated = Color(0xFF1E1E23);
  static const Color darkFill = Color(0xFF26262C);
  static const Color darkLabel = Color(0xFFF2F2F5);
  static const Color darkSecondaryLabel = Color(0xFFA6A6AE);
  static const Color darkSeparator = Color(0xFF2A2A30);
  static const Color darkOutline = Color(0xFF3A3A42);
}
