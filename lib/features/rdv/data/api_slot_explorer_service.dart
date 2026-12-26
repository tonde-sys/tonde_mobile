/// Client HTTP de l'explorateur groupé de créneaux et des alertes de libération.
library;

import 'package:tonde/core/network/api_client.dart';
import 'package:tonde/features/rdv/domain/entities/slot_explorer_item.dart';
import 'package:tonde/features/rdv/domain/slot_explorer_service.dart';

final class ApiSlotExplorerService implements SlotExplorerService {
  ApiSlotExplorerService({required ApiClient client}) : _client = client;

  final ApiClient _client;

  @override
  Future<List<SlotExplorerItem>> explore({
    String? query,
    String? sector,
    String window = 'all',
    List<String>? organizationIds,
    bool onlyPublished = false,
  }) async {
    final payload = await _client.get(
      '/slots/explorer',
      query: <String, dynamic>{
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        if (sector != null && sector.isNotEmpty) 'sector': sector,
        'window': window,
        if (organizationIds != null && organizationIds.isNotEmpty)
          'org_ids': organizationIds.join(','),
        if (onlyPublished) 'only_published': true,
      },
    );
    final data = payload['data'];
    final list = data is Map ? data['items'] : (data is List ? data : null);
    if (list is! List) return const <SlotExplorerItem>[];
    return list
        .map(
          (e) => SlotExplorerItem.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList(growable: false);
  }

  @override
  Future<SlotAlert> subscribeAlert({
    required String organizationId,
    required String serviceId,
    String? branchId,
    DateTime? targetDate,
  }) async {
    final payload = await _client.post(
      '/slot-alerts',
      body: <String, Object?>{
        'org_id': organizationId,
        'service_id': serviceId,
        'branch_id': ?branchId,
        if (targetDate != null)
          'target_date':
              '${targetDate.year.toString().padLeft(4, '0')}-${targetDate.month.toString().padLeft(2, '0')}-${targetDate.day.toString().padLeft(2, '0')}',
      },
    );
    return SlotAlert.fromJson(
      Map<String, dynamic>.from(payload['data'] as Map),
    );
  }

  @override
  Future<List<SlotAlert>> myAlerts({bool activeOnly = true}) async {
    final payload = await _client.get(
      '/slot-alerts',
      query: <String, dynamic>{'active_only': activeOnly},
    );
    final data = payload['data'];
    if (data is! List) return const <SlotAlert>[];
    return data
        .map((e) => SlotAlert.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(growable: false);
  }

  @override
  Future<void> deleteAlert(String alertId) async {
    await _client.delete('/slot-alerts/$alertId');
  }
}
