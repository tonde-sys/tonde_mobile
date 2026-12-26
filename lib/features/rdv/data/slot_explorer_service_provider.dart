/// Provider du service d'explorateur de créneaux et alertes (Lot B).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/core/config/app_config_provider.dart';
import 'package:tonde/core/network/dio_provider.dart';
import 'package:tonde/features/rdv/data/api_slot_explorer_service.dart';
import 'package:tonde/features/rdv/data/mock_slot_explorer_service.dart';
import 'package:tonde/features/rdv/domain/slot_explorer_service.dart';

final slotExplorerServiceProvider = Provider<SlotExplorerService>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.isApiConfigured) {
    return ApiSlotExplorerService(client: ref.watch(apiClientProvider));
  }
  return MockSlotExplorerService();
});
