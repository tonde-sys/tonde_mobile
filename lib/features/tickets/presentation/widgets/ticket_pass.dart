import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/features/dashboard/presentation/widgets/pending_sync_chip.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/presentation/controllers/ticket_controller.dart';
import 'package:tonde/features/tickets/presentation/ticket_error_message.dart';
import 'package:tonde/features/tickets/presentation/ticket_status_display.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';
import 'package:tonde/features/tracking/domain/queue_tracking_service.dart';
import 'package:tonde/features/tracking/presentation/controllers/queue_tracking_controller.dart';
import 'package:tonde/features/tracking/presentation/widgets/eta_countdown.dart';
import 'package:tonde/features/tracking/presentation/widgets/queue_status_badge.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Pass numérique du ticket : en-tête TONDE, numéro détachable, établissement,
/// QR signé par le serveur et progression en direct.
///
/// Toutes les valeurs viennent du ticket et du flux `queueTrackingProvider` :
/// position, personnes devant, ETA datée par le serveur, guichet et QR. Aucune
/// valeur n'est inventée localement — une estimation absente reste « Estimation
/// en cours », et un QR non synchronisé reste un état d'attente.
class TicketPass extends ConsumerStatefulWidget {
  const TicketPass({super.key, required this.ticket});

  final Ticket ticket;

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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.detailsCancelTitle(_ticket.number)),
        content: Text(l10n.detailsCancelBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.detailsCancelKeep),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            child: Text(l10n.detailsCancelConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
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
    final isDark = theme.brightness == Brightness.dark;
    final ticket = _ticket;

    // Fond clair deliberately distinct du blanc de la carte : les encoches de
    // perforation sont peintes de cette couleur et donnent l'illusion d'un vrai
    // coupon détachable, sans dépendance supplémentaire.
    final pageBackground = isDark
        ? const Color(0xFF0F172A)
        : const Color(0xFFEFF4FF);
    final cardColor = isDark ? const Color(0xFF172033) : Colors.white;
    final ink = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF192B55);
    final outline = isDark ? const Color(0xFF334155) : const Color(0xFFDCE5F5);
    final blue = scheme.primary;
    final deepBlue = Color.lerp(blue, const Color(0xFF0B1E5B), 0.38)!;

    final updateAsync = ref.watch(
      queueTrackingProvider(QueueTrackingKey(ticket)),
    );
    final update = updateAsync.value;
    final snapshot = update?.snapshot;

    // Le flux peut être momentanément indisponible : on retombe sur l'état
    // enregistré du ticket, jamais sur une valeur par défaut optimiste. Un
    // ticket clos fait foi même si un dernier message de file arrive encore :
    // sinon un ticket déjà servi se réafficherait « En attente ».
    final status = ticket.isClosed
        ? QueueStatus.done
        : (snapshot?.status ?? queueStatusOf(ticket.status));
    final position = snapshot?.position ?? ticket.position;
    final minutes = snapshot?.estimatedMinutes ?? ticket.estimatedMinutes;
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
            QueueFeedSource.cached => l10n.trackingCached,
            null => l10n.passOffline,
          };

    final topPadding = MediaQuery.of(context).padding.top;
    final headerHeight = topPadding + 232.0;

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
            top: topPadding + 116,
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
            top: topPadding + 166,
            left: 0,
            right: 0,
            bottom: 0,
            child: SingleChildScrollView(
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
                    const SizedBox(height: 14),
                    _ProgressCard(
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
                    ),
                  ],
                  const SizedBox(height: 16),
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
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  FilledButton.icon(
                    onPressed: () => context.push(AppRoutes.queueTracking),
                    icon: const Icon(Icons.visibility_outlined),
                    label: Text(l10n.passViewDetails),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (ticket.isClosed)
                    OutlinedButton.icon(
                      onPressed: () => context.push(AppRoutes.organizations),
                      icon: const Icon(Icons.confirmation_number_outlined),
                      label: Text(l10n.heroCta),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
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
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                ],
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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(999),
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
                      ? const Color(0xFFFFD98A)
                      : const Color(0xFF4ADE80),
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
        ),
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
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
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
                    borderRadius: BorderRadius.circular(12),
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
                : Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: QrImageView(
                      data: payload!,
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
          ),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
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

  @override
  Widget build(BuildContext context) {
    final progress = total > 0 && position > 0
        ? ((total - position) / total).clamp(0.0, 1.0).toDouble()
        : 0.0;

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: outline),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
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
              borderRadius: BorderRadius.circular(999),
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
                    valueWidget: minutes == null || snapshotEta == null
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
                      Icon(
                        Icons.desktop_windows_outlined,
                        size: 20,
                        color: blue,
                      ),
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
                          borderRadius: BorderRadius.circular(999),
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
        valueWidget ??
            Text(
              value ?? fallback ?? '',
              textAlign: TextAlign.center,
              maxLines: 1,
              style: theme.textTheme.titleMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 17,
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
              decoration: BoxDecoration(
                color: background,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: -9,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: background,
                shape: BoxShape.circle,
              ),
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
