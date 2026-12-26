/// Client de créneaux adossé au backend — lot B (RDV & créneaux).
///
/// Consulte la route visiteur de listing des créneaux d'un jour :
/// `GET /organizations/{org}/agencies/{agency}/services/{service}/slots?date=`.
/// Les dates ouvertes du mois viennent de `.../slots/available-dates?month=YYYY-MM`.
library;

import 'package:tonde/core/network/api_client.dart';
import 'package:tonde/features/rdv/domain/entities/slot.dart';
import 'package:tonde/features/rdv/domain/slot_service.dart';

final class ApiSlotService implements SlotService {
  ApiSlotService({required ApiClient client}) : _client = client;

  final ApiClient _client;

  @override
  Future<List<Slot>> availableSlots({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required DateTime date,
  }) async {
    final dateIso = _isoDate(date);
    final payload = await _client.get(
      '/organizations/$organizationId/agencies/$agencyId/services/$serviceId/slots',
      query: <String, dynamic>{'date': dateIso},
    );
    final data = payload['data'];
    if (data is! List) {
      return const <Slot>[];
    }
    return data
        .map((e) => slotFromBackend(Map<String, dynamic>.from(e as Map)))
        .toList(growable: false);
  }

  @override
  Future<Set<DateTime>?> availableDates({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required DateTime month,
  }) async {
    final monthIso =
        '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}';
    final payload = await _client.get(
      '/organizations/$organizationId/branches/$agencyId/services/$serviceId/slots/available-dates',
      query: <String, dynamic>{'month': monthIso},
    );
    final data = payload['data'];
    if (data is! Map) return const <DateTime>{};
    final raw = data['available_dates'] ?? data['dates'];
    if (raw is! List) return const <DateTime>{};
    final result = <DateTime>{};
    for (final item in raw) {
      if (item is! String) continue;
      final parsed = DateTime.tryParse(item);
      if (parsed != null) {
        result.add(DateTime(parsed.year, parsed.month, parsed.day));
      }
    }
    return result;
  }

  static String _isoDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

/// Construit un [Slot] depuis la réponse serveur (contrat unifié).
Slot slotFromBackend(Map<String, dynamic> data) {
  final agencyId =
      data['agency_id'] as String? ?? data['branch_id'] as String? ?? '';
  final startAt = data['start_at'] as String? ?? '';
  final statusValue = data['status'] as String?;
  final status = SlotStatus.fromServerValue(statusValue);
  final remaining = (data['remaining'] as num?)?.toInt() ?? 0;
  final available =
      data['available'] as bool? ??
      (status == SlotStatus.open && remaining > 0);
  return Slot(
    id: data['id'] as String,
    agencyId: agencyId,
    serviceId: data['service_id'] as String? ?? '',
    startAt: startAt,
    durationMinutes: (data['duration_minutes'] as num?)?.toInt() ?? 0,
    capacity: (data['capacity'] as num?)?.toInt() ?? 0,
    status: status,
    remaining: remaining,
    available: available,
    date: data['date'] as String?,
    startTime: data['start_time'] as String?,
    endTime: data['end_time'] as String?,
    serviceName: data['service_name'] as String?,
    branchName: data['branch_name'] as String?,
    timezone: data['timezone'] as String?,
    resourceId: data['resource_id'] as String?,
  );
}
