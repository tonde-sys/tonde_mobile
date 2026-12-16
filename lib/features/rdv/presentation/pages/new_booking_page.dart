import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/brand_header.dart';
import 'package:tonde/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/rdv/domain/booking_service.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/features/rdv/domain/entities/slot.dart';
import 'package:tonde/features/rdv/presentation/controllers/booking_flow_controller.dart';
import 'package:tonde/features/rdv/presentation/widgets/rdv_ui.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Écran de nouvelle réservation — lot B (RDV & créneaux).
///
/// Flux visiteur compact : agence → service → jour → créneau → confirmation.
/// Chaque étape charge la suivante. Un créneau plein est affiché mais grisé,
/// et ne peut être réservé. Après la réservation, un accusé est affiché et l'
/// écran revient à l'onglet Rendez-vous où le nouveau rendez-vous apparaît.
class NewBookingPage extends ConsumerStatefulWidget {
  const NewBookingPage({super.key});

  @override
  ConsumerState<NewBookingPage> createState() => _NewBookingPageState();
}

class _NewBookingPageState extends ConsumerState<NewBookingPage> {
  Future<void> _pickDate(DateTime initial) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 60)),
    );
    if (picked == null || !mounted) return;
    final service = ref.read(bookingFlowControllerProvider).selectedService;
    if (service == null) return;
    ref
        .read(bookingFlowControllerProvider.notifier)
        .selectServiceAndDate(service, date: picked);
  }

  Future<void> _book(Slot slot) async {
    try {
      final booking = await ref
          .read(bookingFlowControllerProvider.notifier)
          .book(slot);
      if (!mounted) return;
      await _showSuccess(booking);
    } on BookingConflictException catch (e) {
      if (!mounted) return;
      _showError(e.message);
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString());
    }
  }

  Future<void> _showSuccess(Booking booking) async {
    final l10n = AppLocalizations.of(context);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(
          CupertinoIcons.checkmark_circle_fill,
          size: 48,
          color: Color(0xFF16A34A),
        ),
        title: Text(l10n.rdvBookingConfirmed),
        content: Text(l10n.rdvBookingConfirmedBody),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.rdvViewBookings),
          ),
        ],
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  void _showError(String message) {
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('${l10n.rdvBookingFailed} : $message')));
  }

  @override
  Widget build(BuildContext context) {
    // ref.watch sur l'identité async : le widget rebuild dès qu'elle se
    // résout. Dès qu'une organisation est connue, on déclenche loadAgencies()
    // via un microtask (hors du build, pour respecter la règle Riverpod).
    final auth = ref.watch(authControllerProvider);
    if (auth.value?.organization != null) {
      Future.microtask(() {
        if (!mounted) return;
        final st = ref.read(bookingFlowControllerProvider);
        if (st.agencies.isEmpty && !st.isLoadingAgencies) {
          ref.read(bookingFlowControllerProvider.notifier).loadAgencies();
        }
      });
    }
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(bookingFlowControllerProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BrandHeader(
                titleRegion: Text(
                  l10n.rdvNewBookingTitle,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: state.error != null
                    ? _ErrorState(
                        message: state.error!,
                        onRetry: () => _retry(state),
                      )
                    : state.isLoadingAgencies
                        ? const _LoadingState()
                        : ListView(
                            padding: const EdgeInsets.only(bottom: 8),
                            children: [
                              _StepSection(
                                index: 1,
                                label: l10n.rdvStepAgency,
                                child: _AgencyList(
                                  state: state,
                                  onTap: (agency) => ref
                                      .read(bookingFlowControllerProvider.notifier)
                                      .selectAgency(agency),
                                ),
                              ),
                              if (state.hasAgency)
                                _StepSection(
                                  index: 2,
                                  label: l10n.rdvStepService,
                                  child: _ServiceList(
                                    state: state,
                                    onTap: (service) => ref
                                        .read(bookingFlowControllerProvider.notifier)
                                        .selectServiceAndDate(service),
                                  ),
                                ),
                              if (state.hasService)
                                _StepSection(
                                  index: 3,
                                  label: l10n.rdvStepSlot,
                                  child: _SlotList(
                                    state: state,
                                    onPickDate: () =>
                                        _pickDate(state.selectedDate ?? DateTime.now()),
                                    onBook: _book,
                                  ),
                                ),
                            ],
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _retry(BookingFlowState state) {
    if (state.agencies.isEmpty) {
      ref.read(bookingFlowControllerProvider.notifier).loadAgencies();
    } else if (state.selectedAgency != null && state.services.isEmpty) {
      ref
          .read(bookingFlowControllerProvider.notifier)
          .selectAgency(state.selectedAgency!);
    } else if (state.selectedService != null) {
      ref
          .read(bookingFlowControllerProvider.notifier)
          .selectServiceAndDate(state.selectedService!);
    }
  }
}

/// En-tête d'étape avec son numéro.
class _StepSection extends StatelessWidget {
  const _StepSection({
    required this.index,
    required this.label,
    required this.child,
  });

  final int index;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(TondeRadius.md),
                ),
                child: Text(
                  '$index',
                  style: TextStyle(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: text.labelLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            CupertinoIcons.exclamationmark_triangle,
            size: 48,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: Text(AppLocalizations.of(context).rdvRetry)),
        ],
      ),
    );
  }
}

/// Liste des agences (étape 1).
class _AgencyList extends StatelessWidget {
  const _AgencyList({required this.state, required this.onTap});

  final BookingFlowState state;
  final ValueChanged<Agency> onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        for (final agency in state.agencies)
          RdvTapCard(
            onTap: () => onTap(agency),
            child: RdvCard(
              child: Row(
                children: [
                  RdvIconChip(icon: CupertinoIcons.location, color: scheme.primary),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          agency.name,
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          agency.address,
                          style: text.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (state.selectedAgency?.id == agency.id)
                    Icon(
                      CupertinoIcons.checkmark_circle_fill,
                      color: scheme.primary,
                      size: 22,
                    ),
                ],
              ),
            ),
          ),
        if (state.agencies.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              AppLocalizations.of(context).rdvNoAgency,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ),
      ],
    );
  }
}

/// Liste des services de l'agence sélectionnée (étape 2).
class _ServiceList extends StatelessWidget {
  const _ServiceList({required this.state, required this.onTap});

  final BookingFlowState state;
  final ValueChanged<AgencyService> onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    if (state.isLoadingServices) {
      return const Padding(
        padding: EdgeInsets.only(top: 8),
        child: CircularProgressIndicator(),
      );
    }
    return Column(
      children: [
        for (final service in state.services)
          RdvTapCard(
            onTap: () => onTap(service),
            child: RdvCard(
              child: Row(
                children: [
                  RdvIconChip(
                    icon: CupertinoIcons.square_on_square,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          service.name,
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (service.description.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            service.description,
                            style: text.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (state.selectedService?.id == service.id)
                    Icon(
                      CupertinoIcons.checkmark_circle_fill,
                      color: scheme.primary,
                      size: 22,
                    ),
                ],
              ),
            ),
          ),
        if (state.services.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              AppLocalizations.of(context).rdvNoService,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}

/// Liste des créneaux du jour (étape 3) + confirmation.
class _SlotList extends StatelessWidget {
  const _SlotList({
    required this.state,
    required this.onPickDate,
    required this.onBook,
  });

  final BookingFlowState state;
  final VoidCallback onPickDate;
  final ValueChanged<Slot> onBook;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final date = state.selectedDate;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Sélecteur de jour.
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: onPickDate,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(TondeRadius.md),
              ),
            ),
            icon: const Icon(CupertinoIcons.calendar_today, size: 18),
            label: Text(
              date == null
                  ? l10n.rdvPickDate
                  : DateFormat('EEEE d MMM').format(date),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (state.isLoadingSlots)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: CircularProgressIndicator(),
          )
        else if (state.slots.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: Text(
                l10n.rdvNoSlots,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ),
          )
        else
          Column(
            children: [
              for (final slot in state.slots)
                _SlotCard(slot: slot, onBook: onBook),
            ],
          ),
      ],
    );
  }
}

/// Carte de créneau : horaire, place restante, bouton réserver.
class _SlotCard extends StatelessWidget {
  const _SlotCard({required this.slot, required this.onBook});

  final Slot slot;
  final ValueChanged<Slot> onBook;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final time = _formatTime(slot.startAt);
    final opaque = slot.isFull;

    return RdvCard(
      child: Row(
        children: [
          RdvIconChip(
            icon: CupertinoIcons.clock_fill,
            color: opaque ? scheme.onSurfaceVariant : scheme.primary,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  time,
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  opaque
                      ? l10n.rdvSlotFull
                      : '${l10n.rdvSlotRemaining} ${slot.remaining}',
                  style: text.bodySmall?.copyWith(
                    color: opaque
                        ? scheme.onSurfaceVariant
                        : scheme.primary,
                  ),
                ),
              ],
            ),
          ),
          FilledButton(
            onPressed: opaque ? null : () => onBook(slot),
            style: FilledButton.styleFrom(
              minimumSize: const Size(92, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(TondeRadius.md),
              ),
            ),
            child: Text(l10n.rdvBook),
          ),
        ],
      ),
    );
  }

  String _formatTime(String? iso) {
    final parsed = DateTime.tryParse(iso ?? '');
    if (parsed == null) return '—';
    return DateFormat('HH:mm').format(parsed.toLocal());
  }
}
