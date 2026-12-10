import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tonde/app/theme/tonde_colors.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/features/tickets/presentation/controllers/ticket_controller.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';
import 'package:tonde/features/tracking/presentation/controllers/queue_tracking_controller.dart';
import 'package:tonde/features/tracking/presentation/widgets/eta_countdown.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Pose l'écran d'appel par-dessus toute l'application.
///
/// Monté dans le `builder` de `MaterialApp`, au-dessus du routeur : l'appel
/// au guichet s'affiche quel que soit l'écran ouvert — accueil, réglages,
/// assistance — sans que chaque page ait à y penser.
///
/// L'écran n'a **pas** de bouton de fermeture (décision D-b, overlay non
/// dissipable) : il disparaît de lui-même dès que le ticket quitte l'état
/// « appelé » — pris en charge, terminé, absent ou annulé. Un client qui
/// pourrait le masquer par mégarde risquerait justement de rater son tour.
class CallTakeoverHost extends ConsumerWidget {
  const CallTakeoverHost({
    required this.child,
    this.backButtonDispatcher,
    super.key,
  });

  final Widget child;

  /// Dispatcher du bouton retour du routeur de l'application.
  ///
  /// L'hôte vit au-dessus du routeur : sans ce lien, le bouton retour Android
  /// dépilerait la page cachée sous l'écran d'appel — ou fermerait
  /// l'application depuis l'accueil — pendant que le client cherche son
  /// guichet. Null dans les tests qui n'ont pas de routeur.
  final BackButtonDispatcher? backButtonDispatcher;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = _calledSnapshot(ref);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Tant que l'écran d'appel est affiché, le contenu dessous ne doit
        // être ni lu par le lecteur d'écran ni touché par erreur.
        ExcludeSemantics(excluding: snapshot != null, child: child),
        AnimatedSwitcher(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 280),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1).animate(animation),
              child: child,
            ),
          ),
          child: snapshot == null
              ? const SizedBox.shrink(key: ValueKey('call-takeover-off'))
              : CallTakeover(
                  key: const ValueKey('call-takeover'),
                  snapshot: snapshot,
                  backButtonDispatcher: backButtonDispatcher,
                ),
        ),
      ],
    );
  }

  /// Le snapshot du ticket actif, seulement quand il est appelé.
  ///
  /// Le flux est celui déjà ouvert par le veilleur de notifications : regarder
  /// le même `queueTrackingProvider` n'ouvre aucune connexion de plus.
  static QueueSnapshot? _calledSnapshot(WidgetRef ref) {
    final ticket = ref.watch(activeTicketProvider).value;
    if (ticket == null) {
      return null;
    }
    final snapshot = ref
        .watch(queueTrackingProvider(QueueTrackingKey(ticket)))
        .value
        ?.snapshot;
    if (snapshot == null || snapshot.status != QueueStatus.called) {
      return null;
    }
    return snapshot;
  }
}

/// Écran plein « C'est votre tour ».
///
/// Lisible à bout de bras, dans une salle bruyante : numéro en très grand,
/// guichet, QR prêt à être scanné, et le temps restant pour se présenter
/// quand le serveur l'a donné.
class CallTakeover extends StatefulWidget {
  const CallTakeover({
    required this.snapshot,
    this.backButtonDispatcher,
    super.key,
  });

  final QueueSnapshot snapshot;

  /// Voir [CallTakeoverHost.backButtonDispatcher].
  final BackButtonDispatcher? backButtonDispatcher;

  @override
  State<CallTakeover> createState() => _CallTakeoverState();
}

class _CallTakeoverState extends State<CallTakeover> {
  ChildBackButtonDispatcher? _back;

  @override
  void initState() {
    super.initState();
    // Écran non dissipable (D-b) : le bouton retour est absorbé tant qu'il est
    // affiché. Le dispatcher enfant prend la priorité sur celui du routeur, qui
    // ne voit donc jamais l'appui ; il la rend à la fermeture.
    final parent = widget.backButtonDispatcher;
    if (parent != null) {
      _back = parent.createChildBackButtonDispatcher()
        ..addCallback(_absorbBack)
        ..takePriority();
    }
    // Une vibration franche à l'apparition : le téléphone est souvent dans
    // une poche ou un sac, le son peut être coupé.
    unawaited(HapticFeedback.heavyImpact());
  }

  @override
  void dispose() {
    // Retirer le dernier rappel fait aussi oublier l'enfant par son parent.
    _back?.removeCallback(_absorbBack);
    super.dispose();
  }

  Future<bool> _absorbBack() {
    // Un petit rappel physique plutôt qu'un retour silencieusement ignoré.
    unawaited(HapticFeedback.selectionClick());
    return SynchronousFuture<bool>(true);
  }

  @override
  void didUpdateWidget(CallTakeover oldWidget) {
    super.didUpdateWidget(oldWidget);
    // L'avertissement d'absence mérite sa propre secousse : il reste environ
    // une minute avant de perdre son tour.
    if (widget.snapshot.absentWarning && !oldWidget.snapshot.absentWarning) {
      unawaited(HapticFeedback.vibrate());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final snapshot = widget.snapshot;
    final blue = scheme.primary;
    final deepBlue = TondeColors.passDeepBlue(blue);
    final counter = snapshot.counterLabel;
    final qr = snapshot.qrPayload;
    final deadline = snapshot.presentBefore;

    // `AnimatedSwitcher` pose ses enfants avec des contraintes lâches : sans
    // `SizedBox.expand`, le dégradé se réduirait à la taille du contenu au
    // lieu de recouvrir tout l'écran.
    return SizedBox.expand(
      child: Material(
        type: MaterialType.transparency,
        child: BlockSemantics(
          child: DecoratedBox(
            // Même dégradé que l'en-tête du ticket : le client reconnaît
            // immédiatement « son » ticket, en plus grand.
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [blue, deepBlue],
              ),
            ),
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 56,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (snapshot.absentWarning) ...[
                          _AbsentWarningBanner(counter: counter),
                          const SizedBox(height: 24),
                        ],
                        const Icon(
                          Icons.notifications_active_rounded,
                          size: 44,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 12),
                        Semantics(
                          header: true,
                          liveRegion: true,
                          child: Text(
                            l10n.trackingCalledBanner,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          l10n.ticketNumberLabel,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            snapshot.ticketNumber,
                            style: Theme.of(context).textTheme.displayLarge
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.5,
                                ),
                          ),
                        ),
                        if (counter != null && counter.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          _CounterPill(label: counter),
                        ],
                        if (deadline != null) ...[
                          const SizedBox(height: 20),
                          _PresentCountdown(
                            deadline: deadline,
                            urgent: snapshot.absentWarning,
                          ),
                        ],
                        if (qr != null && qr.isNotEmpty) ...[
                          const SizedBox(height: 28),
                          _TakeoverQr(payload: qr),
                        ],
                        const SizedBox(height: 16),
                        Text(
                          l10n.trackingCalledBannerBody,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: Colors.white.withValues(alpha: 0.92),
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CounterPill extends StatelessWidget {
  const _CounterPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(TondeRadius.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.storefront_rounded, color: Colors.white),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Temps restant pour se présenter avant d'être déclaré absent.
///
/// L'heure limite vient du serveur (`timeout_seconds`, puis `seconds_left`) ;
/// le widget ne fait que la décompter. Il ne descend jamais sous zéro : à
/// l'échéance, c'est le serveur qui tranche, pas le téléphone.
class _PresentCountdown extends StatefulWidget {
  const _PresentCountdown({required this.deadline, required this.urgent});

  final DateTime deadline;
  final bool urgent;

  @override
  State<_PresentCountdown> createState() => _PresentCountdownState();
}

class _PresentCountdownState extends State<_PresentCountdown> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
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
    final left = widget.deadline.difference(DateTime.now());
    final remaining = left.isNegative ? Duration.zero : left;
    final urgent = widget.urgent || remaining.inSeconds <= 60;
    final background = urgent
        ? TondeColors.danger
        : Colors.white.withValues(alpha: 0.16);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(TondeRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.timer_outlined, color: Colors.white),
          const SizedBox(width: 8),
          Text(
            EtaCountdown.format(remaining),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bandeau affiché sur `absent_warning` : le passage en « absent » approche.
class _AbsentWarningBanner extends StatelessWidget {
  const _AbsentWarningBanner({this.counter});

  final String? counter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final counter = this.counter;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: TondeColors.warning,
          borderRadius: BorderRadius.circular(TondeRadius.lg),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.notifReminderTitle,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (counter != null && counter.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      l10n.notifReminderBody(counter),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// QR en grand, prêt à être scanné au guichet sans ouvrir le ticket.
class _TakeoverQr extends StatelessWidget {
  const _TakeoverQr({required this.payload});

  final String payload;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(TondeRadius.xl),
      ),
      child: QrImageView(
        data: payload,
        version: QrVersions.auto,
        size: 196,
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
    );
  }
}
