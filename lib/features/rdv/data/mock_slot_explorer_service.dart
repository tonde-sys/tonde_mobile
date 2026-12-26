/// Mock de l'explorateur de créneaux et des alertes (démo hors API).
library;

import 'package:tonde/features/rdv/domain/entities/slot_explorer_item.dart';
import 'package:tonde/features/rdv/domain/slot_explorer_service.dart';

final class MockSlotExplorerService implements SlotExplorerService {
  MockSlotExplorerService({this.latency = const Duration(milliseconds: 200)});

  final Duration latency;
  final List<SlotAlert> _alerts = <SlotAlert>[];
  int _seq = 0;

  @override
  Future<List<SlotExplorerItem>> explore({
    String? query,
    String? sector,
    String window = 'all',
    List<String>? organizationIds,
    bool onlyPublished = false,
  }) async {
    await Future<void>.delayed(latency);
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final tomorrowStr =
        '${tomorrow.year}-${tomorrow.month.toString().padLeft(2, '0')}-${tomorrow.day.toString().padLeft(2, '0')}';
    final items = <SlotExplorerItem>[
      SlotExplorerItem(
        orgId: 'org-horizon',
        organizationName: 'Banque Horizon',
        sector: 'bank',
        branchId: 'ag-1',
        branchName: 'Agence Centre',
        serviceId: 'sv-credit',
        serviceName: 'Crédit & financement',
        todayCount: 0,
        tomorrowCount: 3,
        weekCount: 8,
        badge: 'open_week',
        badgeLabel: 'Créneaux ouverts',
        address: 'Avenue de la Libération, Bujumbura',
        city: 'Bujumbura',
        latitude: -3.3614,
        longitude: 29.3599,
        avgDurationMinutes: 20,
        nextAvailable: NextSlotInfo(
          slotId: 'slot-demo-1',
          date: tomorrowStr,
          startTime: '09:00',
          endTime: '09:30',
          startAt: '${tomorrowStr}T09:00:00+02:00',
          remaining: 2,
        ),
      ),
      const SlotExplorerItem(
        orgId: 'org-sante',
        organizationName: 'Clinique Roi Khaled',
        sector: 'hospital',
        branchId: 'ag-clinique',
        branchName: 'Clinique Roi Khaled',
        serviceId: 'sv-consult',
        serviceName: 'Consultation générale',
        todayCount: 0,
        tomorrowCount: 0,
        weekCount: 0,
        badge: 'full_week',
        badgeLabel: 'Complet cette semaine',
        address: 'Bujumbura',
        city: 'Bujumbura',
        latitude: -3.36,
        longitude: 29.36,
      ),
    ];
    final q = query?.trim().toLowerCase();
    return items
        .where((it) {
          if (q != null &&
              q.isNotEmpty &&
              !it.organizationName.toLowerCase().contains(q) &&
              !it.serviceName.toLowerCase().contains(q)) {
            return false;
          }
          if (organizationIds != null &&
              organizationIds.isNotEmpty &&
              !organizationIds.contains(it.orgId)) {
            return false;
          }
          if (sector == 'bank' && it.sector != 'bank') return false;
          if ((sector == 'hospital' || sector == 'health') &&
              it.sector != 'hospital') {
            return false;
          }
          if (sector == 'university' && it.sector != 'university') return false;
          if (window == 'today' && it.todayCount == 0) return false;
          if (window == 'tomorrow' && it.tomorrowCount == 0) return false;
          return true;
        })
        .toList(growable: false);
  }

  @override
  Future<SlotAlert> subscribeAlert({
    required String organizationId,
    required String serviceId,
    String? branchId,
    DateTime? targetDate,
  }) async {
    await Future<void>.delayed(latency);
    final targetKey = targetDate == null
        ? null
        : '${targetDate.year}-${targetDate.month.toString().padLeft(2, '0')}-${targetDate.day.toString().padLeft(2, '0')}';
    final existingIdx = _alerts.indexWhere(
      (a) => a.serviceId == serviceId && a.targetDate == targetKey,
    );
    final alert = SlotAlert(
      id: existingIdx >= 0 ? _alerts[existingIdx].id : 'alert-${++_seq}',
      orgId: organizationId,
      branchId: branchId ?? 'branch-demo',
      serviceId: serviceId,
      active: true,
      targetDate: targetDate?.toString().substring(0, 10),
      availableNow: false,
    );
    if (existingIdx >= 0) {
      _alerts[existingIdx] = alert;
    } else {
      _alerts.add(alert);
    }
    return alert;
  }

  @override
  Future<List<SlotAlert>> myAlerts({bool activeOnly = true}) async {
    await Future<void>.delayed(latency);
    return activeOnly
        ? _alerts.where((a) => a.active).toList()
        : List.of(_alerts);
  }

  @override
  Future<void> deleteAlert(String alertId) async {
    await Future<void>.delayed(latency);
    _alerts.removeWhere((a) => a.id == alertId);
  }
}
