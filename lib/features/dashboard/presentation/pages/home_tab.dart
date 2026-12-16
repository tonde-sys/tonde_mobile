import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/app/theme/tonde_colors.dart';
import 'package:tonde/app/theme/tonde_motion.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/brand_header.dart';
import 'package:tonde/core/widgets/skeleton.dart';
import 'package:tonde/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tonde/features/dashboard/presentation/widgets/animated_sphere.dart';
import 'package:tonde/features/notifications/presentation/controllers/notification_providers.dart';
import 'package:tonde/features/organizations/domain/entities/organization.dart';
import 'package:tonde/features/organizations/presentation/controllers/organizations_controller.dart';
import 'package:tonde/features/organizations/presentation/organization_type_style.dart';
import 'package:tonde/features/organizations/presentation/widgets/async_error_view.dart';
import 'package:tonde/features/profile/presentation/widgets/profile_avatar.dart';
import 'package:tonde/features/tickets/domain/entities/last_visit.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';
import 'package:tonde/features/tickets/presentation/cancel_ticket_dialog.dart';
import 'package:tonde/features/tickets/presentation/controllers/ticket_controller.dart';
import 'package:tonde/features/tickets/presentation/ticket_error_message.dart';
import 'package:tonde/features/tickets/presentation/ticket_status_display.dart';
import 'package:tonde/features/tickets/presentation/widgets/absent_recovery_notice.dart';
import 'package:tonde/features/tickets/presentation/widgets/ticket_pass_card.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';
import 'package:tonde/features/tracking/presentation/controllers/queue_tracking_controller.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Onglet Accueil du tableau de bord.
class HomeTab extends ConsumerWidget {
  const HomeTab({super.key, required this.onAssistance});

  final VoidCallback onAssistance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticketAsync = ref.watch(activeTicketProvider);
    final current = ticketAsync.value;
    // Un ticket en cours prend la place de la bannière : il devient le
    // premier bloc de l'accueil, avec sa propre action.
    final hasActive = current != null && !current.isClosed;

    return SafeArea(
      child: Column(
        children: [
          // L'en-tête est hors de la zone défilante : le nom de
          // l'application, les alertes et l'accès au profil restent à portée
          // de pouce quelle que soit la position dans la page.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: const _Header(),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                if (!hasActive) ...[
                  FadeSlideIn(
                    child: _HeroBanner(
                      onTakeTicket: () =>
                          context.push(AppRoutes.organizations),
                      onViewPosition: () =>
                          context.push(AppRoutes.queueTracking),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                FadeSlideIn(
                  order: 1,
                  child: ticketAsync.when(
                    loading: () => const SkeletonTicketCard(),
                    error: (error, stackTrace) => AsyncErrorView(
                      error: error,
                      onRetry: () => ref.invalidate(activeTicketProvider),
                    ),
                    data: (ticket) {
                      if (ticket == null) {
                        // La note de clôture n'existe qu'après la disparition
                        // d'un ticket ; le service l'efface dès qu'un nouveau
                        // ticket est actif, et au bout d'un jour.
                        final visit = ref.watch(lastVisitProvider).value;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _NoTicketCard(
                              closed: ref.watch(lastClosedTicketProvider).value,
                            ),
                            if (visit != null) ...[
                              const SizedBox(height: 12),
                              _QuickReturnCard(visit: visit),
                            ],
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!ticket.isClosed) ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _ActiveTicketHeadline(ticket: ticket),
                            ),
                          ],
                          TicketPassCard(
                            ticket: ticket,
                            onTap: () => context.push(AppRoutes.queueTracking),
                            action: ticket.isClosed
                                ? null
                                : _TicketAction(
                                    onTakeTicket: () =>
                                        context.push(AppRoutes.organizations),
                                    onViewPosition: () =>
                                        context.push(AppRoutes.queueTracking),
                                  ),
                          ),
                          // Un client absent doit savoir jusqu'à quand il peut
                          // revenir : sans cette échéance, il découvre le refus
                          // au moment où il appuie sur « Reprendre ».
                          if (ticket.canResume || ticket.recoveryRefused) ...[
                            const SizedBox(height: 8),
                            AbsentRecoveryNotice(ticket: ticket),
                          ],
                          const SizedBox(height: 6),
                          // Un ticket clos ne bloque plus : c'est la bannière
                          // qui propose d'en reprendre un, un seul bouton suffit.
                          if (!ticket.isClosed)
                            _CancelTicketButton(ticket: ticket),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),
                const FadeSlideIn(order: 2, child: _OrganizationsSection()),
                const SizedBox(height: 24),
                FadeSlideIn(
                  order: 3,
                  child: _HelpBanner(onContact: onAssistance),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final unread = ref.watch(unreadNotificationsProvider);
    // Le prénom suffit : « Bonjour, Aline » se lit d'un coup d'œil, le nom
    // complet fait une ligne de formulaire.
    final name = ref.watch(authControllerProvider).value?.name.trim() ?? '';
    final firstName = name.isEmpty ? '' : name.split(RegExp(r'\s+')).first;

    return BrandHeader(
      titleRegion: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.appTitle,
            style: theme.textTheme.labelLarge?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            firstName.isEmpty ? l10n.tagline : l10n.homeGreeting(firstName),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.headlineSmall,
          ),
        ],
      ),
      trailing: Row(
        children: [
          // La cloche ouvre le centre des notifications : la barre basse
          // n'accueille plus cet onglet (l'onglet Rendez-vous y a pris sa
          // place), mais l'historique reste accessible depuis l'accueil. La
          // pastille ne s'affiche qu'avec des non lues — une pastille
          // permanente finirait par ne plus rien signaler.
          IconButton(
            tooltip: l10n.tabNotifications,
            onPressed: () => context.push(AppRoutes.notifications),
            icon: Badge.count(
              count: unread,
              isLabelVisible: unread > 0,
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
          const _Avatar(),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar();

  @override
  Widget build(BuildContext context) {
    return ProfileAvatar(
      radius: 18,
      onTap: () => context.push(AppRoutes.profile),
    );
  }
}

/// Bannière d'accueil : invitation à prendre un ticket.
///
/// Avec un ticket en cours, l'accueil ne l'affiche plus — c'est la carte du
/// ticket qui prend la première place et porte l'action ; deux grands blocs
/// qui disent la même chose alourdissaient l'écran.
class _HeroBanner extends ConsumerWidget {
  const _HeroBanner({required this.onTakeTicket, required this.onViewPosition});

  final VoidCallback onTakeTicket;
  final VoidCallback onViewPosition;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final ticket = ref.watch(activeTicketProvider).value;
    final hasActive = ticket != null && !ticket.isClosed;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: TondeColors.brandGradient,
          ),
        ),
        child: Stack(
          children: [
            // Sphère holographique décorative, dans le coin supérieur droit.
            const Positioned(
              top: -46,
              right: -46,
              child: Opacity(
                opacity: 0.55,
                child: SizedBox(
                  width: 200,
                  height: 200,
                  child: AnimatedSphereWidget(),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    hasActive
                        ? Icons.confirmation_number_outlined
                        : Icons.groups_rounded,
                    size: 48,
                    color: colorScheme.onPrimary.withValues(alpha: 0.9),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    hasActive ? l10n.heroTitleActive : l10n.heroTitle,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: colorScheme.onPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    hasActive ? l10n.heroBodyActive : l10n.heroBody,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onPrimary.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _TicketAction(
                    onBrand: true,
                    onTakeTicket: onTakeTicket,
                    onViewPosition: onViewPosition,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Action principale liée au ticket, qui suit son état réel.
///
/// Trois situations, trois boutons : sans ticket on en prend un, avec un ticket
/// actif on va voir sa position, avec un ticket absent on le reprend. Un
/// « Prendre un ticket » figé obligeait le client à retenter une prise que le
/// serveur refusait ensuite — l'invariant « un seul ticket actif » se
/// découvrait donc sous forme d'erreur.
///
/// [onBrand] : bouton blanc posé sur le dégradé de la bannière ; sinon bouton
/// plein de la couleur de marque, en bas de la carte du ticket.
class _TicketAction extends ConsumerStatefulWidget {
  const _TicketAction({
    required this.onTakeTicket,
    required this.onViewPosition,
    this.onBrand = false,
  });

  final VoidCallback onTakeTicket;
  final VoidCallback onViewPosition;
  final bool onBrand;

  @override
  ConsumerState<_TicketAction> createState() => _TicketActionState();
}

class _TicketActionState extends ConsumerState<_TicketAction> {
  bool _resuming = false;

  Future<void> _resume() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _resuming = true);
    try {
      await ref.read(activeTicketProvider.notifier).resumeTicket();
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(SnackBar(content: Text(l10n.resumeSuccess)));
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(
        SnackBar(content: Text(resumeErrorMessage(l10n, error))),
      );
    } finally {
      if (mounted) {
        setState(() => _resuming = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final ticket = ref.watch(activeTicketProvider).value;

    final canResume = ticket != null && ticket.canResume;
    final hasActive = ticket != null && !ticket.isClosed;
    // Appelé ou au guichet, le client n'a plus de « position » à voir : il
    // doit montrer son ticket. Même flux que la carte, donc même vérité.
    final snapshot = ticket == null
        ? null
        : ref
              .watch(queueTrackingProvider(QueueTrackingKey(ticket)))
              .value
              ?.snapshot;
    final atCounter =
        ticket != null &&
        switch (effectiveQueueStatusOf(ticket, snapshot)) {
          QueueStatus.called || QueueStatus.inService => true,
          _ => false,
        };

    final String label;
    final IconData icon;
    final VoidCallback onPressed;
    if (canResume) {
      label = l10n.resumeTicket;
      icon = Icons.restart_alt_rounded;
      onPressed = _resume;
    } else if (hasActive) {
      label = atCounter ? l10n.showMyTicket : l10n.seePosition;
      icon = Icons.qr_code_2_rounded;
      onPressed = widget.onViewPosition;
    } else {
      label = l10n.heroCta;
      icon = Icons.confirmation_number_outlined;
      onPressed = widget.onTakeTicket;
    }

    final spinnerColor = widget.onBrand
        ? colorScheme.primary
        : colorScheme.onPrimary;
    return FilledButton.icon(
      style: widget.onBrand
          ? FilledButton.styleFrom(
              backgroundColor: colorScheme.onPrimary,
              foregroundColor: colorScheme.primary,
            )
          : null,
      onPressed: _resuming ? null : onPressed,
      icon: _resuming
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: spinnerColor,
              ),
            )
          : Icon(icon),
      label: Text(label),
    );
  }
}

/// Titre au-dessus du ticket : l'état exact, mis à jour par le flux.
///
/// « Vous êtes dans la file » ne vaut que pour un ticket qui attend. Appelé,
/// au guichet ou absent, le client lit ce qui lui arrive vraiment.
class _ActiveTicketHeadline extends ConsumerWidget {
  const _ActiveTicketHeadline({required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final snapshot = ref
        .watch(queueTrackingProvider(QueueTrackingKey(ticket)))
        .value
        ?.snapshot;
    final status = effectiveQueueStatusOf(ticket, snapshot);
    final position = ticket.pendingSync
        ? 0
        : snapshot?.position ?? ticket.position;
    final text = activeTicketHeadlineOf(l10n, status, position: position);
    return TondeValueSwitcher(
      child: Text(
        text,
        key: ValueKey(text),
        style: Theme.of(context).textTheme.titleLarge,
      ),
    );
  }
}

/// Carte affichée quand aucun ticket n'est actif.
///
/// Deux situations très différentes se ressemblent ici : le client n'a jamais
/// pris de ticket, ou son ticket vient de quitter la file. La seconde mérite
/// une explication — sans elle, il découvre la carte d'un nouvel arrivant et
/// croit avoir perdu sa place à cause d'un défaut de l'application.
///
/// « Prendre un ticket » reste dans la bannière ; la carte n'offre que les
/// actions secondaires (avis après passage, scan d'un ticket papier).
class _NoTicketCard extends StatelessWidget {
  const _NoTicketCard({this.closed});

  /// Ticket qui vient de cesser d'être actif, s'il y en a un.
  final Ticket? closed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final closed = this.closed;

    // Un ticket arrivé au guichet a été servi : il n'a pas « expiré ». Les
    // deux cas ne peuvent pas partager le même mot, c'est la seule chose que
    // le client retiendra.
    final wasServed =
        closed != null &&
        (closed.status == TicketStatus.serving ||
            closed.status == TicketStatus.done);

    final title = closed == null
        ? l10n.noActiveTicket
        : wasServed
        ? l10n.ticketClosedServedTitle
        : l10n.ticketClosedExpiredTitle;
    final body = closed == null
        ? l10n.noActiveTicketBody
        : wasServed
        ? l10n.ticketClosedServedBody(closed.number)
        : l10n.ticketClosedExpiredBody(closed.number);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _PopIn(
              // Un passage servi mérite un petit moment : la coche apparaît
              // en s'agrandissant (M6), une seule fois.
              enabled: wasServed,
              child: Icon(
                closed == null
                    ? Icons.confirmation_number_outlined
                    : wasServed
                    ? Icons.task_alt
                    : Icons.hourglass_disabled_outlined,
                size: 40,
                color: closed == null
                    ? colorScheme.primary
                    : wasServed
                    ? TondeColors.success
                    : colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              body,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            // Le bilan du passage, seulement avec de vraies heures (serveur
            // ou événement reçu en direct) : jamais de durée estimée ici.
            if (wasServed) _VisitSummary(ticket: closed),
            // Juste après le guichet : le meilleur moment pour un avis, le
            // passage est encore frais. Le formulaire existant s'ouvre sur la
            // catégorie « avis ».
            if (wasServed) ...[
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () =>
                    context.push('${AppRoutes.feedbackNew}?categorie=review'),
                icon: const Icon(Icons.star_outline_rounded),
                label: Text(l10n.feedbackReviewTitle),
              ),
            ],
            // Le ticket papier pris à la borne : un scan suffit pour suivre
            // la file depuis le téléphone (lecture seule, décision D-a).
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => context.push(AppRoutes.scan),
              icon: const Icon(Icons.qr_code_scanner),
              label: Text(l10n.homeScanAction),
            ),
          ],
        ),
      ),
    );
  }
}

/// « 23 min d'attente · 6 min au guichet » : le passage, résumé.
///
/// Chaque durée n'apparaît que si ses deux bornes sont connues. Rien du tout
/// si aucune ne l'est — mieux vaut pas de bilan qu'un bilan inventé.
class _VisitSummary extends StatelessWidget {
  const _VisitSummary({required this.ticket});

  final Ticket ticket;

  static int _minutes(Duration duration) =>
      math.max(1, (duration.inSeconds / 60).round());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final wait = ticket.waitDuration;
    final counter = ticket.counterDuration;
    if (wait == null && counter == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          if (wait != null)
            _SummaryChip(
              icon: Icons.hourglass_bottom_rounded,
              label: l10n.closureWaited(_minutes(wait)),
            ),
          if (counter != null)
            _SummaryChip(
              icon: Icons.support_agent_rounded,
              label: l10n.closureAtCounter(_minutes(counter)),
            ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(TondeRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: scheme.primary),
            const SizedBox(width: 6),
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fait apparaître [child] en s'agrandissant légèrement, une seule fois.
class _PopIn extends StatelessWidget {
  const _PopIn({required this.child, required this.enabled});

  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled || TondeMotion.reduced(context)) {
      return child;
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutBack,
      child: child,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
    );
  }
}

/// Raccourci « Comme la dernière fois » : le dernier service utilisé, en un
/// toucher.
///
/// Mène directement à la confirmation de la prise de ticket pour ce service
/// (deux touchers au total au lieu de cinq), ou à la liste des services de
/// l'agence quand le service n'est pas connu.
class _QuickReturnCard extends StatelessWidget {
  const _QuickReturnCard({required this.visit});

  final LastVisit visit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final serviceId = visit.serviceId;
    final title = visit.serviceName ?? visit.agencyName;
    final subtitle = [
      if (visit.organizationName.isNotEmpty) visit.organizationName,
      if (visit.serviceName != null) visit.agencyName,
    ].join(' · ');

    // Raccourci le plus fréquent : il s'enfonce sous le doigt (M2).
    return PressScale(
      child: Material(
        color: colorScheme.primaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(TondeRadius.lg),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(
            serviceId == null
                ? AppRoutes.agencyServicesPath(
                    organizationId: visit.organizationId,
                    agencyId: visit.agencyId,
                  )
                : AppRoutes.agencyTicketPath(
                    organizationId: visit.organizationId,
                    agencyId: visit.agencyId,
                    serviceId: serviceId,
                  ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    borderRadius: BorderRadius.circular(TondeRadius.md),
                  ),
                  child: Icon(Icons.replay_rounded, color: colorScheme.onPrimary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.homeQuickReturnTitle,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle.isNotEmpty)
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Annulation du ticket depuis l'accueil.
///
/// L'action vit sous la carte, pas dedans : elle est destructrice, elle ne
/// doit donc pas être confondue avec l'ouverture du détail. Elle demande
/// toujours confirmation avant de rendre la place à la file.
class _CancelTicketButton extends ConsumerStatefulWidget {
  const _CancelTicketButton({required this.ticket});

  final Ticket ticket;

  @override
  ConsumerState<_CancelTicketButton> createState() =>
      _CancelTicketButtonState();
}

class _CancelTicketButtonState extends ConsumerState<_CancelTicketButton> {
  bool _busy = false;

  Future<void> _confirmAndCancel() async {
    final l10n = AppLocalizations.of(context);
    final ticket = widget.ticket;
    final confirmed = await confirmCancelTicket(
      context,
      number: ticket.number,
      ahead: ticket.position > 0 ? ticket.position - 1 : null,
    );
    if (!confirmed || !mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    await ref.read(activeTicketProvider.notifier).cancelTicket();
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    messenger.showSnackBar(SnackBar(content: Text(l10n.detailsCancelled)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    return TextButton.icon(
      onPressed: _busy ? null : _confirmAndCancel,
      style: TextButton.styleFrom(foregroundColor: scheme.error),
      icon: _busy
          ? SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: scheme.error,
              ),
            )
          : const Icon(Icons.cancel_outlined, size: 18),
      label: Text(l10n.detailsCancel),
    );
  }
}

class _OrganizationsSection extends ConsumerWidget {
  const _OrganizationsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final organizationsAsync = ref.watch(organizationsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.myOrganizations,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            TextButton(
              onPressed: () => context.push(AppRoutes.organizations),
              child: Text(l10n.viewAll),
            ),
          ],
        ),
        const SizedBox(height: 4),
        organizationsAsync.when(
          loading: () => const SkeletonCarousel(),
          error: (error, stackTrace) => AsyncErrorView(
            error: error,
            onRetry: () => ref.invalidate(organizationsProvider),
          ),
          data: (organizations) => SizedBox(
            // Partie fixe (marges, icône) + partie texte qui suit la taille
            // de police choisie : deux lignes de nom ne débordent jamais,
            // même à 130 %.
            height: 62 + MediaQuery.textScalerOf(context).scale(60),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: organizations.length,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final organization = organizations[index];
                return _OrganizationMiniCard(
                  organization: organization,
                  onTap: () => context.push(
                    AppRoutes.organizationDetailPath(organization.id),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _OrganizationMiniCard extends StatelessWidget {
  const _OrganizationMiniCard({
    required this.organization,
    required this.onTap,
  });

  final Organization organization;

  /// Ouvre le parcours de prise de ticket : agences, puis services.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: 150,
      child: Semantics(
        button: true,
        label: '${organization.name} · ${l10n.heroCta}',
        child: Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          organization.type.icon,
                          size: 19,
                          color: colorScheme.primary,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    organization.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    organization.type.label(l10n),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HelpBanner extends StatelessWidget {
  const _HelpBanner({required this.onContact});

  final VoidCallback onContact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(TondeRadius.xl),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: colorScheme.primaryContainer,
            child: Icon(Icons.support_agent_rounded, color: colorScheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.needHelp,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  l10n.helpBody,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: const StadiumBorder(),
            ),
            onPressed: onContact,
            icon: const Icon(Icons.headset_mic_outlined, size: 18),
            label: Text(l10n.contact),
          ),
        ],
      ),
    );
  }
}
