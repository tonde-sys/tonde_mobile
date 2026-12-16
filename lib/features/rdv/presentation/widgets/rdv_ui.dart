import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Composants d'interface partagés par les écrans Rendez-vous & créneaux.
///
/// Refonte UI/UX lot B : icônes Cupertino (pas les icônes Material par
/// défaut), badges de statut teintés, cartes au style sobre et moderne,
/// lisibles en clair et en sombre.

abstract final class RdvStatus {
  /// Icône du statut (Cupertino, pas Material par défaut).
  static IconData icon(BookingStatus status) => switch (status) {
        BookingStatus.confirmed => CupertinoIcons.checkmark_seal_fill,
        BookingStatus.completed => CupertinoIcons.checkmark_circle_fill,
        BookingStatus.pending => CupertinoIcons.hourglass,
        BookingStatus.cancelled => CupertinoIcons.xmark_circle_fill,
        BookingStatus.absent => CupertinoIcons.xmark_circle_fill,
      };

  /// Couleur de texte/icône du statut, lisible sur les deux thèmes.
  static Color color(BookingStatus status, ColorScheme scheme) =>
      switch (status) {
        BookingStatus.confirmed => scheme.primary,
        BookingStatus.completed => const Color(0xFF16A34A),
        BookingStatus.pending => const Color(0xFFD97706),
        BookingStatus.cancelled => const Color(0xFFDC2626),
        BookingStatus.absent => scheme.error,
      };

  /// Fond teinté du badge, composé sur l'arrière-plan courant.
  static Color bg(BookingStatus status, ColorScheme scheme) =>
      color(status, scheme).withValues(alpha: 0.12);

  /// Libellé localisé du statut.
  static String label(BookingStatus status, AppLocalizations l10n) =>
      switch (status) {
        BookingStatus.pending => l10n.rdvStatusPending,
        BookingStatus.confirmed => l10n.rdvStatusConfirmed,
        BookingStatus.completed => l10n.rdvStatusCompleted,
        BookingStatus.cancelled => l10n.rdvStatusCancelled,
        BookingStatus.absent => l10n.rdvStatusAbsent,
      };
}

/// Carte sobre : fond de conteneur léger, coins doux, pas d'ombre.
class RdvCard extends StatelessWidget {
  const RdvCard({
    super.key,
    this.padding = const EdgeInsets.all(16),
    required this.child,
  });

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(TondeRadius.xl),
      ),
      child: child,
    );
  }
}

/// Carte tapable : ripple clippé au rayon de la carte.
class RdvTapCard extends StatelessWidget {
  const RdvTapCard({super.key, required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(TondeRadius.xl),
      child: InkWell(
        borderRadius: BorderRadius.circular(TondeRadius.xl),
        onTap: onTap,
        child: child,
      ),
    );
  }
}

/// Badge de statut : icône + libellé sur fond teinté.
class RdvStatusBadge extends StatelessWidget {
  const RdvStatusBadge({
    super.key,
    required this.status,
    required this.l10n,
  });

  final BookingStatus status;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = RdvStatus.color(status, scheme);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: RdvStatus.bg(status, scheme),
        borderRadius: BorderRadius.circular(TondeRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(RdvStatus.icon(status), size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            RdvStatus.label(status, l10n),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

/// Icône principale en cercle teinté (écran de détail).
class RdvHeroIcon extends StatelessWidget {
  const RdvHeroIcon({super.key, required this.status, this.size = 56});

  final BookingStatus status;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = RdvStatus.color(status, scheme);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: RdvStatus.bg(status, scheme),
        borderRadius: BorderRadius.circular(TondeRadius.lg),
      ),
      child: Icon(
        RdvStatus.icon(status),
        size: size * 0.5,
        color: color,
      ),
    );
  }
}

/// Cercle teinté avec une icône Cupertino (icône de liste, carte…).
class RdvIconChip extends StatelessWidget {
  const RdvIconChip({
    super.key,
    required this.icon,
    this.color,
    this.size = 44,
  });

  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.primary;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(TondeRadius.md),
      ),
      child: Icon(icon, size: size * 0.5, color: c),
    );
  }
}

/// Étiquette de section (petite, majuscule, couleur secondaire).
class RdvSectionLabel extends StatelessWidget {
  const RdvSectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Text(
      text,
      style: TextStyle(
        color: scheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
        fontSize: 13,
        letterSpacing: 0.6,
      ),
    );
  }
}
