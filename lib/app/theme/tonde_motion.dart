import 'package:flutter/material.dart';

/// Durées et courbes d'animation de l'application.
///
/// Règle produit : l'application doit **paraître instantanée** (objectif de
/// latence perçue sous 100 ms). Une animation n'est donc jamais une attente :
/// elle accompagne un changement déjà décidé, et reste assez courte pour ne
/// jamais retenir le pouce. Rien ici ne dépasse 220 ms.
abstract final class TondeMotion {
  /// Retour d'appui, apparition d'une pastille : à peine perceptible.
  static const Duration fast = Duration(milliseconds: 120);

  /// Changement de contenu dans un même écran.
  static const Duration medium = Duration(milliseconds: 180);

  /// Arrivée d'un nouvel écran.
  static const Duration page = Duration(milliseconds: 200);

  /// Retour à l'écran précédent : plus court que l'aller, on sait où l'on va.
  static const Duration pageReverse = Duration(milliseconds: 160);

  /// Courbe d'entrée : démarre vite, se pose en douceur.
  static const Curve enter = Curves.easeOutCubic;

  /// Courbe de sortie.
  static const Curve exit = Curves.easeInCubic;

  /// Vrai quand le système demande de réduire les animations.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}

/// Transition de page TONDE : fondu et légère montée, 200 ms.
///
/// Remplace la transition Android par défaut (≈ 450 ms) qui donnait une
/// impression de lenteur à chaque navigation. Le nouvel écran monte de 3 %
/// en apparaissant ; l'écran quitté s'estompe à peine, sans bouger, pour que
/// l'œil reste sur ce qui arrive. Avec « réduire les animations », l'écran
/// apparaît sans transition.
class TondePageTransitionsBuilder extends PageTransitionsBuilder {
  const TondePageTransitionsBuilder();

  @override
  Duration get transitionDuration => TondeMotion.page;

  @override
  Duration get reverseTransitionDuration => TondeMotion.pageReverse;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (TondeMotion.reduced(context)) {
      return child;
    }
    final incoming = CurvedAnimation(
      parent: animation,
      curve: TondeMotion.enter,
      reverseCurve: TondeMotion.exit,
    );
    final outgoing = CurvedAnimation(
      parent: secondaryAnimation,
      curve: TondeMotion.enter,
      reverseCurve: TondeMotion.exit,
    );
    return FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0.85).animate(outgoing),
      child: FadeTransition(
        opacity: incoming,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.03),
            end: Offset.zero,
          ).animate(incoming),
          child: child,
        ),
      ),
    );
  }
}

/// Transitions par plateforme : iOS et macOS gardent la transition native,
/// pour conserver le geste de retour par balayage depuis le bord.
const PageTransitionsTheme tondePageTransitions = PageTransitionsTheme(
  builders: <TargetPlatform, PageTransitionsBuilder>{
    TargetPlatform.android: TondePageTransitionsBuilder(),
    TargetPlatform.fuchsia: TondePageTransitionsBuilder(),
    TargetPlatform.linux: TondePageTransitionsBuilder(),
    TargetPlatform.windows: TondePageTransitionsBuilder(),
    TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
  },
);
