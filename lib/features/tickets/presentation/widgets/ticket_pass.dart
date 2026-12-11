import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/app/theme/tonde_colors.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/features/dashboard/presentation/widgets/pending_sync_chip.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/presentation/cancel_ticket_dialog.dart';
import 'package:tonde/features/tickets/presentation/controllers/ticket_controller.dart';
import 'package:tonde/features/tickets/presentation/ticket_error_message.dart';
import 'package:tonde/features/tickets/presentation/ticket_status_display.dart';
import 'package:tonde/features/tickets/presentation/widgets/absent_recovery_notice.dart';
import 'package:tonde/features/tickets/presentation/widgets/agency_message_banner.dart';
import 'package:tonde/features/tickets/presentation/widgets/qr_fullscreen.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';
import 'package:tonde/features/tracking/domain/queue_tracking_service.dart';
import 'package:tonde/features/tracking/presentation/controllers/queue_tracking_controller.dart';
import 'package:tonde/features/tracking/presentation/widgets/eta_countdown.dart';
import 'package:tonde/features/tracking/presentation/widgets/queue_status_badge.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Contexte d'affichage du pass.
///
/// Le pass EST le détail du ticket : il montre partout les mêmes informations
/// (numéro appelé, guichets en pause, heure de mise à jour, glisser pour
/// rafraîchir). Seuls l'en-tête et la sortie changent selon l'endroit, et
/// aucune variante ne propose un bouton vers un écran identique.
enum TicketPassVariant {
  /// Juste après la prise de ticket : en-tête de marque TONDE, et « Retour à
  /// l'accueil » comme sortie (l'écran n'a pas de barre d'application).
  issued,

  /// Onglet Tickets : en-tête de marque, sans bouton de sortie (la barre de
  /// navigation est déjà là).
  tab,

  /// Écran de détail ouvert depuis l'accueil ou une notification : flèche de
  /// retour à la place de la marque.
  details,
}

/// Pass numérique du ticket : en-tête, numéro détachable, établissement, QR
/// signé par le serveur et progression en direct.
///
/// **Local d'abord.** Le pass s'affiche immédiatement avec le ticket tel qu'il
/// est enregistré sur le téléphone — établissement, service, numéro, QR,
/// dernière position connue — puis se met à jour quand le flux
/// `queueTrackingProvider` parle. Aucune valeur n'est inventée : une estimation
/// absente reste « Estimation en cours », et un QR non synchronisé reste un
/// état d'attente.
class TicketPass extends ConsumerStatefulWidget {
  const TicketPass({
    super.key,
    required this.ticket,
    this.variant = TicketPassVariant.issued,
  });

  final Ticket ticket;
  final TicketPassVariant variant;

  @override
  ConsumerState<TicketPass> createState() => _TicketPassState();
}

class _TicketPassState extends ConsumerState<TicketPass> {
  bool _cancelling = false;
  bool _resuming = false;

  Ticket get _ticket => widget.ticket;

  /// Un client déclaré absent peut encore demander à revenir dans la file.
  /// Le serveur décide seul de l'accepter : l'échec est donc affiché, jamais
  /// masqué derrière une position locale optimiste.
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

  /// Annulation confirmée : la place retourne dans la file et l'accueil
  /// redevient vide, prêt pour un nouveau ticket.
  Future<void> _cancel() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmCancelTicket(
      context,
      number: _ticket.number,
      ahead: _ticket.position > 0 ? _ticket.position - 1 : null,
    );
    if (!confirmed || !mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _cancelling = true);
    await ref.read(activeTicketProvider.notifier).cancelTicket();
    if (!mounted) {
      return;
    }
    setState(() => _cancelling = false);
    context.go(AppRoutes.home);
    messenger.showSnackBar(SnackBar(content: Text(l10n.detailsCancelled)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ticket = _ticket;

    // Fond clair volontairement distinct du blanc de la carte : les encoches
    // de perforation sont peintes de cette couleur et donnent l'illusion d'un
    // vrai coupon détachable, sans dépendance supplémentaire.
    final pageBackground = TondeColors.passBackground(theme.brightness);
    final cardColor = TondeColors.passCard(theme.brightness);
    final ink = TondeColors.passInk(theme.brightness);
    final outline = TondeColors.passOutline(theme.brightness);
    final blue = scheme.primary;
    final deepBlue = TondeColors.passDeepBlue(blue);

    final details = widget.variant == TicketPassVariant.details;

    // Un ticket pris hors ligne n'existe pas encore côté serveur : ouvrir son
    // flux temps réel ne produirait que des erreurs réseau. Le pass s'affiche
    // alors entièrement depuis le ticket local.
    final update = ticket.pendingSync
        ? null
        : ref.watch(queueTrackingProvider(QueueTrackingKey(ticket))).value;
    final snapshot = update?.snapshot;

    // Le flux peut être momentanément indisponible : on retombe sur l'état
    // enregistré du ticket, jamais sur une valeur par défaut optimiste. Un
    // ticket clos fait foi même si un dernier message de file arrive encore :
    // sinon un ticket déjà servi se réafficherait « En attente ».
    final status = effectiveQueueStatusOf(ticket, snapshot);
    final position = snapshot?.position ?? ticket.position;
    // Le flux fait foi même quand il dit « je ne sais pas » : une estimation
    // absente du flux n'est pas remplacée par l'ancienne valeur du ticket, qui
    // serait périmée (et souvent trop optimiste).
    final minutes = snapshot != null
        ? snapshot.estimatedMinutes
        : ticket.estimatedMinutes;
    final ahead = snapshot?.peopleAhead ?? (position > 1 ? position - 1 : 0);
    final total = snapshot?.totalInQueue ?? ticket.totalInQueue ?? 0;
    final counter = snapshot?.counterLabel ?? ticket.counterLabel;
    final payload = ticket.pendingSync
        ? null
        : (snapshot?.qrPayload ?? ticket.qrToken);

    final feedLabel = ticket.pendingSync
        ? l10n.trackingPendingTitle
        : switch (update?.source) {
            QueueFeedSource.live => l10n.passLive,
            QueueFeedSource.polling => l10n.trackingPolling,
            null => l10n.passOffline,
          };

    final topPadding = MediaQuery.of(context).padding.top;
    // L'en-tête de détail ne porte qu'une flèche de retour : il est plus court
    // que l'en-tête de marque, et la carte remonte d'autant.
    final headerHeight = topPadding + (details ? 196.0 : 232.0);
    final titleTop = topPadding + (details ? 76.0 : 116.0);
    final cardTop = topPadding + (details ? 128.0 : 166.0);
    final pauses = !ticket.isClosed
        ? snapshot?.pausedCounters ?? const <CounterPauseInfo>[]
        : const <CounterPauseInfo>[];
    final updatedAt = snapshot != null
        ? MaterialLocalizations.of(context).formatTimeOfDay(
            TimeOfDay.fromDateTime(snapshot.updatedAt.toLocal()),
            alwaysUse24HourFormat: true,
          )
        : null;
    // « Passage prévu vers 11:05 » : seulement en attente, et seulement à
    // partir d'une estimation du flux (jamais d'une valeur inventée).
    final clock = snapshot != null && status == QueueStatus.waiting
        ? EtaCountdown.clockTime(snapshot.etaStart, minutes)
        : null;
    final etaClock = clock == null
        ? null
        : MaterialLocalizations.of(context).formatTimeOfDay(
            TimeOfDay.fromDateTime(clock.toLocal()),
            alwaysUse24HourFormat: true,
          );

    return ColoredBox(
      color: pageBackground,
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: headerHeight,
            child: ClipPath(
              clipper: const _HeaderWaveClipper(),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [blue, deepBlue],
                  ),
                ),
              ),
            ),
          ),
          if (details)
            Positioned(
              top: topPadding + 8,
              left: 8,
              right: 20,
              child: _DetailsHeader(
                label: feedLabel,
                pending: ticket.pendingSync,
              ),
            )
          else
            Positioned(
              top: topPadding + 14,
              left: 20,
              right: 20,
              child: _BrandHeader(
                label: feedLabel,
                tagline: l10n.tagline,
                pending: ticket.pendingSync,
              ),
            ),
          Positioned(
            top: titleTop,
            left: 24,
            child: Text(
              l10n.passTitle,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 32,
                letterSpacing: -0.5,
              ),
            ),
          ),
          Positioned(
            top: cardTop,
            left: 0,
            right: 0,
            bottom: 0,
            child: _MaybeRefresh(
              // Un ticket pas encore confirmé par le serveur n'a rien à relire.
              enabled: !ticket.pendingSync,
              onRefresh: _refresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                // Column plutôt que ListView : le pass entier (QR, progression,
                // actions) reste dans l'arbre, ce qui évite qu'un test ou un
                // lecteur d'écran ne voie que la moitié supérieure du coupon.
                child: Column(
                  children: [
                  _PassCard(
                    ticket: ticket,
                    status: status,
                    payload: payload,
                    pageBackground: pageBackground,
                    cardColor: cardColor,
                    ink: ink,
                    outline: outline,
                    blue: blue,
                  ),
                  if (ticket.isClosed)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Card(
                        margin: EdgeInsets.zero,
                        color: cardColor,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            l10n.ticketServedNote,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    )
                  else ...[
                    // Annonce de l'agence à la salle : avant tout le reste,
                    // c'est ce qui peut changer ce que le client doit faire.
                    AgencyMessageBanner(
                      message: agencyMessageFor(ticket, snapshot),
                      agencyName: ticket.agencyName,
                    ),
                    if (ticket.issuedOnPaper) ...[
                      const SizedBox(height: 12),
                      _PaperTicketNote(cardColor: cardColor),
                    ],
                    for (final pause in pauses) ...[
                      const SizedBox(height: 12),
                      _CounterPauseNotice(pause: pause),
                    ],
                    const SizedBox(height: 14),
                    // Appelé, au guichet ou absent : plus de progression à
                    // montrer, seulement l'état exact et ce qu'il faut faire.
                    if (status != QueueStatus.waiting)
                      _StateCard(
                        status: status,
                        counter: counter,
                        cardColor: cardColor,
                        ink: ink,
                        outline: outline,
                      )
                    else
                      _ProgressCard(
                        next: !ticket.pendingSync && isNextInLine(status, position),
                        l10n: l10n,
                        theme: theme,
                        cardColor: cardColor,
                        ink: ink,
                        outline: outline,
                        blue: blue,
                        position: position,
                        ahead: ahead,
                        minutes: minutes,
                        total: total,
                        counter: counter,
                        snapshotEta: snapshot?.etaStart,
                        calledNumber: snapshot?.calledNumber,
                        etaClock: etaClock,
                      ),
                  ],
                  const SizedBox(height: 16),
                  // L'absence se lit avant le bouton : jusqu'à quand revenir,
                  // dernière chance, ou retour refusé par le serveur.
                  if (ticket.canResume || ticket.recoveryRefused) ...[
                    AbsentRecoveryNotice(ticket: ticket),
                    const SizedBox(height: 10),
                  ],
                  if (ticket.canResume) ...[
                    FilledButton.icon(
                      onPressed: _resuming ? null : _resume,
                      icon: _resuming
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.restart_alt),
                      label: Text(l10n.resumeTicket),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(TondeRadius.lg),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (widget.variant == TicketPassVariant.issued) ...[
                    FilledButton.icon(
                      onPressed: () => context.go(AppRoutes.home),
                      icon: const Icon(Icons.home_outlined),
                      label: Text(l10n.backToHome),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(TondeRadius.lg),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (ticket.isClosed)
                    OutlinedButton.icon(
                      onPressed: () => context.push(AppRoutes.organizations),
                      icon: const Icon(Icons.confirmation_number_outlined),
                      label: Text(l10n.heroCta),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(TondeRadius.lg),
                        ),
                      ),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: _cancelling ? null : _cancel,
                      icon: _cancelling
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.close),
                      label: Text(l10n.detailsCancel),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        foregroundColor: scheme.primary,
                        side: BorderSide(color: scheme.primary, width: 1.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(TondeRadius.lg),
                        ),
                      ),
                    ),
                  if (updatedAt != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(
                        l10n.trackingUpdatedAt(updatedAt),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Glisser vers le bas : relit le ticket au serveur et rouvre le flux.
  ///
  /// L'écran ne se vide jamais pendant ce temps — il garde la dernière valeur
  /// connue, locale ou reçue, jusqu'à la réponse.
  Future<void> _refresh() async {
    ref.invalidate(queueTrackingProvider(QueueTrackingKey(_ticket)));
    await ref.read(activeTicketProvider.notifier).refreshFromServer();
  }
}

/// Ajoute le rafraîchissement par glissement sur l'écran de détail seulement.
class _MaybeRefresh extends StatelessWidget {
  const _MaybeRefresh({
    required this.enabled,
    required this.onRefresh,
    required this.child,
  });

  final bool enabled;
  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!enabled) {
      return child;
    }
    return RefreshIndicator(onRefresh: onRefresh, child: child);
  }
}

/// En-tête de l'écran de détail : retour à gauche, état du flux à droite.
///
/// Ni logo, ni nom, ni slogan : le client sait où il est, la marque a déjà été
/// montrée au moment de la prise de ticket.
class _DetailsHeader extends StatelessWidget {
  const _DetailsHeader({required this.label, required this.pending});

  final String label;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: const BackButtonIcon(),
          color: Colors.white,
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          // Ouvert depuis une notification, l'écran n'a rien derrière lui :
          // le retour mène alors à l'accueil plutôt que de fermer l'app.
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.home),
        ),
        const Spacer(),
        _FeedPill(label: label, pending: pending),
      ],
    );
  }
}

/// Pastille « En direct / Mode secours / Hors ligne ».
class _FeedPill extends StatelessWidget {
  const _FeedPill({required this.label, required this.pending});

  final String label;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(TondeRadius.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: pending
                  ? TondeColors.passDotPending
                  : TondeColors.passDotLive,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Guichet en pause, avec son heure de reprise quand le serveur la donne.
class _CounterPauseNotice extends StatelessWidget {
  const _CounterPauseNotice({required this.pause});

  final CounterPauseInfo pause;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final until = pause.pausedUntil;
    // L'échéance arrive en UTC : sans conversion, un client de Bujumbura lirait
    // « jusqu'à 12:45 » pour une reprise à 14:45 et se présenterait trop tard.
    final text = until == null
        ? l10n.trackingCounterPaused(pause.name)
        : l10n.trackingCounterPausedUntil(
            pause.name,
            MaterialLocalizations.of(context).formatTimeOfDay(
              TimeOfDay.fromDateTime(until.toLocal()),
              alwaysUse24HourFormat: true,
            ),
          );
    final color = Theme.of(context).colorScheme.tertiary;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(TondeRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Icon(Icons.pause_circle_outline, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({
    required this.label,
    required this.tagline,
    required this.pending,
  });

  final String label;
  final String tagline;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(11),
          child: Image.asset(
            'assets/images/app_logo.png',
            width: 44,
            height: 44,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TONDE',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.8,
                ),
              ),
              Text(
                tagline,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.88),
                ),
              ),
            ],
          ),
        ),
        _FeedPill(label: label, pending: pending),
      ],
    );
  }
}

class _PassCard extends StatelessWidget {
  const _PassCard({
    required this.ticket,
    required this.status,
    required this.payload,
    required this.pageBackground,
    required this.cardColor,
    required this.ink,
    required this.outline,
    required this.blue,
  });

  final Ticket ticket;
  final QueueStatus status;
  final String? payload;
  final Color pageBackground;
  final Color cardColor;
  final Color ink;
  final Color outline;
  final Color blue;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final statusColor = status == QueueStatus.waiting
        ? blue
        : QueueStatusBadge.colorFor(status);
    final formattedTime = ticket.issuedAt == null
        ? null
        : MaterialLocalizations.of(context).formatTimeOfDay(
            TimeOfDay.fromDateTime(ticket.issuedAt!.toLocal()),
            alwaysUse24HourFormat: true,
          );

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 26, 16, 10),
            child: Text(
              ticket.number,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineLarge?.copyWith(
                color: ink,
                fontSize: 48,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
                // Pas de chiffres tabulaires ici : avec Inter, ils élargissent
                // le tiret (« A - 042 ») et le numéro ne change jamais.
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(TondeRadius.pill),
              ),
              child: Text(
                queueStatusLabelOf(l10n, status).toUpperCase(),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                ),
              ),
            ),
          ),
          _Perforation(background: pageBackground, line: outline),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: blue.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(TondeRadius.md),
                  ),
                  child: Icon(
                    Icons.account_balance_outlined,
                    color: blue,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${ticket.organizationName} • ${ticket.agencyName}',
                        maxLines: 2,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (ticket.serviceName != null &&
                          ticket.serviceName!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            ticket.serviceName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (ticket.pendingSync) const PendingSyncChip(),
              ],
            ),
          ),
          if (formattedTime != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
              child: Row(
                children: [
                  Icon(
                    Icons.schedule_outlined,
                    size: 19,
                    color: blue.withValues(alpha: 0.85),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    l10n.passTakenAt(formattedTime),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            )
          else
            const SizedBox(height: 14),
          _Perforation(background: pageBackground, line: outline),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: payload == null || payload!.isEmpty
                ? Column(
                    children: [
                      Container(
                        width: 132,
                        height: 132,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          ticket.pendingSync
                              ? Icons.cloud_off_outlined
                              : Icons.qr_code_2,
                          size: 44,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (ticket.pendingSync)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                          child: Text(
                            l10n.passPendingQr,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                    ],
                  )
                : _TappableQr(payload: payload!, ticketNumber: ticket.number),
          ),
        ],
      ),
    );
  }
}

/// QR du pass : un toucher l'ouvre en plein écran pour le scan au guichet.
class _TappableQr extends StatelessWidget {
  const _TappableQr({required this.payload, required this.ticketNumber});

  final String payload;
  final String ticketNumber;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: l10n.passQrEnlarge,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(TondeRadius.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => showQrFullscreen(
            context,
            payload: payload,
            ticketNumber: ticketNumber,
          ),
          // Le libellé « Agrandir le QR code » suffit : le dessin du QR n'a
          // rien à lire pour un lecteur d'écran.
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Hero(
                    tag: qrHeroTag(ticketNumber),
                    child: QrImageView(
                      data: payload,
                      version: QrVersions.auto,
                      size: 132,
                      padding: EdgeInsets.zero,
                      backgroundColor: Colors.white,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: Colors.black,
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  // Indice discret : ce QR s'agrandit.
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(TondeRadius.sm),
                      ),
                      child: const Icon(
                        Icons.open_in_full,
                        size: 14,
                        color: Colors.white,
                      ),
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

/// État d'un ticket qui n'attend plus : appelé, au guichet, absent.
///
/// Remplace la carte de progression, qui n'a plus de sens une fois le client
/// sorti de la file : « 0 personne devant vous · Bientôt votre tour » à un
/// client déjà appelé est exactement le genre d'écart qui fait rater son tour.
class _StateCard extends StatelessWidget {
  const _StateCard({
    required this.status,
    required this.counter,
    required this.cardColor,
    required this.ink,
    required this.outline,
  });

  final QueueStatus status;
  final String? counter;
  final Color cardColor;
  final Color ink;
  final Color outline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = QueueStatusBadge.colorFor(status);
    final detail = ticketStateDetailOf(l10n, status, counter: counter);
    final atCounter =
        status == QueueStatus.called || status == QueueStatus.inService;
    final icon = switch (status) {
      QueueStatus.called => Icons.campaign_outlined,
      QueueStatus.inService => Icons.support_agent_outlined,
      QueueStatus.absent => Icons.person_off_outlined,
      QueueStatus.waiting => Icons.hourglass_top_rounded,
      QueueStatus.done => Icons.check_circle_outline,
    };

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: outline),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 22, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  activeTicketHeadlineOf(l10n, status, position: 0),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (detail != null) ...[
            const SizedBox(height: 10),
            Text(
              detail,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (atCounter) ...[
            const SizedBox(height: 14),
            Divider(height: 1, color: outline),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.storefront_outlined, size: 20, color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.passDesk,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Flexible(
                  child: Text(
                    counter ?? l10n.stateCounterOnScreen,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    this.next = false,
    required this.l10n,
    required this.theme,
    required this.cardColor,
    required this.ink,
    required this.outline,
    required this.blue,
    required this.position,
    required this.ahead,
    required this.minutes,
    required this.total,
    required this.counter,
    required this.snapshotEta,
    this.calledNumber,
    this.etaClock,
  });

  final AppLocalizations l10n;
  final ThemeData theme;
  final Color cardColor;
  final Color ink;
  final Color outline;
  final Color blue;
  final int position;
  final int ahead;
  final int? minutes;
  final int total;
  final String? counter;
  final DateTime? snapshotEta;

  /// Numéro servi en ce moment.
  final String? calledNumber;

  /// Heure de passage approximative, déjà formatée (« 11:05 »), ou null.
  final String? etaClock;

  /// Personne devant le client : il est le prochain appelé.
  final bool next;

  @override
  Widget build(BuildContext context) {
    final called = calledNumber;
    final clock = etaClock;
    final progress = total > 0 && position > 0
        ? ((total - position) / total).clamp(0.0, 1.0).toDouble()
        : 0.0;

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: outline),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.passProgressTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                color: ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(TondeRadius.pill),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: blue.withValues(alpha: 0.14),
                color: blue,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Metric(
                    icon: Icons.groups_outlined,
                    value: '$ahead',
                    label: l10n.peopleAhead,
                    color: ink,
                    blue: blue,
                  ),
                ),
                Container(width: 1, height: 46, color: outline),
                Expanded(
                  child: _Metric(
                    icon: Icons.schedule_outlined,
                    valueWidget: next
                        ? Text(
                            l10n.stateNext,
                            maxLines: 1,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: QueueStatusBadge.colorFor(
                                QueueStatus.called,
                              ),
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                            ),
                          )
                        : minutes == null || snapshotEta == null
                        ? null
                        : EtaCountdown(
                            minutes: minutes,
                            since: snapshotEta!,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: ink,
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                            ),
                          ),
                    fallback: minutes == null
                        ? l10n.trackingEtaUnavailable
                        : l10n.trackingMinutesValue(minutes!),
                    label: l10n.trackingWaitTime,
                    color: ink,
                    blue: blue,
                  ),
                ),
                Container(width: 1, height: 46, color: outline),
                Expanded(
                  child: Column(
                    children: [
                      Icon(Icons.desktop_windows_outlined, size: 20, color: blue),
                      const SizedBox(height: 3),
                      Text(
                        counter ?? l10n.passDeskPending,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: blue.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(TondeRadius.pill),
                        ),
                        child: Text(
                          counter == null
                              ? l10n.passAwaitingCall
                              : l10n.passDesk,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: blue,
                            fontWeight: FontWeight.w600,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (clock != null) ...[
              const SizedBox(height: 14),
              Divider(height: 1, color: outline),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.event_available_outlined, size: 20, color: blue),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.passEtaClock(clock),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (called != null && called.isNotEmpty) ...[
              const SizedBox(height: 14),
              Divider(height: 1, color: outline),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.campaign_outlined, size: 20, color: blue),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.detailsCalledNumber,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Text(
                    called,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.icon,
    required this.label,
    required this.color,
    required this.blue,
    this.value,
    this.valueWidget,
    this.fallback,
  });

  final IconData icon;
  final String? value;
  final Widget? valueWidget;
  final String? fallback;
  final String label;
  final Color color;
  final Color blue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Icon(icon, size: 20, color: blue),
        const SizedBox(height: 3),
        // Une ligne, réduite si besoin : « Bientôt votre tour » cassait la
        // rangée des trois mesures sur deux hauteurs.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child:
                valueWidget ??
                Text(
                  value ?? fallback ?? '',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

/// Trait pointillé et deux demi-cercles de la couleur du fond : la carte
/// paraît physiquement perforée de part et d'autre, comme un ticket de caisse.
class _Perforation extends StatelessWidget {
  const _Perforation({required this.background, required this.line});

  final Color background;
  final Color line;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 18,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: -9,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(color: background, shape: BoxShape.circle),
            ),
          ),
          Positioned(
            right: -9,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(color: background, shape: BoxShape.circle),
            ),
          ),
          CustomPaint(
            size: const Size(double.infinity, 1),
            painter: _DashedLinePainter(line),
          ),
        ],
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    var x = 12.0;
    while (x < size.width - 12) {
      canvas.drawLine(Offset(x, 0.5), Offset(x + 5, 0.5), paint);
      x += 9;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Vague en bas de l'en-tête bleu, pour que la carte vienne se poser dessus.
class _HeaderWaveClipper extends CustomClipper<Path> {
  const _HeaderWaveClipper();

  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(0, 0)
      ..lineTo(0, size.height - 34)
      ..quadraticBezierTo(
        size.width * 0.42,
        size.height + 36,
        size.width,
        size.height - 48,
      )
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldDelegate) => false;
}

/// Rappel discret pour un ticket imprimé puis rattaché au compte.
class _PaperTicketNote extends StatelessWidget {
  const _PaperTicketNote({required this.cardColor});

  final Color cardColor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: cardColor,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l10n.paperTicketNote,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
