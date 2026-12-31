import 'package:flutter/material.dart';

/// Un onglet de la barre de navigation.
class TondeNavigationDestination {
  const TondeNavigationDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final Widget icon;
  final Widget selectedIcon;

  /// Nom de l'onglet, utilisé pour l'accessibilité, l'infobulle au toucher
  /// long et le rail latéral sur grand écran. N'est pas imprimé sous l'icône.
  final String label;
}

/// Barre de navigation basse de TONDE, style « dock » arrondi Apple.
///
/// Carte flottante très arrondie détachée des bords de l'écran, icônes seules
/// sans texte dessous (plus compacte et sans libellés tronqués), pastille douce
/// derrière l'icône active. Les libellés restent portés par la sémantique et
/// l'infobulle pour les lecteurs d'écran et le toucher long.
class TondeNavigationBar extends StatelessWidget {
  const TondeNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
  }) : assert(destinations.length > 0, 'au moins un onglet est nécessaire');

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<TondeNavigationDestination> destinations;

  /// Hauteur de la pilule arrondie, hors marges et zone système basse.
  static const double pillHeight = 62;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        child: Container(
          height: pillHeight,
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.55),
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: scheme.shadow.withValues(alpha: 0.10),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: Row(
              children: [
                for (var index = 0; index < destinations.length; index++)
                  Expanded(
                    child: _Destination(
                      key: ValueKey<String>('tonde-nav-tab-$index'),
                      destination: destinations[index],
                      selected: index == selectedIndex,
                      onTap: () => onDestinationSelected(index),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Destination extends StatelessWidget {
  const _Destination({
    super.key,
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final TondeNavigationDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = selected ? scheme.primary : scheme.onSurfaceVariant;

    return Semantics(
      selected: selected,
      button: true,
      label: destination.label,
      excludeSemantics: true,
      child: Tooltip(
        message: destination.label,
        child: Center(
          child: SizedBox(
            height: 48,
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(24),
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    width: 52,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? scheme.primary.withValues(alpha: 0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: IconTheme(
                      data: IconThemeData(color: foreground, size: 25),
                      child: selected
                          ? destination.selectedIcon
                          : destination.icon,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
