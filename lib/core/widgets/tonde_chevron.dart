import 'package:flutter/material.dart';

/// Chevron de fin de ligne (« ouvrir »), gris discret comme sur iOS.
///
/// Un chevron coloré se lit comme une action en soi et rivalise avec le
/// libellé ; ici il indique seulement que la ligne mène quelque part.
class TondeChevron extends StatelessWidget {
  const TondeChevron({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Icon(
      Icons.chevron_right_rounded,
      size: 22,
      color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
    );
  }
}
