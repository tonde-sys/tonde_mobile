import 'package:tonde/features/tickets/domain/entities/ticket_status.dart';

/// État public d'un ticket papier, lu depuis son QR code.
///
/// Niveau 1 du scan (décision D-a) : **lecture seule**. Le backend expose
/// `GET /tickets/qr/{qr_token}` — numéro, statut, position, attente, service,
/// agence, guichet — mais aucun moyen de rattacher le ticket au compte. Ce
/// ticket ne devient donc pas « mon ticket » : ni notification, ni
/// annulation, ni suivi temps réel. On l'affiche, honnêtement, tel quel.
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

  /// Personnes avant ce ticket.
  int get peopleAhead => position > 1 ? position - 1 : 0;

  /// Lit la réponse du backend ; null si elle n'a pas de numéro.
  static ScannedTicket? fromJson(Object? json) {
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
