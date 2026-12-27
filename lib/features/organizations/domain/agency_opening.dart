import 'package:tonde/features/organizations/domain/entities/agency.dart';

/// Ce que la pastille d'ouverture d'une agence doit annoncer.
enum AgencyOpeningState {
  /// Des tickets peuvent être pris à l'instant considéré.
  open,

  /// Fermée, et l'heure de réouverture est connue.
  closedUntil,

  /// Fermée sans heure annonçable : fermeture exceptionnelle décidée par
  /// l'administrateur, ou horaires inconnus.
  closed,
}

/// État d'ouverture calculé, prêt à afficher.
final class AgencyOpening {
  const AgencyOpening(this.state, {this.hour});

  final AgencyOpeningState state;

  /// `HH:mm` à afficher : heure de fermeture quand l'agence est ouverte,
  /// heure de réouverture quand elle est fermée. Null si aucune ne s'applique.
  final String? hour;
}

const List<String> _weekdayKeys = [
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
  'sunday',
];

/// Calcule l'état d'ouverture d'une agence à l'instant [now].
///
/// Si [Agency.operatingHours] est renseigné (horaires par jour de la semaine du
/// backend), c'est lui qui décide du créneau du jour ; un jour absent ou nul
/// signifie « fermé ce jour-là ». Sinon on retombe sur `opensAt`/`closesAt`.
///
/// Un `isOpen` à `false` **pendant** les heures d'ouverture est respecté : c'est
/// le signe d'une fermeture décidée par l'administrateur (panne, événement).
AgencyOpening agencyOpeningAt(Agency agency, DateTime now) {
  final hours = agency.operatingHours;
  if (hours != null && hours.isNotEmpty) {
    final todayKey = _weekdayKeys[now.weekday - 1];
    final todayWindow = _windowFor(hours[todayKey]);
    final minutes = now.hour * 60 + now.minute;

    if (todayWindow != null) {
      final (opens, closes, openLabel, closeLabel) = todayWindow;
      final inWindow = opens <= closes
          ? minutes >= opens && minutes < closes
          : minutes >= opens || minutes < closes;
      if (inWindow) {
        if (!agency.isOpen) {
          return const AgencyOpening(AgencyOpeningState.closed);
        }
        return AgencyOpening(AgencyOpeningState.open, hour: closeLabel);
      }
      if (minutes < opens) {
        return AgencyOpening(AgencyOpeningState.closedUntil, hour: openLabel);
      }
    }

    // Journée terminée ou fermée : chercher le prochain jour ouvert de la semaine.
    for (var offset = 1; offset <= 7; offset++) {
      final nextKey = _weekdayKeys[(now.weekday - 1 + offset) % 7];
      final nextWindow = _windowFor(hours[nextKey]);
      if (nextWindow != null) {
        return AgencyOpening(
          AgencyOpeningState.closedUntil,
          hour: nextWindow.$3,
        );
      }
    }
    return const AgencyOpening(AgencyOpeningState.closed);
  }

  final opens = _minutesOf(agency.opensAt);
  final closes = _minutesOf(agency.closesAt);
  if (opens == null || closes == null) {
    return AgencyOpening(
      agency.isOpen ? AgencyOpeningState.open : AgencyOpeningState.closed,
    );
  }

  final minutes = now.hour * 60 + now.minute;
  final inWindow = opens <= closes
      ? minutes >= opens && minutes < closes
      : minutes >= opens || minutes < closes;

  if (inWindow) {
    if (!agency.isOpen) {
      return const AgencyOpening(AgencyOpeningState.closed);
    }
    return AgencyOpening(AgencyOpeningState.open, hour: agency.closesAt);
  }
  return AgencyOpening(AgencyOpeningState.closedUntil, hour: agency.opensAt);
}

/// Renvoie `(openMinutes, closeMinutes, openLabel, closeLabel)` ou null si fermé.
(int, int, String, String)? _windowFor(Object? raw) {
  if (raw is! Map) return null;
  final openStr = raw['open'];
  final closeStr = raw['close'];
  final openMinutes = _minutesOf(openStr is String ? openStr : null);
  final closeMinutes = _minutesOf(closeStr is String ? closeStr : null);
  if (openMinutes == null || closeMinutes == null) return null;
  return (openMinutes, closeMinutes, openStr as String, closeStr as String);
}

/// `"08:00"` → 480 minutes depuis minuit. Null si la valeur est illisible.
int? _minutesOf(String? value) {
  if (value == null) {
    return null;
  }
  final parts = value.split(':');
  if (parts.length < 2) {
    return null;
  }
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) {
    return null;
  }
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
    return null;
  }
  return hour * 60 + minute;
}
