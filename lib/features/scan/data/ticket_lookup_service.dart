import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/core/config/app_config_provider.dart';
import 'package:tonde/core/errors/app_exception.dart';
import 'package:tonde/core/network/api_client.dart';
import 'package:tonde/core/network/dio_provider.dart';
import 'package:tonde/features/scan/domain/scanned_ticket.dart';
import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';

/// Lecture de l'état public d'un ticket à partir de son jeton QR.
abstract interface class TicketLookupService {
  /// Lève [ScannedTicketNotFound] si le jeton est inconnu ou expiré.
  Future<ScannedTicket> lookup(String qrToken);
}

/// `GET /tickets/qr/{qr_token}` — route publique du backend.
final class ApiTicketLookupService implements TicketLookupService {
  ApiTicketLookupService({required ApiClient client}) : _client = client;

  final ApiClient _client;

  @override
  Future<ScannedTicket> lookup(String qrToken) async {
    try {
      final payload = await _client.get(
        '/tickets/qr/${Uri.encodeComponent(qrToken)}',
        // Route publique : un ticket papier se lit même sans session.
        authenticated: false,
      );
      final ticket = ScannedTicket.fromJson(payload, qrToken: qrToken);
      if (ticket == null) {
        throw const ScannedTicketNotFound();
      }
      return ticket;
    } on ApiException catch (error) {
      if (error.statusCode == 404 || error.code == 'TICKET_NOT_FOUND') {
        throw const ScannedTicketNotFound();
      }
      rethrow;
    }
  }
}

/// Démonstration sans backend : un état plausible et stable par jeton.
///
/// Même jeton, même réponse — l'écran ne « saute » pas d'un affichage à
/// l'autre. Un jeton commençant par `expired` simule un ticket expiré, un
/// jeton commençant par `paper` un ticket papier libre, rattachable.
final class MockTicketLookupService implements TicketLookupService {
  const MockTicketLookupService({
    this.latency = const Duration(milliseconds: 300),
  });

  final Duration latency;

  @override
  Future<ScannedTicket> lookup(String qrToken) async {
    await Future<void>.delayed(latency);
    if (qrToken.startsWith('expired')) {
      throw const ScannedTicketNotFound();
    }
    final seed = qrToken.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
    final position = 2 + seed % 9;
    return ScannedTicket(
      number: 'P-${100 + seed % 900}',
      status: TicketStatus.waiting,
      position: position,
      totalInQueue: position + 4,
      estimatedMinutes: position * 3,
      etaCalculatedAt: DateTime.now(),
      serviceName: 'Retrait & dépôt',
      branchName: 'Agence Bujumbura Centre',
      qrToken: qrToken,
      issuedOnPaper: qrToken.startsWith('paper'),
      claimable: qrToken.startsWith('paper'),
    );
  }
}

final ticketLookupServiceProvider = Provider<TicketLookupService>((ref) {
  final config = ref.watch(appConfigProvider);
  return config.isApiConfigured
      ? ApiTicketLookupService(client: ref.watch(apiClientProvider))
      : const MockTicketLookupService();
});

/// État d'un ticket scanné, relu à la demande (glisser pour rafraîchir).
///
/// Sans relance automatique : un ticket introuvable le restera, et un
/// minuteur de relance survivrait à la fermeture de l'écran. Le bouton
/// « Réessayer » et le tirer-vers-le-bas suffisent.
final scannedTicketProvider = FutureProvider.autoDispose
    .family<ScannedTicket, String>(
      (ref, token) => ref.watch(ticketLookupServiceProvider).lookup(token),
      retry: (_, _) => null,
    );
