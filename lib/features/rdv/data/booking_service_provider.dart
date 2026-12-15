/// Provider du service de réservations — lot B (RDV & créneaux).
///
/// Choisit le client distant [ApiBookingService] quand une API est
/// configurée, sinon le [MockBookingService] fictif (démo / captures).
///
/// Contrairement aux tickets, les réservations ne sont pas cachées hors
/// ligne : une réservation est un évènement ponctuel qui doit rester à jour,
/// et le cache n'ajouterait qu'un risque d'afficher un créneau déjà complet.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/core/config/app_config_provider.dart';
import 'package:tonde/core/network/dio_provider.dart';
import 'package:tonde/features/rdv/data/api_booking_service.dart';
import 'package:tonde/features/rdv/data/mock_booking_service.dart';
import 'package:tonde/features/rdv/domain/booking_service.dart';

/// Le service de réservations actif.
///
/// [AppConfig] est un provider global : le mock est actif tant que
/// `TONDE_API_BASE_URL` n'est pas fourni.
final bookingServiceProvider = Provider<BookingService>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.isApiConfigured) {
    return ApiBookingService(client: ref.watch(apiClientProvider));
  }
  return MockBookingService();
});
