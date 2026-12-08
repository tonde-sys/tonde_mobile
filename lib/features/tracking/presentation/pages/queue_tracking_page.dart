import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/app/theme/tonde_colors.dart';
import 'package:tonde/features/organizations/presentation/widgets/async_error_view.dart';
import 'package:tonde/features/tickets/presentation/controllers/ticket_controller.dart';
import 'package:tonde/features/tickets/presentation/widgets/ticket_pass.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Détails du ticket actif.
///
/// C'est le même pass que celui présenté juste après la prise de ticket, en
/// variante « détail » : flèche de retour à la place de la marque, pas de
/// bouton « Voir les détails », et les informations de suivi en plus (numéro
/// appelé, guichets en pause, heure de mise à jour). Un seul dessin de ticket
/// dans toute l'application.
///
/// **Local d'abord.** Le ticket vient de `activeTicketProvider`, qui sert la
/// copie enregistrée sur le téléphone avant même que le serveur réponde : pas
/// d'indicateur de chargement sur le chemin habituel, et un écran complet sans
/// connexion.
class QueueTrackingPage extends ConsumerWidget {
  const QueueTrackingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ticketAsync = ref.watch(activeTicketProvider);
    final ticket = ticketAsync.value;

    if (ticket != null) {
      // Pass plein écran, sous la barre de statut : icônes claires sur le bleu.
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          body: TicketPass(ticket: ticket, variant: TicketPassVariant.details),
        ),
      );
    }

    // Lecture locale en cours (quelques millisecondes) : un fond neutre plutôt
    // qu'un indicateur qui clignoterait à chaque ouverture.
    if (ticketAsync.isLoading && !ticketAsync.hasValue) {
      return Scaffold(
        backgroundColor: TondeColors.passBackground(
          Theme.of(context).brightness,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.ticketDetailsTitle)),
      body: ticketAsync.hasError && !ticketAsync.hasValue
          ? AsyncErrorView(
              error: ticketAsync.error!,
              onRetry: () => ref.invalidate(activeTicketProvider),
            )
          : _NoTicket(
              onTakeTicket: () => context.push(AppRoutes.organizations),
            ),
    );
  }
}

class _NoTicket extends StatelessWidget {
  const _NoTicket({required this.onTakeTicket});

  final VoidCallback onTakeTicket;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.confirmation_number_outlined,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.noActiveTicket,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.noActiveTicketBody,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onTakeTicket,
              icon: const Icon(Icons.confirmation_number_outlined),
              label: Text(l10n.heroCta),
            ),
          ],
        ),
      ),
    );
  }
}
