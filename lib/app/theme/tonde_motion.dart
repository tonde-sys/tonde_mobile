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

/// Apparition douce d'un bloc : fondu + montée de 8 dp (M8).
///
/// Joué une seule fois, à la première construction. [order] décale chaque
/// bloc de 40 ms pour une cascade légère (au plus 5 crans, donc 200 ms de
/// décalage maximum : l'écran est complet en moins de 450 ms). Sans
/// animation si le système demande de les réduire.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.child, this.order = 0});

  final Widget child;
  final int order;

  static const Duration _base = Duration(milliseconds: 250);
  static const Duration _step = Duration(milliseconds: 40);

  @override
  Widget build(BuildContext context) {
    if (TondeMotion.reduced(context)) {
      return child;
    }
    final steps = order.clamp(0, 5);
    final delay = _step * steps;
    final total = _base + delay;
    final start = delay.inMicroseconds / total.inMicroseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: total,
      curve: Interval(start, 1, curve: TondeMotion.enter),
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - value)),
          child: child,
        ),
      ),
    );
  }
}

/// Valeur qui change sur place (position, attente, statut) : l'ancienne
/// glisse vers le haut en s'effaçant, la nouvelle monte d'en dessous (M3).
///
/// L'œil voit **que** le chiffre a bougé, sans avoir à comparer de mémoire.
/// La clé de [child] doit refléter la valeur affichée. Sans animation si le
/// système demande de les réduire.
class TondeValueSwitcher extends StatelessWidget {
  const TondeValueSwitcher({
    super.key,
    required this.child,
    this.alignment = Alignment.centerLeft,
  });

  final Widget child;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final reduced = TondeMotion.reduced(context);
    return AnimatedSwitcher(
      duration: reduced ? Duration.zero : TondeMotion.medium,
      switchInCurve: TondeMotion.enter,
      switchOutCurve: TondeMotion.exit,
      layoutBuilder: (current, previous) => Stack(
        alignment: alignment,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) {
        // Entrée et sortie partagent la même animation (inversée en
        // sortie) : la nouvelle valeur vient du bas, l'ancienne part en haut.
        final incoming = child.key == this.child.key;
        final offset = Tween<Offset>(
          begin: Offset(0, incoming ? 0.45 : -0.45),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: offset, child: child),
        );
      },
      child: child,
    );
  }
}

/// Retour d'appui : la surface s'enfonce légèrement (0,97) sous le doigt.
///
/// L'encre Material dit « touché » ; l'échelle dit « c'est un objet que je
/// presse ». 120 ms, rien au-delà. Inerte si les animations sont réduites.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child});

  final Widget child;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) {
      setState(() => _down = down);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (TondeMotion.reduced(context)) {
      return widget.child;
    }
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: TondeMotion.fast,
        curve: TondeMotion.enter,
        child: widget.child,
      ),
    );
  }
}
