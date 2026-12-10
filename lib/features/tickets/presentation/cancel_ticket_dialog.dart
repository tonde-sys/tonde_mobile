import 'package:flutter/material.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Demande confirmation avant d'annuler un ticket.
///
/// L'annulation est définitive et rend la place immédiatement : elle ne se
/// répare pas. Le dialogue est donc **le même partout** où l'action existe
/// (accueil, pass, assistance) — plusieurs formulations pour la même
/// conséquence feraient douter de ce qui va se passer.
///
/// [ahead] rend la perte concrète : « 4 personnes avant vous », c'est la
/// place qui sera rendue. Omis (ou zéro), le dialogue s'en passe.
///
/// Retourne `true` seulement si l'utilisateur a confirmé explicitement.
Future<bool> confirmCancelTicket(
  BuildContext context, {
  required String number,
  int? ahead,
}) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      final scheme = theme.colorScheme;
      final people = ahead;
      return AlertDialog(
        title: Text(l10n.detailsCancelTitle(number)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (people != null && people > 0) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: scheme.errorContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(TondeRadius.md),
                ),
                child: Row(
                  children: [
                    Text(
                      '$people',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: scheme.onErrorContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.peopleAhead,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            Text(l10n.detailsCancelBody),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.detailsCancelKeep),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: scheme.error),
            child: Text(l10n.detailsCancelConfirm),
          ),
        ],
      );
    },
  );
  return confirmed == true;
}
