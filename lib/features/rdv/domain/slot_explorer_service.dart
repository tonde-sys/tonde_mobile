/// Interface du service d'explorateur de créneaux et d'alertes de libération.
library;

import 'package:tonde/features/rdv/domain/entities/slot_explorer_item.dart';

abstract class SlotExplorerService {
  /// Interroge l'explorateur groupé (`GET /slots/explorer`).
  Future<List<SlotExplorerItem>> explore({
    String? query,
    String? sector,
    String window = 'all',
    List<String>? organizationIds,
    bool onlyPublished = false,
  });

  /// Abonnement idempotent à une alerte de libération (`POST /slot-alerts`).
  Future<SlotAlert> subscribeAlert({
    required String organizationId,
    required String serviceId,
    String? branchId,
    DateTime? targetDate,
  });

  /// Mes alertes enregistrées (actives par défaut).
  Future<List<SlotAlert>> myAlerts({bool activeOnly = true});

  /// Désactive une alerte (`DELETE /slot-alerts/{id}`).
  Future<void> deleteAlert(String alertId);
}
