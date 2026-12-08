import 'package:flutter/material.dart';
import 'package:tonde/app/theme/tonde_colors.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Pastille signalant qu'un ticket a été pris hors ligne et attend sa
/// confirmation par le serveur.
///
/// Volontairement ambre et non rouge : le ticket existe et est conservé, il
/// n'est simplement pas encore reconnu par le guichet.
class PendingSyncChip extends StatelessWidget {
  const PendingSyncChip({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final background = TondeColors.pendingBackground(theme.brightness);
    final foreground = TondeColors.pendingForeground(theme.brightness);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(TondeRadius.lg),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.sync_problem, size: 14, color: foreground),
          const SizedBox(width: 4),
          Text(
            l10n.ticketPendingSync,
            style: theme.textTheme.labelMedium?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
