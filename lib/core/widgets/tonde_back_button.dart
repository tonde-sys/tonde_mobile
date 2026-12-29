import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:tonde/app/router/app_routes.dart';

/// Flèche de retour vers la gauche, toujours visible sur un écran secondaire.
///
/// - En navigation normale (pile Navigator), revient à l'écran précédent.
/// - Si l'écran a été ouvert directement (lien profond, notification, URL
///   initiale GoRouter où `canPop == false`), ramène à un point d'ancrage de
///   l'application au lieu de laisser l'utilisateur bloqué sans flèche.
class TondeBackButton extends StatelessWidget {
  const TondeBackButton({super.key, this.fallbackLocation = AppRoutes.home});

  final String fallbackLocation;

  static void goBack(BuildContext context, {String fallbackLocation = AppRoutes.home}) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    GoRouter.maybeOf(context)?.go(fallbackLocation);
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: () => goBack(context, fallbackLocation: fallbackLocation),
      icon: const Icon(Icons.arrow_back_rounded),
      iconSize: 24,
      splashRadius: 24,
    );
  }
}
