import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/app/theme/tonde_motion.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/features/scan/domain/qr_token.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Scan du QR code d'un ticket papier (niveau 1, lecture seule).
///
/// Dès qu'un QR TONDE est reconnu : vibration courte, la caméra s'arrête et
/// l'écran est **remplacé** par l'état du ticket — le retour ramène à
/// l'accueil, pas à une caméra qui rescannerait aussitôt le même papier.
class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  bool _handled = false;

  /// Dernier contenu refusé : un QR étranger reste sous l'objectif, on ne
  /// répète pas le même message à chaque image.
  String? _rejected;
  bool _showRejected = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) {
      return;
    }
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      final token = extractQrToken(raw);
      if (token != null) {
        _handled = true;
        HapticFeedback.mediumImpact();
        _controller.stop();
        context.pushReplacement(AppRoutes.scannedTicketPath(token));
        return;
      }
      if (raw != null && raw != _rejected) {
        _rejected = raw;
        HapticFeedback.lightImpact();
        setState(() => _showRejected = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(l10n.scanTitle),
        actions: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) {
              if (state.torchState == TorchState.unavailable) {
                return const SizedBox.shrink();
              }
              final on = state.torchState == TorchState.on;
              return IconButton(
                tooltip: l10n.scanTorch,
                isSelected: on,
                onPressed: _controller.toggleTorch,
                icon: Icon(on ? Icons.flash_on : Icons.flash_off),
              );
            },
          ),
        ],
      ),
      body: MobileScanner(
        controller: _controller,
        onDetect: _onDetect,
        errorBuilder: (context, error) => _ScanError(error: error),
        overlayBuilder: (context, constraints) => _Viewfinder(
          constraints: constraints,
          hint: _showRejected ? l10n.scanNotTonde : l10n.scanHint,
          warning: _showRejected,
        ),
      ),
    );
  }
}

/// Cadre de visée : fond assombri, fenêtre claire, ligne de balayage.
class _Viewfinder extends StatelessWidget {
  const _Viewfinder({
    required this.constraints,
    required this.hint,
    required this.warning,
  });

  final BoxConstraints constraints;
  final String hint;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final side = (constraints.biggest.shortestSide * 0.68).clamp(180.0, 320.0);
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(painter: _ScrimPainter(side: side)),
        ),
        Center(
          child: SizedBox.square(
            dimension: side,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(TondeRadius.xxl),
                border: Border.all(color: Colors.white, width: 3),
              ),
              child: const _ScanLine(),
            ),
          ),
        ),
        Align(
          alignment: Alignment.center,
          child: Padding(
            padding: EdgeInsets.only(top: side + 64, left: 32, right: 32),
            child: AnimatedSwitcher(
              duration: TondeMotion.medium,
              child: Semantics(
                key: ValueKey(hint),
                liveRegion: true,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: warning
                        ? scheme.errorContainer
                        : Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(TondeRadius.pill),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Text(
                      hint,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: warning
                            ? scheme.onErrorContainer
                            : Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ScrimPainter extends CustomPainter {
  const _ScrimPainter({required this.side});

  final double side;

  @override
  void paint(Canvas canvas, Size size) {
    final window = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: side,
        height: side,
      ),
      const Radius.circular(TondeRadius.xxl),
    );
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(window);
    canvas.drawPath(path, Paint()..color = Colors.black.withValues(alpha: 0.6));
  }

  @override
  bool shouldRepaint(_ScrimPainter oldDelegate) => oldDelegate.side != side;
}

/// Ligne qui descend en boucle : la caméra « cherche ». Figée (au centre)
/// quand l'utilisateur a réduit les animations.
class _ScanLine extends StatefulWidget {
  const _ScanLine();

  @override
  State<_ScanLine> createState() => _ScanLineState();
}

class _ScanLineState extends State<_ScanLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (TondeMotion.reduced(context)) {
      _sweep
        ..stop()
        ..value = 0.5;
    } else if (!_sweep.isAnimating) {
      _sweep.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primaryContainer;
    return AnimatedBuilder(
      animation: _sweep,
      builder: (context, _) => Align(
        alignment: Alignment(0, -0.85 + 1.7 * _sweep.value),
        child: FractionallySizedBox(
          widthFactor: 0.82,
          child: Container(
            height: 3,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.7),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Caméra refusée ou absente : une explication, jamais un écran noir muet.
class _ScanError extends StatelessWidget {
  const _ScanError({required this.error});

  final MobileScannerException error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                denied ? Icons.no_photography_outlined : Icons.videocam_off,
                color: Colors.white,
                size: 56,
              ),
              const SizedBox(height: 16),
              Text(
                denied ? l10n.scanPermissionTitle : l10n.scanUnavailable,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (denied) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.scanPermissionBody,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
