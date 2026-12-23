import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tonde/app/router/app_routes.dart';
import 'package:tonde/features/dashboard/presentation/controllers/dashboard_tab_provider.dart';
import 'package:tonde/features/rdv/data/rdv_device_actions.dart';
import 'package:tonde/features/rdv/data/slot_service_provider.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/domain/entities/slot.dart';
import 'package:tonde/features/rdv/presentation/controllers/booking_controller.dart';
import 'package:tonde/features/rdv/presentation/rdv_error_message.dart';
import 'package:tonde/features/rdv/presentation/widgets/slot_day_picker.dart';
import 'package:tonde/features/tickets/presentation/controllers/ticket_controller.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Annulation confirmée d'un RDV (utilisée dans Mes RDV et dans le détail).
Future<bool> cancelBookingWithConfirmation(
  BuildContext context,
  WidgetRef ref,
  Booking booking, {
  bool popOnSuccess = false,
}) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showCupertinoDialog<bool>(
    context: context,
    builder: (context) => CupertinoAlertDialog(
      title: Text(l10n.rdvCancel),
      content: Text(l10n.rdvCancelConfirmBody),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.rdvCancelConfirmNo),
        ),
        CupertinoDialogAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.rdvCancelConfirmYes),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;

  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  try {
    await ref
        .read(bookingsControllerProvider.notifier)
        .cancel(booking.id, organizationId: booking.organizationId);
  } on Object {
    if (context.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.rdvCancelFailed)));
    }
    return false;
  }
  messenger.showSnackBar(SnackBar(content: Text(l10n.rdvCancelled)));
  if (popOnSuccess) {
    navigator.pop();
  }
  return true;
}

/// Reprogrammation légère : même institution, agence et service — seul le créneau change.
Future<void> showRescheduleBookingSheet(BuildContext context, Booking booking) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: _RescheduleSheet(booking: booking),
    ),
  );
}

class _RescheduleSheet extends ConsumerStatefulWidget {
  const _RescheduleSheet({required this.booking});

  final Booking booking;

  @override
  ConsumerState<_RescheduleSheet> createState() => _RescheduleSheetState();
}

class _RescheduleSheetState extends ConsumerState<_RescheduleSheet> {
  late DateTime _selectedDate;
  DateTime? _availableMonth;
  Set<DateTime> _availableDates = const <DateTime>{};
  List<Slot> _slots = const <Slot>[];
  String? _selectedSlotId;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final start = widget.booking.slotStartAt == null
        ? DateTime.now().add(const Duration(days: 1))
        : (DateTime.tryParse(widget.booking.slotStartAt!)?.toLocal() ??
              DateTime.now().add(const Duration(days: 1)));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final candidate = DateTime(start.year, start.month, start.day);
    _selectedDate = candidate.isBefore(today) ? today : candidate;
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    try {
      final now = DateTime.now();
      final dates = await ref
          .read(slotServiceProvider)
          .availableDates(
            organizationId: widget.booking.organizationId,
            agencyId: widget.booking.agencyId,
            serviceId: widget.booking.serviceId,
            month: DateTime(now.year, now.month),
          );
      if (mounted) {
        setState(() {
          if (dates != null) {
            _availableDates = dates;
            _availableMonth = now;
          }
        });
      }
    } on Object {
      // Pastilles indicatives seulement.
    }
    await _loadDay(_selectedDate);
  }

  Future<void> _loadDay(DateTime day) async {
    setState(() {
      _loading = true;
      _error = null;
      _selectedDate = DateTime(day.year, day.month, day.day);
      _selectedSlotId = null;
    });
    try {
      final slots = await ref
          .read(slotServiceProvider)
          .availableSlots(
            organizationId: widget.booking.organizationId,
            agencyId: widget.booking.agencyId,
            serviceId: widget.booking.serviceId,
            date: _selectedDate,
          );
      if (!mounted) return;
      setState(() {
        _slots = slots;
        _loading = false;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _confirm() async {
    final slotId = _selectedSlotId;
    if (slotId == null || _saving) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      await ref
          .read(bookingsControllerProvider.notifier)
          .reschedule(widget.booking, slotId);
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.rdvRescheduleSuccess)),
      );
    } on Object {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = l10n.rdvRescheduleFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.rdvRescheduleTitle,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              [
                widget.booking.serviceName,
                widget.booking.branchName,
              ].where((s) => s != null && s.isNotEmpty).join(' · '),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            SlotDayPicker(
              selectedDate: _selectedDate,
              availableDates: _availableDates,
              availabilityUnknown: _availableMonth == null,
              slots: _slots,
              isLoading: _loading,
              selectedSlotId: _selectedSlotId,
              onRetry: () => _loadDay(_selectedDate),
              onDateSelected: _loadDay,
              onSlotSelected: (s) => setState(() => _selectedSlotId = s.id),
              onTakeOnSiteTicket: () {},
              onSubscribeAlert: () {},
            ),
            if (_error != null && _selectedSlotId != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _selectedSlotId == null || _saving ? null : _confirm,
              child: Text(
                _saving ? l10n.rdvPreparingTicket : l10n.rdvReschedule,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Transformation d'un RDV confirmé en ticket réel de la file d'attente, avec
/// affichage du numéro de ticket et raccourci vers l'onglet Tickets.
Future<void> convertBookingToTicket(
  BuildContext context,
  WidgetRef ref,
  Booking booking,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final container = ProviderScope.containerOf(context, listen: false);
  final router = GoRouter.maybeOf(context);
  final outerNavigator = Navigator.of(context);
  try {
    final result = await ref
        .read(bookingsControllerProvider.notifier)
        .convertToTicket(booking);
    ref.invalidate(activeTicketProvider);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.rdvConvertSuccess),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.rdvConvertTicketNumber),
            const SizedBox(height: 6),
            Text(
              result.ticketNumber ?? '—',
              style: Theme.of(dialogContext).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: Theme.of(dialogContext).colorScheme.primary,
              ),
            ),
            if (result.qrToken != null && result.qrToken!.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: 140,
                height: 140,
                child: QrImageView(
                  data: result.qrToken!,
                  size: 140,
                  padding: EdgeInsets.zero,
                  backgroundColor: Colors.white,
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              MaterialLocalizations.of(dialogContext).closeButtonLabel,
            ),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              container
                  .read(dashboardTabProvider.notifier)
                  .select(DashboardTabNotifier.tickets);
              if (router != null) {
                router.go(AppRoutes.home);
              } else if (outerNavigator.mounted) {
                outerNavigator.popUntil((route) => route.isFirst);
              }
            },
            child: Text(l10n.rdvViewMyTicket),
          ),
        ],
      ),
    );
  } on Object catch (e) {
    if (!context.mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(rdvErrorMessage(l10n, e))));
  }
}

/// Ouvre Itinéraire (application cartes) avec repli si aucune adresse ni GPS.
Future<void> launchBookingDirections(
  BuildContext context,
  Booking booking,
) async {
  final l10n = AppLocalizations.of(context);
  final ok = await openBookingDirections(booking);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.rdvDirectionsUnavailable)));
  }
}
