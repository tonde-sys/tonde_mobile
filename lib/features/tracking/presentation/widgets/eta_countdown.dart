import 'dart:async';

import 'package:flutter/material.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Compte à rebours de l'attente estimée, en `mm:ss`.
///
/// L'écran n'affichait qu'un nombre de minutes figé (« 4 min ») envoyé par le
/// serveur. Relu une fois, il ne bougeait plus jusqu'au prochain message du
/// flux — le client avait l'impression qu'aucune estimation n'existait.
///
/// Le point de départ est l'heure de calcul envoyée par le serveur
/// (`eta_calculated_at`), pas l'heure de réception : un message reçu en retard
/// ne peut pas allonger l'attente annoncée. Quand le serveur n'envoie pas cette
/// date (version ancienne), on utilise l'heure de réception du snapshot.
///
/// Zéro n'est **jamais** affiché comme `00:00` : une estimation à zéro minute
/// signifie « vous êtes le prochain », pas « votre tour est passé depuis une
/// minute ». On le dit avec des mots.
class EtaCountdown extends StatefulWidget {
  const EtaCountdown({
    super.key,
    required this.minutes,
    required this.since,
    this.style,
    this.textAlign,
  });

  /// Estimation du serveur, en minutes. Null = pas de prévision fiable.
  final int? minutes;

  /// Instant de référence (calcul du serveur, ou réception du snapshot).
  final DateTime since;

  final TextStyle? style;
  final TextAlign? textAlign;

  /// Formate un reste de temps sans jamais produire de valeur négative.
  ///
  /// Au-delà d'une heure on garde les heures : `61 min` est illisible en
  /// `61:00`, et un client qui attend une heure mérite de le voir.
  static String format(Duration remaining) {
    // Arrondi vers le haut : dès réception, une estimation de 4 minutes doit
    // lire « 04:00 », pas « 03:59 » — le serveur n'a pas encore perdu une
    // seconde de l'attente annoncée.
    final seconds = remaining.inMilliseconds <= 0
        ? 0
        : (remaining.inMilliseconds / 1000).ceil();
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final secs = seconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = secs.toString().padLeft(2, '0');
    return hours > 0
        ? '${hours.toString().padLeft(2, '0')}:$mm:$ss'
        : '$mm:$ss';
  }

  /// Heure de passage approximative, arrondie aux 5 minutes **supérieures**.
  ///
  /// « vers 11:05 » se retient mieux qu'un compte à rebours, et permet de
  /// s'éloigner sans regarder l'écran. L'arrondi est volontairement vers le
  /// haut : arriver un peu en avance coûte moins que rater son tour. Sous
  /// [minimumMinutes] minutes, une heure n'apporte rien (« dans un instant ») :
  /// null.
  static DateTime? clockTime(
    DateTime since,
    int? minutes, {
    int minimumMinutes = 5,
  }) {
    if (minutes == null || minutes < minimumMinutes) {
      return null;
    }
    final raw = since.add(Duration(minutes: minutes));
    final epochMinutes = (raw.millisecondsSinceEpoch / 60000).ceil();
    final rounded = ((epochMinutes + 4) ~/ 5) * 5;
    return DateTime.fromMillisecondsSinceEpoch(rounded * 60000);
  }

  @override
  State<EtaCountdown> createState() => _EtaCountdownState();
}

class _EtaCountdownState extends State<EtaCountdown> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _tickIfNeeded();
  }

  @override
  void didUpdateWidget(covariant EtaCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Une nouvelle estimation arrive : on redessine tout de suite, sans
    // attendre la prochaine seconde, pour ne pas afficher l'ancien compte.
    if (oldWidget.minutes != widget.minutes ||
        oldWidget.since != widget.since) {
      _tickIfNeeded();
    }
  }

  void _tickIfNeeded() {
    if ((widget.minutes ?? 0) <= 0) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final minutes = widget.minutes;
    final theme = Theme.of(context);
    // Chiffres à largeur fixe : sans cela, le « 1 » plus étroit que le « 8 »
    // fait danser toute la ligne à chaque seconde.
    final style = (widget.style ?? theme.textTheme.titleMedium)?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    if (minutes == null) {
      return Text(
        l10n.trackingEtaUnavailable,
        style: style,
        textAlign: widget.textAlign,
      );
    }
    if (minutes <= 0) {
      return Text(
        l10n.trackingEtaSoon,
        style: style,
        textAlign: widget.textAlign,
      );
    }

    final remaining = widget.since.add(Duration(minutes: minutes)).difference(
      DateTime.now(),
    );
    if (remaining <= Duration.zero) {
      return Text(
        l10n.trackingEtaSoon,
        style: style,
        textAlign: widget.textAlign,
      );
    }
    return Text(
      EtaCountdown.format(remaining),
      style: style,
      textAlign: widget.textAlign,
      semanticsLabel: l10n.trackingWaitTime,
    );
  }
}
