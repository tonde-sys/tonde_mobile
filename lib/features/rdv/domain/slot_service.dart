/// Service de créneaux — interface du lot B (RDV & créneaux).
///
/// La découverte des créneaux disponibles est indépendante de la réservation
/// : l'UI consulte cette interface pour proposer les créneaux d'un service,
/// d'un jour ; la réservation passe par [BookingService]. Le client distant
/// (ApiSlotService) et le mock (MockSlotService) implémentent cette interface.
library;

import 'package:tonde/features/rdv/domain/entities/slot.dart';

abstract class SlotService {
  /// Créneaux disponibles d'un service, d'un jour donné.
  ///
  /// Renvoie les créneaux **ouverts** du service, filtrés par [date] (un
  /// `DateTime` ; un jour = [DateTime] pris entre minuit et minuit+1j). Un
  /// créneau plein est conservé avec [Slot.available] `false` et
  /// [Slot.remaining] `0` : le client voit que le créneau existe mais est
  /// complet.
  ///
  /// Lève une exception si la date est invalide ou le service introuvable.
  Future<List<Slot>> availableSlots({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required DateTime date,
  });
}
