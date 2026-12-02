import 'package:flutter/material.dart';
import 'package:tonde/features/organizations/domain/agency_opening.dart';
import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Pastille d'ouverture d'une agence : « Ouverte · ferme à 17:00 » ou
/// « Fermée · ouvre à 08:00 ».
///
/// Sans elle, le client choisissait un service, appuyait sur « Prendre un
/// ticket » et n'apprenait qu'à ce moment que l'agence était fermée — le
/// serveur refusait alors la création, ce qui ressemblait à une panne.
class AgencyOpeningBadge extends StatelessWidget {
  const AgencyOpeningBadge({super.key, required this.agency, this.now});

  final Agency agency;

  /// Instant de référence. Injectable pour rendre les tests déterministes.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final opening = agencyOpeningAt(agency, now ?? DateTime.now());

    final label = switch (opening.state) {
      AgencyOpeningState.open =>
        opening.hour == null
            ? l10n.agencyOpen
            : l10n.agencyOpenUntil(opening.hour!),
      AgencyOpeningState.closedUntil => l10n.agencyClosedUntil(opening.hour!),
      AgencyOpeningState.closed => l10n.agencyClosed,
    };

    // Couleurs explicites : le schéma Material n'a pas de vert ni de rouge
    // « d'état », et les dérivés du seed viraient au bleu sur fond sombre.
    // Le liseré rend la pastille lisible même quand le fond de carte est très
    // proche de la teinte de remplissage.
    final isOpen = opening.state == AgencyOpeningState.open;
    final background = isOpen
        ? (isDark ? const Color(0xFF17402A) : const Color(0xFFE7F7EE))
        : (isDark ? const Color(0xFF40201F) : const Color(0xFFFDECEC));
    final foreground = isOpen
        ? (isDark ? const Color(0xFF7CE3A6) : const Color(0xFF11643A))
        : (isDark ? const Color(0xFFFFB4B4) : const Color(0xFF8A2020));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: foreground.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: foreground, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
