import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tonde/app/theme/tonde_motion.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Étiquette Hero du QR d'un ticket : le petit QR du pass s'envole vers sa
/// version plein écran.
Object qrHeroTag(String ticketNumber) => 'ticket-qr-$ticketNumber';

/// Ouvre le QR du ticket en plein écran.
///
/// Au guichet, l'agent scanne depuis un lecteur parfois fatigué, sous un
/// éclairage médiocre : un QR de 132 px au milieu d'un écran chargé se lit
/// mal. Ici, fond blanc pur, QR aussi grand que l'écran le permet (jusqu'à
/// 360 px), numéro en clair en dessous si le scan échoue. Un toucher n'importe
/// où, ou le bouton retour, ferme l'écran.
Future<void> showQrFullscreen(
  BuildContext context, {
  required String payload,
  required String ticketNumber,
}) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.black54,
      transitionDuration: TondeMotion.page,
      reverseTransitionDuration: TondeMotion.pageReverse,
      pageBuilder: (context, animation, secondaryAnimation) =>
          QrFullscreenPage(payload: payload, ticketNumber: ticketNumber),
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: TondeMotion.enter,
              reverseCurve: TondeMotion.exit,
            ),
            child: child,
          ),
    ),
  );
}

/// Contenu de l'écran QR plein écran. Public pour les tests.
class QrFullscreenPage extends StatelessWidget {
  const QrFullscreenPage({
    super.key,
    required this.payload,
    required this.ticketNumber,
  });

  final String payload;
  final String ticketNumber;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final qrSize = math.min(360.0, math.min(size.width, size.height) - 96);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).maybePop(),
      child: Material(
        // Toujours blanc, même en thème sombre : c'est ce que les lecteurs de
        // QR lisent le mieux.
        color: Colors.white,
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.detailsQrTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Hero(
                      tag: qrHeroTag(ticketNumber),
                      child: Semantics(
                        image: true,
                        label: '${l10n.detailsQrTitle} $ticketNumber',
                        child: QrImageView(
                          data: payload,
                          version: QrVersions.auto,
                          size: qrSize,
                          padding: const EdgeInsets.all(12),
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
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(TondeRadius.pill),
                      ),
                      child: Text(
                        ticketNumber,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: Colors.black,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close, color: Colors.black87),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
