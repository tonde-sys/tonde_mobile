import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/core/config/app_config_provider.dart';
import 'package:tonde/core/network/dio_provider.dart';
import 'package:tonde/core/offline/local_cache_provider.dart';
import 'package:tonde/features/tickets/data/visit_history_repository.dart';
import 'package:tonde/features/tickets/domain/entities/ticket.dart';
import 'package:tonde/features/tickets/presentation/controllers/ticket_controller.dart';

/// Journal des passages : cache local + backend quand il est configuré.
final visitHistoryRepositoryProvider = Provider<VisitHistoryRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  return VisitHistoryRepository(
    cache: ref.watch(localCacheProvider),
    client: config.isApiConfigured ? ref.watch(apiClientProvider) : null,
  );
});

/// « Mes passages », du plus récent au plus ancien.
///
/// Local d'abord : la liste enregistrée sur le téléphone s'affiche
/// immédiatement, le serveur confirme ensuite en arrière-plan. Relue quand le
/// ticket actif change — c'est à cet instant qu'un passage s'ajoute.
final visitHistoryProvider =
    AsyncNotifierProvider<VisitHistoryNotifier, List<Ticket>>(
      VisitHistoryNotifier.new,
    );

class VisitHistoryNotifier extends AsyncNotifier<List<Ticket>> {
  int _generation = 0;

  @override
  Future<List<Ticket>> build() async {
    // Un ticket qui apparaît, change de statut ou disparaît peut ajouter un
    // passage : on relit alors le journal.
    ref.watch(
      activeTicketProvider.select(
        (ticket) => (ticket.value?.id, ticket.value?.status),
      ),
    );
    final generation = ++_generation;
    final repository = ref.watch(visitHistoryRepositoryProvider);
    final local = await repository.cached();
    unawaited(_revalidate(repository, generation));
    return local;
  }

  Future<void> _revalidate(
    VisitHistoryRepository repository,
    int generation,
  ) async {
    try {
      await future;
    } on Object {
      // Lecture locale en échec : le serveur peut encore répondre.
    }
    final fresh = await repository.refresh();
    if (!ref.mounted || generation != _generation) {
      return;
    }
    final shown = state.value;
    if (shown != null && listEquals(shown, fresh)) {
      return;
    }
    state = AsyncData(fresh);
  }
}
