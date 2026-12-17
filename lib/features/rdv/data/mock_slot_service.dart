/// Service fictif de créneaux — lot B (RDV & créneaux).
///
/// Simule le backend de listing des créneaux d'un jour pour la démo et les
/// captures d'écran (goldens). Génère, pour le jour demandé, une journée de
/// créneaux à horaires fixes (09:00, 10:00, 11:00), capacité 2, dont le dernier
/// est complet — pour que l'écran montre à la fois des créneaux réservables
/// et un créneau « complet », sans jamais être vide en capture.
library;

import 'package:tonde/features/rdv/domain/entities/slot.dart';
import 'package:tonde/features/rdv/domain/slot_service.dart';

final class MockSlotService implements SlotService {
  MockSlotService({this.latency = const Duration(milliseconds: 400)});

  final Duration latency;

  Future<void> _wait() => Future<void>.delayed(latency);

  @override
  Future<List<Slot>> availableSlots({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required DateTime date,
  }) async {
    await _wait();
    // Ignore organizationId/agencyId/serviceId pour le mock : l'état démo est
    // le même quel que soit le service choisi (l'écran de sélection sert
    // surtout à montrer la navigation).
    final dayStart = DateTime(
      date.year,
      date.month,
      date.day,
      9,
      0,
    );
    final hours = <int>[9, 10, 11];
    return List<Slot>.generate(hours.length, (index) {
      final start = dayStart.add(Duration(hours: index));
      // Le dernier créneau est complet, les autres ouverts.
      final isLast = index == hours.length - 1;
      return Slot(
        id: 'slot-demo-$index',
        agencyId: agencyId,
        serviceId: serviceId,
        startAt: start.toIso8601String(),
        durationMinutes: 30,
        capacity: 2,
        status: SlotStatus.open,
        remaining: isLast ? 0 : 2,
        available: !isLast,
      );
    });
  }

  @override
  Future<Set<DateTime>?> availableDates({
    required String organizationId,
    required String agencyId,
    required String serviceId,
    required DateTime month,
  }) async {
    await _wait();
    // Démo : le service publie du lundi au vendredi. Les dates passées restent
    // listées mais sont désactivées par la carte.
    final days = <DateTime>{};
    for (var day = DateTime(month.year, month.month, 1);
        day.month == month.month;
        day = day.add(const Duration(days: 1))) {
      if (day.weekday <= DateTime.friday) {
        days.add(DateTime(day.year, day.month, day.day));
      }
    }
    return days;
  }
}
