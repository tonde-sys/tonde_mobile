/// Actions appareil liées à un RDV : ajout direct au calendrier, partage du
/// reçu (pour un accès à l'accueil sans données mobiles) et itinéraire Maps.
library;

import 'package:add_2_calendar/add_2_calendar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

abstract class CalendarAdder {
  Future<bool> addBooking(Booking booking);
}

final class Add2CalendarAdder implements CalendarAdder {
  const Add2CalendarAdder();

  @override
  Future<bool> addBooking(Booking booking) async {
    final start = DateTime.tryParse(booking.slotStartAt ?? '')?.toLocal();
    if (start == null) return false;
    final parsedEnd = DateTime.tryParse(booking.slotEndAt ?? '')?.toLocal();
    final end =
        parsedEnd ??
        start.add(Duration(minutes: booking.slotDurationMinutes ?? 30));
    final title = booking.serviceName != null && booking.serviceName!.isNotEmpty
        ? 'RDV ${booking.serviceName}'
        : 'RDV TONDE ${booking.referenceCode ?? ''}'.trim();
    final location = [
      if (booking.branchName != null) booking.branchName!,
      if (booking.branchAddress != null) booking.branchAddress!,
    ].join(' · ');
    final description = [
      if (booking.referenceCode != null) 'Code RDV : ${booking.referenceCode}',
      if (booking.organizationName != null) booking.organizationName!,
      if (booking.requirements != null && booking.requirements!.isNotEmpty)
        booking.requirements!,
      'Présentez-vous 10 min avant à l\'accueil ou scannez votre code RDV.',
    ].join('\n');
    try {
      return await Add2Calendar.addEvent2Cal(
        Event(
          title: title,
          description: description,
          location: location.isEmpty ? (booking.branchCity ?? '') : location,
          startDate: start,
          endDate: end,
          timeZone: null,
          iosParams: const IOSParams(reminder: Duration(minutes: 10)),
        ),
      );
    } on Object {
      return false;
    }
  }
}

final calendarAdderProvider = Provider<CalendarAdder>(
  (ref) => const Add2CalendarAdder(),
);

abstract class ReceiptSharer {
  Future<void> shareReceipt(String text, {String? subject});
}

final class SharePlusReceiptSharer implements ReceiptSharer {
  const SharePlusReceiptSharer();

  @override
  Future<void> shareReceipt(String text, {String? subject}) async {
    await SharePlus.instance.share(ShareParams(text: text, subject: subject));
  }
}

final receiptSharerProvider = Provider<ReceiptSharer>(
  (ref) => const SharePlusReceiptSharer(),
);

/// Texte de reçu partageable par SMS, WhatsApp ou e-mail (aucun accès Internet
/// requis côté destinataire pour lire le code RDV et l'horaire).
String buildRdvReceiptText(AppLocalizations l10n, Booking booking) {
  final start = DateTime.tryParse(booking.slotStartAt ?? '')?.toLocal();
  final dateStr = start == null
      ? '—'
      : '${start.day.toString().padLeft(2, '0')}/${start.month.toString().padLeft(2, '0')}/${start.year}';
  final timeStr = start == null
      ? '—'
      : '${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}';
  return [
    'TONDE — ${l10n.rdvReceiptTitle}',
    if (booking.referenceCode != null)
      '${l10n.rdvReferenceCode} : ${booking.referenceCode}',
    if (booking.organizationName != null) booking.organizationName!,
    if (booking.branchName != null) booking.branchName!,
    if (booking.serviceName != null)
      '${l10n.rdvSummaryService} : ${booking.serviceName}',
    '${l10n.rdvSummaryDate} : $dateStr · $timeStr',
    l10n.rdvArrivalNotice,
    if (booking.requirements != null && booking.requirements!.isNotEmpty)
      '${l10n.rdvRequirementsLabel} : ${booking.requirements}',
  ].join('\n');
}

/// Ouvre l'application de cartes pour l'itinéraire vers l'agence du RDV.
Future<bool> openBookingDirections(Booking booking) async {
  final uri = directionsUriForBooking(booking);
  if (uri == null) return false;
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Object {
    return false;
  }
}

Uri? directionsUriForBooking(Booking booking) {
  if (booking.branchLatitude != null && booking.branchLongitude != null) {
    return Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${booking.branchLatitude},${booking.branchLongitude}',
    );
  }
  final address = [
    booking.branchAddress,
    booking.branchCity,
  ].where((s) => s != null && s.isNotEmpty).join(', ');
  if (address.isEmpty) return null;
  return Uri.parse(
    'https://www.google.com/maps/dir/?api=1&destination=${Uri.encodeComponent(address)}',
  );
}
