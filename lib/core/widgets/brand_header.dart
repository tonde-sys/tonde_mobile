import 'package:flutter/material.dart';

/// Logo TONDE seul, réservé aux surfaces de marque (démarrage, connexion).
///
/// N'est plus placé dans les en-têtes d'écrans du tableau de bord.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 30});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'assets/images/app_logo.png',
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
      ),
    );
  }
}

/// En-tête partagé par les écrans du tableau de bord, **sans logo**.
///
/// Le titre occupe toute la largeur à gauche et les actions éventuelles restent
/// à droite. Le logo TONDE est retiré de tous les en-têtes (accueil compris) :
/// l'utilisateur sait dans quelle application il est, et cet espace horizontal
/// laissait les titres compressés inutilement.
class BrandHeader extends StatelessWidget {
  const BrandHeader({
    super.key,
    required this.titleRegion,
    this.trailing,
    this.size = 30,
  });

  /// Ce qui occupe la partie gauche : un titre, ou la colonne de l'accueil.
  final Widget titleRegion;

  /// Actions à droite (cloche, avatar, compteur…).
  final Widget? trailing;

  /// Conservé pour compatibilité des appels ; n'affiche plus de logo.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: titleRegion),
        if (trailing != null) ...[const SizedBox(width: 4), trailing!],
      ],
    );
  }
}
