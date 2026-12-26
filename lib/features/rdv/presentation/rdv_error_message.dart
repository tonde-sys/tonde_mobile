import 'package:tonde/core/errors/app_exception.dart';
import 'package:tonde/features/rdv/domain/booking_service.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Traduit une erreur métier RDV (conflit 409, réseau, refus) en message
/// localisé affichable — jamais un `DioException` brut ni un code interne.
String rdvErrorMessage(AppLocalizations l10n, Object error) {
  String? code;
  if (error is BookingConflictException) {
    code = error.code;
    code ??= switch (error.message) {
      final m when m.contains('complet') => 'SLOT_FULL',
      final m when m.contains('déjà un rendez-vous') =>
        'BOOKING_ALREADY_ACTIVE',
      _ => null,
    };
  } else if (error is ApiException) {
    code = error.code;
    if (error.statusCode == 403) return l10n.rdvErrForbidden;
    if (code == null && error.statusCode >= 500) return l10n.rdvErrOfflineRetry;
  } else if (error is NetworkException || error is RequestTimeoutException) {
    return l10n.rdvErrOfflineRetry;
  }

  switch (code) {
    case 'SLOT_FULL':
    case 'SLOT_IN_PAST':
    case 'SLOT_CLOSED':
      return l10n.rdvErrSlotFull;
    case 'BOOKING_ALREADY_ACTIVE':
      return l10n.rdvErrAlreadyActive;
    case 'BOOKING_NOT_CANCELLABLE':
    case 'BOOKING_NOT_ACTIVE':
      return l10n.rdvErrNotCancellable;
    case 'BOOKING_NOT_TODAY':
      return l10n.rdvErrNotToday;
    case 'BOOKING_NOT_CONFIRMED':
      return l10n.rdvErrNotConfirmed;
    case 'MODULE_DISABLED':
      return l10n.rdvErrForbidden;
  }

  if (error is BookingConflictException) {
    // Conflit générique sans code : message clair de créneau indisponible.
    return l10n.rdvErrSlotFull;
  }
  return l10n.rdvErrOfflineRetry;
}

/// Libellé de fraîcheur « Créneaux mis à jour il y a X min ».
String rdvFreshnessLabel(
  AppLocalizations l10n,
  DateTime? updatedAt, {
  DateTime? now,
}) {
  if (updatedAt == null) return '';
  final reference = now ?? DateTime.now();
  final diffMinutes = reference.difference(updatedAt).inMinutes;
  if (diffMinutes < 1) return l10n.rdvUpdatedJustNow;
  return l10n.rdvUpdatedAgo(diffMinutes);
}
