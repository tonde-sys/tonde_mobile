import 'dart:async';

import 'package:flutter/material.dart';
import 'package:tonde/app/theme/tonde_colors.dart';
import 'package:tonde/app/theme/tonde_motion.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/features/tickets/domain/entities/agency_message.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Message de l'agence à afficher pour [ticket], ou null.
///
/// Le flux fait foi dès qu'il s'est prononcé (y compris pour dire « plus de
/// message ») ; sinon on lit la copie gardée avec le ticket, ce qui rend le
/// message visible dès l'ouverture, hors ligne compris. Un message expiré
/// n'est jamais montré, d'où qu'il vienne.
AgencyMessage? agencyMessageFor(
  Ticket ticket,
  QueueSnapshot? snapshot, {
  DateTime? now,
}) {
  if (ticket.isClosed) {
    return null;
  }
  final message = snapshot != null && snapshot.agencyMessageKnown
      ? snapshot.agencyMessage
      : (snapshot?.agencyMessage ?? ticket.agencyMessage);
  if (message == null || !message.isActiveAt(now ?? DateTime.now())) {
    return null;
  }
  return message;
}

/// Bandeau « Message de l'agence ».
///
/// Couleur et icône suivent l'importance choisie par le superviseur ; le texte
/// est lu par le lecteur d'écran dès qu'il apparaît. Le bandeau disparaît de
/// lui-même à l'expiration annoncée par le serveur, sans attendre un message.
class AgencyMessageBanner extends StatefulWidget {
  const AgencyMessageBanner({
    super.key,
    required this.message,
    required this.agencyName,
  });

  final AgencyMessage? message;
  final String agencyName;

  @override
  State<AgencyMessageBanner> createState() => _AgencyMessageBannerState();
}

class _AgencyMessageBannerState extends State<AgencyMessageBanner> {
  Timer? _expiry;

  @override
  void initState() {
    super.initState();
    _scheduleExpiry();
  }

  @override
  void didUpdateWidget(AgencyMessageBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.message != widget.message) {
      _scheduleExpiry();
    }
  }

  void _scheduleExpiry() {
    _expiry?.cancel();
    _expiry = null;
    final end = widget.message?.expiresAt;
    if (end == null) {
      return;
    }
    final left = end.difference(DateTime.now());
    if (left.isNegative) {
      return;
    }
    // +1 s : on repasse juste APRÈS l'échéance, pas une microseconde avant.
    _expiry = Timer(left + const Duration(seconds: 1), () {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _expiry?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final visible = message != null && message.isActiveAt(DateTime.now());
    return AnimatedSize(
      duration: TondeMotion.medium,
      alignment: Alignment.topCenter,
      child: visible
          ? _Banner(
              key: ValueKey(message.id),
              message: message,
              agencyName: widget.agencyName,
            )
          : const SizedBox(width: double.infinity),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    super.key,
    required this.message,
    required this.agencyName,
  });

  final AgencyMessage message;
  final String agencyName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (background, foreground, icon) = switch (message.level) {
      AgencyMessageLevel.info => (
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
        Icons.campaign_outlined,
      ),
      AgencyMessageLevel.warning => (
        TondeColors.warning.withValues(alpha: 0.16),
        theme.brightness == Brightness.dark
            ? scheme.onSurface
            : TondeColors.warning,
        Icons.warning_amber_rounded,
      ),
      AgencyMessageLevel.urgent => (
        scheme.errorContainer,
        scheme.onErrorContainer,
        Icons.priority_high_rounded,
      ),
    };
    final sentAt = message.sentAt;
    final time = sentAt == null
        ? null
        : MaterialLocalizations.of(context).formatTimeOfDay(
            TimeOfDay.fromDateTime(sentAt.toLocal()),
            alwaysUse24HourFormat: true,
          );
    final title = agencyName.isEmpty
        ? l10n.agencyMessageTitle
        : l10n.agencyMessageFrom(agencyName);

    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(TondeRadius.lg),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: foreground),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    time == null ? title : '$title · $time',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message.text,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: foreground,
                      fontWeight: message.level == AgencyMessageLevel.urgent
                          ? FontWeight.w600
                          : FontWeight.w500,
                    ),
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
