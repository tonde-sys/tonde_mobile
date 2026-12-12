import 'package:flutter/material.dart';

/// Marque TONDE, comme elle apparaît dans les en-têtes.
///
/// Le logo est toujours le même fichier que celui de l'écran de démarrage et
/// des écrans de connexion : une seule identité visuelle dans l'application.
/// Il est redimensionné avec `BoxFit.contain` pour garder ses proportions —
/// le PNG a des marges transparentes, et un recadrage ou un `BoxFit.fill`
/// déformerait le symbole.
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

/// En-tête partagé par les écrans du tableau de bord.
///
/// Le logo est à gauche, le titre au centre, les actions à droite : chaque
/// onglet reconnaît immédiatement l'application à sa marque, sans que le
/// libellé du titre doive répéter « TONDE ».
///
/// Le texte « TONDE » n'apparaît que sur l'accueil, où il accompagne le
/// salut : afficher le nom dans cinq en-têtes différents alourdissait la
/// barre sans ajouter d'information.
class BrandHeader extends StatelessWidget {
  const BrandHeader({
    super.key,
    required this.titleRegion,
    this.trailing,
    this.size = 30,
  });

  /// Ce qui occupe le centre : un titre, ou la colonne de l'accueil.
  final Widget titleRegion;

  /// Actions à droite (cloche, avatar, compteur…).
  final Widget? trailing;

  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        BrandMark(size: size),
        const SizedBox(width: 10),
        Expanded(child: titleRegion),
        if (trailing != null) ...[const SizedBox(width: 4), trailing!],
      ],
    );
  }
}
