import 'dart:async';

import 'package:flutter/material.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Ce qu'un client absent doit savoir pour agir, au bon moment.
///
///  * jusqu'à quand il peut revenir en file — l'heure **et** le temps qui
///    reste, qui défile à la seconde : une heure écrite se lit une fois, un
///    compte à rebours se remarque ;
///  * s'il s'agit de sa dernière chance (une nouvelle absence annulera le
///    ticket) ;
///  * ou, si le serveur refuse déjà le retour, qu'il ne lui reste qu'à
///    annuler pour reprendre un ticket.
///
/// Toutes ces valeurs viennent du serveur (`recovery_expires_at`,
/// `recovery_allowed`, `missed_count`, `missed_limit`) : rien n'est déduit.
class AbsentRecoveryNotice extends StatefulWidget {
  const AbsentRecoveryNotice({required this.ticket, this.now, super.key});

  final Ticket ticket;

  /// Horloge injectable, pour les tests.
  final DateTime Function()? now;

  @override
  State<AbsentRecoveryNotice> createState() => _AbsentRecoveryNoticeState();
}

class _AbsentRecoveryNoticeState extends State<AbsentRecoveryNotice> {
  Timer? _ticker;

  DateTime _now() => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant AbsentRecoveryNotice oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTicker();
  }

  /// Le minuteur ne tourne que tant qu'il reste du temps à afficher.
  void _syncTicker() {
    final deadline = widget.ticket.recoveryExpiresAt;
    final running =
        !widget.ticket.recoveryRefused &&
        deadline != null &&
        deadline.isAfter(_now());
    if (running && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) {
          return;
        }
        setState(() {});
        final end = widget.ticket.recoveryExpiresAt;
        if (end == null || !end.isAfter(_now())) {
          _ticker?.cancel();
          _ticker = null;
        }
      });
    } else if (!running) {
      _ticker?.cancel();
      _ticker = null;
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
    final scheme = theme.colorScheme;
    final ticket = widget.ticket;
    final deadline = ticket.recoveryExpiresAt;

    final String headline;
    String? countdown;
    String? warning;
    if (ticket.recoveryRefused) {
      headline = l10n.absentRecoveryRefused;
    } else {
      // L'échéance arrive en UTC : sans conversion, un client de Bujumbura
      // lirait une heure décalée de deux heures et se présenterait trop tard.
      headline = deadline == null
          ? l10n.trackingStatusAbsent
          : l10n.ticketAbsentNote(
              MaterialLocalizations.of(
                context,
              ).formatTimeOfDay(TimeOfDay.fromDateTime(deadline.toLocal())),
            );
      if (deadline != null) {
        final left = deadline.difference(_now());
        if (!left.isNegative) {
          countdown = l10n.absentTimeLeft(_format(left));
        }
      }
      if (ticket.isLastChance) {
        warning = l10n.absentLastChance;
      }
    }

    final ink = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onErrorContainer,
      fontWeight: FontWeight.w600,
    );

    return Semantics(
      container: true,
      child: Container(
        key: const ValueKey('absent-recovery-notice'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: scheme.errorContainer.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(TondeRadius.md),
          border: Border.all(color: scheme.error.withValues(alpha: 0.25)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              ticket.recoveryRefused
                  ? Icons.block_outlined
                  : Icons.person_off_outlined,
              size: 18,
              color: scheme.error,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(headline, style: ink),
                  if (countdown != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      countdown,
                      style: ink?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                  if (warning != null) ...[
                    const SizedBox(height: 4),
                    Text(warning, style: ink),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// « 12:04 », ou « 1:02:09 » au-delà d'une heure.
  static String _format(Duration left) {
    final hours = left.inHours;
    final minutes = left.inMinutes.remainder(60);
    final seconds = left.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0
        ? '$hours:${minutes.toString().padLeft(2, '0')}:$seconds'
        : '$minutes:$seconds';
  }
}
