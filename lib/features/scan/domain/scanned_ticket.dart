import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';

/// État public d'un ticket, lu depuis son QR code.
///
/// Niveau 1 du scan : lecture seule, pour n'importe quel ticket
/// (`GET /tickets/qr/{qr_token}`).
///
/// Niveau 2 : un ticket **papier** imprimé à la borne ou au guichet, sans
/// propriétaire et encore actif, est [claimable] — le serveur le dit lui-même.
/// `POST /tickets/claim` le rattache alors au compte : il devient « mon
/// ticket », avec suivi temps réel et notifications. Un ticket pris dans
/// l'application d'un autre n'est jamais rattachable.
final class ScannedTicket {
  const ScannedTicket({
    required this.number,
    required this.status,
    required this.position,
    this.totalInQueue,
    this.estimatedMinutes,
    this.etaCalculatedAt,
    this.serviceName,
    this.branchName,
    this.counterName,
    this.createdAt,
    this.qrToken,
    this.issuedOnPaper = false,
    this.claimable = false,
  });

  final String number;
  final TicketStatus status;

  /// 0 pour un ticket déjà appelé ou en service (hors file).
  final int position;
  final int? totalInQueue;

  /// Null = pas de prévision fiable. Jamais remplacé par 0.
  final int? estimatedMinutes;
  final DateTime? etaCalculatedAt;
  final String? serviceName;
  final String? branchName;
  final String? counterName;
  final DateTime? createdAt;

  /// Jeton lu dans le QR : c'est lui qui prouve la possession du papier
  /// lors du rattachement.
  final String? qrToken;

  /// Ticket imprimé (`source: "paper"`), par opposition à un ticket pris
  /// dans l'application.
  final bool issuedOnPaper;

  /// Le serveur accepte de le rattacher à un compte (papier, sans
  /// propriétaire, encore actif). Faux sur un serveur qui ne le dit pas.
  final bool claimable;

  /// Personnes avant ce ticket.
  int get peopleAhead => position > 1 ? position - 1 : 0;

  /// Lit la réponse du backend ; null si elle n'a pas de numéro.
  static ScannedTicket? fromJson(Object? json, {String? qrToken}) {
    if (json is! Map) {
      return null;
    }
    // Réponse brute ou enveloppée dans `data`, selon la version du serveur.
    final document = json['number'] == null && json['data'] is Map
        ? json['data'] as Map
        : json;
    final number = document['number'];
    if (number is! String || number.isEmpty) {
      return null;
    }
    return ScannedTicket(
      number: number,
      status: TicketStatus.fromWire(document['status']),
      position: _int(document['position']) ?? 0,
      totalInQueue: _int(document['total_in_queue']),
      estimatedMinutes: _int(document['estimated_wait_minutes']),
      etaCalculatedAt: _date(document['eta_calculated_at']),
      serviceName: _text(document['service_name']),
      branchName: _text(document['branch_name']),
      counterName: _text(document['counter_name']),
      createdAt: _date(document['created_at']),
      qrToken: qrToken,
      issuedOnPaper: document['source'] == 'paper',
      claimable: document['claimable'] == true,
    );
  }

  static int? _int(Object? value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value?.toString() ?? '');
  }

  static String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value : null;

  static DateTime? _date(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;
}

/// Le QR ne correspond à aucun ticket, ou le ticket a plus de 24 h.
final class ScannedTicketNotFound implements Exception {
  const ScannedTicketNotFound();
}
