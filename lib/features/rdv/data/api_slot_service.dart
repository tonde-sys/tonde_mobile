/// Client de créneaux adossé au backend — lot B (RDV & créneaux).
///
/// Consulte la route visiteur de listing des créneaux d'un jour :
/// `GET /organizations/{org}/agencies/{agency}/services/{service}/slots?date=`.
/// Aucun état conservé : le serveur est la source de vérité.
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
    // Le backend filtre par jour : on envoie la date seule (`YYYY-MM-DD`),
    // l'heure du `DateTime` est ignorée côté serveur.
    final dateIso = date.toIso8601String().substring(0, 10);
    final payload = await _client.get(
      '/organizations/$organizationId/agencies/$agencyId/services/$serviceId/slots',
      query: <String, dynamic>{'date': dateIso},
    );
    final data = payload['data'];
    if (data is! List) {
      return const <Slot>[];
    }
    return data
        .map((e) => slotFromBackend(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<Set<DateTime>?> availableDates({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required DateTime month,
  }) async {
    // BLOQUEUR CONTRAT : aucune route ne liste les jours disponibles d'un
    // mois — le listing est journalier (`slots?date=`). Plutôt que d'inventer
    // un endpoint ou d'appeler le mois jour par jour, on déclare l'information
    // « non communiquée » : la carte reste utilisable et n'affiche aucune
    // pastille tant que le backend n'expose pas la disponibilité par mois.
    return null;
  }
}

/// Construit un [Slot] depuis la réponse serveur.
Slot slotFromBackend(Map<String, dynamic> data) {
  return Slot(
    id: data['id'] as String,
    agencyId: data['agency_id'] as String,
    serviceId: data['service_id'] as String,
    startAt: data['start_at'] as String? ?? '',
    durationMinutes: (data['duration_minutes'] as num?)?.toInt() ?? 0,
    capacity: (data['capacity'] as num?)?.toInt() ?? 0,
    status: SlotStatus.fromServerValue(data['status'] as String?),
    remaining: (data['remaining'] as num?)?.toInt() ?? 0,
    available: data['available'] as bool? ?? false,
  );
}
