/// Provider du service de créneaux — lot B (RDV & créneaux).
///
/// Choisit le client distant [ApiSlotService] quand une API est configurée,
/// sinon le [MockSlotService] fictif (démo / captures), comme le provider de
/// réservations.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/core/config/app_config_provider.dart';
import 'package:tonde/core/network/dio_provider.dart';
import 'package:tonde/features/rdv/data/api_slot_service.dart';
import 'package:tonde/features/rdv/data/mock_slot_service.dart';
import 'package:tonde/features/rdv/domain/slot_service.dart';

/// Le service de créneaux actif.
///
/// [AppConfig] est un provider global : le mock est actif tant que
/// `TONDE_API_BASE_URL` n'est pas fourni.
final slotServiceProvider = Provider<SlotService>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.isApiConfigured) {
    return ApiSlotService(client: ref.watch(apiClientProvider));
  }
  return MockSlotService();
});
