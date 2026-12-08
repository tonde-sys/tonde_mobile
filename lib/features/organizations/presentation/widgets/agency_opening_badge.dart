import 'dart:async';

import 'package:flutter/material.dart';
import 'package:tonde/app/theme/tonde_colors.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/features/organizations/domain/agency_opening.dart';
import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Pastille d'ouverture d'une agence : « Ouverte · ferme à 17:00 » ou
/// « Fermée · ouvre à 08:00 ».
///
/// Sans elle, le client choisissait un service, appuyait sur « Prendre un
/// ticket » et n'apprenait qu'à ce moment que l'agence était fermée — le
/// serveur refusait alors la création, ce qui ressemblait à une panne.
///
/// La pastille se rafraîchit elle-même : l'état dépend de l'heure, pas d'un
/// événement réseau. Sans ce minuteur, elle restait « Fermée · ouvre à 08:00 »
/// bien après 08:00, jusqu'à ce qu'un autre motif reconstruise l'écran — un
/// client pouvait donc renoncer à un service déjà ouvert.
class AgencyOpeningBadge extends StatefulWidget {
  const AgencyOpeningBadge({super.key, required this.agency, this.now});

  final Agency agency;

  /// Instant de référence. Injectable pour rendre les tests déterministes ;
  /// quand il est fourni, aucun minuteur ne tourne.
  final DateTime? now;

  @override
  State<AgencyOpeningBadge> createState() => _AgencyOpeningBadgeState();
}

class _AgencyOpeningBadgeState extends State<AgencyOpeningBadge> {
  /// Période de rafraîchissement.
  ///
  /// Trente secondes : assez court pour que le basculement à l'heure
  /// d'ouverture soit perçu comme instantané, assez long pour ne rien coûter.
  static const Duration _tick = Duration(seconds: 30);

  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    if (widget.now == null) {
      _ticker = Timer.periodic(_tick, (_) {
        if (mounted) {
          setState(() => _now = DateTime.now());
        }
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final opening = agencyOpeningAt(widget.agency, widget.now ?? _now);

    final label = switch (opening.state) {
      AgencyOpeningState.open =>
        opening.hour == null
            ? l10n.agencyOpen
            : l10n.agencyOpenUntil(opening.hour!),
      AgencyOpeningState.closedUntil => l10n.agencyClosedUntil(opening.hour!),
      AgencyOpeningState.closed => l10n.agencyClosed,
    };

    // Jetons d'état ouvert/fermé : le schéma Material n'a pas de vert ni de
    // rouge « d'état », et les dérivés du seed viraient au bleu sur fond
    // sombre. Le liseré rend la pastille lisible même quand le fond de carte
    // est très proche de la teinte de remplissage.
    final isOpen = opening.state == AgencyOpeningState.open;
    final background = isOpen
        ? TondeColors.openBackground(theme.brightness)
        : TondeColors.closedBackground(theme.brightness);
    final foreground = isOpen
        ? TondeColors.openForeground(theme.brightness)
        : TondeColors.closedForeground(theme.brightness);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(TondeRadius.lg),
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
