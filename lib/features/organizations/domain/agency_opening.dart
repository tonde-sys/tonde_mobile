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

/// Calcule l'état d'ouverture d'une agence à l'instant [now].
///
/// Les horaires passent avant `isOpen` : ce drapeau est un instantané pris au
/// chargement de la liste, donc une liste ouverte à 16h55 continuerait
/// d'afficher « Ouverte » à 19h. Les horaires, eux, restent vrais.
///
/// Un `isOpen` à `false` **pendant** les heures d'ouverture est en revanche
/// respecté : c'est le signe d'une fermeture décidée par l'administrateur
/// (panne, événement), que les horaires ne peuvent pas connaître. On affiche
/// alors « Fermée » sans inventer d'heure de réouverture.
AgencyOpening agencyOpeningAt(Agency agency, DateTime now) {
  final opens = _minutesOf(agency.opensAt);
  final closes = _minutesOf(agency.closesAt);
  if (opens == null || closes == null) {
    return AgencyOpening(
      agency.isOpen ? AgencyOpeningState.open : AgencyOpeningState.closed,
    );
  }

  final minutes = now.hour * 60 + now.minute;
  // Créneau qui passe minuit (22:00 → 02:00) : la comparaison simple dirait
  // « fermé » toute la nuit alors que l'agence travaille.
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
