import 'package:flutter/material.dart';
import 'package:tonde/app/theme/tonde_radius.dart';

/// Squelettes de chargement.
///
/// Remplacent les roues de chargement centrées : la forme du contenu à venir
/// apparaît tout de suite, à sa place. L'écran ne « saute » pas quand les
/// données arrivent, et l'attente paraît plus courte. En pratique, avec le
/// fonctionnement local d'abord, ils ne se voient qu'au tout premier
/// lancement — ensuite, l'écran part de la copie locale.
///
/// Une seule respiration lente (opacité 55 % ↔ 100 %, 1,1 s) anime tout le
/// squelette. Elle s'arrête si le système demande de réduire les animations.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, required this.child});

  /// Les blocs [SkeletonBox] à animer ensemble.
  final Widget child;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: 0.55,
    end: 1,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduced) {
      _controller
        ..stop()
        ..value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Le squelette n'a rien à dire au lecteur d'écran : c'est une forme, pas
    // une information.
    return ExcludeSemantics(
      child: FadeTransition(opacity: _opacity, child: widget.child),
    );
  }
}

/// Un bloc gris arrondi, à placer dans un [Skeleton].
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = TondeRadius.sm,
  });

  /// Bloc circulaire (avatar, logo).
  const SkeletonBox.circle({super.key, required double size})
    : width = size,
      height = size,
      radius = TondeRadius.pill;

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Une ligne de liste en attente : pastille, titre, sous-titre.
///
/// Même gabarit que les cartes d'organisation, d'agence et de service.
class SkeletonListTile extends StatelessWidget {
  const SkeletonListTile({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(TondeRadius.lg),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: const Row(
        children: [
          SkeletonBox.circle(size: 44),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FractionallySizedBox(
                  widthFactor: 0.62,
                  child: SkeletonBox(height: 14),
                ),
                SizedBox(height: 8),
                FractionallySizedBox(
                  widthFactor: 0.38,
                  child: SkeletonBox(height: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Une liste en attente : [count] lignes [SkeletonListTile].
///
/// [shrinkWrap] permet de l'insérer dans une liste existante.
class SkeletonList extends StatelessWidget {
  const SkeletonList({
    super.key,
    this.count = 5,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 24),
    this.shrinkWrap = false,
  });

  final int count;
  final EdgeInsetsGeometry padding;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: ListView.separated(
        padding: padding,
        shrinkWrap: shrinkWrap,
        physics: shrinkWrap
            ? const NeverScrollableScrollPhysics()
            : const AlwaysScrollableScrollPhysics(),
        itemCount: count,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) => const SkeletonListTile(),
      ),
    );
  }
}

/// La carte de ticket de l'accueil, en attente.
class SkeletonTicketCard extends StatelessWidget {
  const SkeletonTicketCard({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Skeleton(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(TondeRadius.xl),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SkeletonBox(width: 110, height: 12),
                Spacer(),
                SkeletonBox(width: 64, height: 22, radius: TondeRadius.pill),
              ],
            ),
            SizedBox(height: 16),
            SkeletonBox(width: 140, height: 38),
            SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: SkeletonBox(height: 40)),
                SizedBox(width: 12),
                Expanded(child: SkeletonBox(height: 40)),
                SizedBox(width: 12),
                Expanded(child: SkeletonBox(height: 40)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Le carrousel horizontal de l'accueil, en attente.
class SkeletonCarousel extends StatelessWidget {
  const SkeletonCarousel({super.key, this.height = 128, this.itemWidth = 120});

  final double height;
  final double itemWidth;

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: SizedBox(
        height: height,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 4,
          separatorBuilder: (context, index) => const SizedBox(width: 12),
          itemBuilder: (context, index) => SkeletonBox(
            width: itemWidth,
            height: height,
            radius: TondeRadius.lg,
          ),
        ),
      ),
    );
  }
}
