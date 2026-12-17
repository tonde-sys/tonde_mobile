import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/app/theme/tonde_colors.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/brand_header.dart';
import 'package:tonde/core/widgets/skeleton.dart';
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
/// Parcours visiteur en six étapes : agence → service → date → créneau →
/// récapitulatif → confirmation. Chaque étape est un choix, jamais une
/// action irréversible : la réservation n'est créée qu'au dernier écran, sur
/// un bouton explicite. Un créneau complet reste affiché mais grisé.
class NewBookingPage extends ConsumerStatefulWidget {
  const NewBookingPage({super.key});

  @override
  ConsumerState<NewBookingPage> createState() => _NewBookingPageState();
}

class _NewBookingPageState extends ConsumerState<NewBookingPage> {
  /// Étape de récapitulatif : le créneau est choisi, il reste à confirmer.
  bool _reviewing = false;

  @override
  void dispose() {
    _reviewing = false;
    super.dispose();
  }

  void _startReview() {
    final slot = ref.read(bookingFlowControllerProvider).selectedSlot;
    if (slot == null) return;
    setState(() => _reviewing = true);
  }

  void _backToSlots() {
    setState(() => _reviewing = false);
  }

  Future<void> _pickDate(DateTime initial) async {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, now.day);
    final picked = await showCupertinoModalPopup<DateTime>(
      context: context,
      builder: (context) => _DatePickerSheet(
        initial: initial,
        firstDate: first,
        lastDate: first.add(const Duration(days: 60)),
        title: l10n.rdvPickDate,
      ),
    );
    if (picked == null || !mounted) return;
    await ref.read(bookingFlowControllerProvider.notifier).selectDate(picked);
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
      // Le créneau n'est plus disponible : on revient à la liste et on
      // recharge le jour pour montrer l'état réel de la file.
      _backToSlots();
      final date = ref.read(bookingFlowControllerProvider).selectedDate;
      if (date != null) {
        await ref
            .read(bookingFlowControllerProvider.notifier)
            .selectDate(date);
      }
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString());
    }
  }

  /// Accusé de réservation : confirmation, rappel de l'horaire, puis retour
  /// à l'onglet Rendez-vous où le nouveau rendez-vous apparaît.
  Future<void> _showSuccess(Booking booking) async {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final scheme = Theme.of(context).colorScheme;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: scheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TondeRadius.xl),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: RdvSuccessMark(
              // Le statut renvoyé par le backend dicte le message : une
              // demande `pending` n'est pas encore un rendez-vous confirmé.
              label: booking.status == BookingStatus.pending
                  ? l10n.rdvBookingPendingTitle
                  : l10n.rdvBookingConfirmed,
              body: booking.status == BookingStatus.pending
                  ? '${l10n.rdvBookingPendingBody}\n\n'
                      '${l10n.rdvSlotLabel} : '
                      '${_formatSlotStart(booking.slotStartAt, locale)}'
                  : '${l10n.rdvBookingConfirmedBody}\n\n'
                      '${l10n.rdvSlotLabel} : '
                      '${_formatSlotStart(booking.slotStartAt, locale)}',
              onClose: () => Navigator.of(context).pop(),
            ),
          ),
        ),
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  String _formatSlotStart(String? iso, Locale locale) {
    final parsed = DateTime.tryParse(iso ?? '');
    if (parsed == null) return '—';
    return RdvFormats.full(parsed.toLocal(), locale);
  }

  void _showError(String message) {
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${l10n.rdvBookingFailed} : $message')),
    );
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

    // Le récapitulatif remplace la liste tant qu'il est ouvert ; il se
    // referme tout seul après la confirmation.
    final reviewing = _reviewing && state.selectedSlot != null;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (reviewing)
                    IconButton(
                      tooltip: l10n.rdvBack,
                      onPressed: _backToSlots,
                      icon: const Icon(CupertinoIcons.arrow_left),
                    ),
                  Expanded(
                    child: BrandHeader(
                      titleRegion: Text(
                        l10n.rdvNewBookingTitle,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: reviewing
                    ? _ReviewPane(
                        state: state,
                        onConfirm: () => _book(state.selectedSlot!),
                        onBack: _backToSlots,
                      )
                    : state.error != null && state.agencies.isEmpty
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
                                          .read(bookingFlowControllerProvider
                                              .notifier)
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
                                            .read(bookingFlowControllerProvider
                                                .notifier)
                                            .selectService(service),
                                      ),
                                    ),
                                  if (state.hasService)
                                    _StepSection(
                                      index: 3,
                                      label: l10n.rdvStepDate,
                                      child: _DatePickerField(
                                        date: state.selectedDate,
                                        onTap: () => _pickDate(
                                          state.selectedDate ??
                                              DateTime.now(),
                                        ),
                                      ),
                                    ),
                                  if (state.hasService)
                                    _StepSection(
                                      index: 4,
                                      label: l10n.rdvStepSlot,
                                      child: _SlotList(
                                        state: state,
                                        onSelect: (slot) => ref
                                            .read(bookingFlowControllerProvider
                                                .notifier)
                                            .selectSlot(slot),
                                        onContinue: _startReview,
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
          .selectDate(state.selectedDate ?? DateTime.now());
    }
  }
}

/// Libellé du jour sélectionné : « Aujourd'hui » / « Demain » quand c'en est
/// un, sinon la date complète.
String _dayLabel(DateTime? date, AppLocalizations l10n, Locale locale) {
  if (date == null) return l10n.rdvPickDate;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(date.year, date.month, date.day);
  if (day == today) return l10n.rdvToday;
  if (day == today.add(const Duration(days: 1))) return l10n.rdvTomorrow;
  return RdvFormats.dayShort(date, locale);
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
                style: text.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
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

/// Liste des agences de l'organisation (étape 1).
class _AgencyList extends StatelessWidget {
  const _AgencyList({required this.state, required this.onTap});

  final BookingFlowState state;
  final ValueChanged<Agency> onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    if (state.agencies.isEmpty) {
      return _InlineHint(message: AppLocalizations.of(context).rdvNoAgency);
    }
    return Column(
      children: [
        for (final agency in state.agencies)
          RdvTapCard(
            onTap: () => onTap(agency),
            child: RdvCard(
              child: Row(
                children: [
                  RdvIconChip(
                    icon: CupertinoIcons.location,
                    color: scheme.primary,
                  ),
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
      return const _ServiceListSkeleton();
    }
    if (state.services.isEmpty) {
      return _InlineHint(message: AppLocalizations.of(context).rdvNoService);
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
      ],
    );
  }
}

/// Charge des services d'une agence : squelette, pas un spinner centré.
class _ServiceListSkeleton extends StatelessWidget {
  const _ServiceListSkeleton();

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: Column(
        children: const [
          SkeletonBox(height: 76, radius: TondeRadius.xl),
          SizedBox(height: 12),
          SkeletonBox(height: 76, radius: TondeRadius.xl),
          SizedBox(height: 12),
          SkeletonBox(height: 76, radius: TondeRadius.xl),
        ],
      ),
    );
  }
}

/// Champ de date (étape 3) : ouvre le sélecteur.
class _DatePickerField extends StatelessWidget {
  const _DatePickerField({required this.date, required this.onTap});

  final DateTime? date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TondeRadius.md),
          ),
        ),
        icon: const Icon(CupertinoIcons.calendar_today, size: 18),
        label: Text(_dayLabel(date, l10n, Localizations.localeOf(context))),
      ),
    );
  }
}

/// Liste des créneaux du jour (étape 4). Choisir un créneau ne réserve pas :
/// il active « Continuer », qui ouvre le récapitulatif — dernière étape avant
/// la confirmation.
class _SlotList extends StatelessWidget {
  const _SlotList({
    required this.state,
    required this.onSelect,
    required this.onContinue,
  });

  final BookingFlowState state;
  final ValueChanged<Slot> onSelect;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final date = state.selectedDate;

    if (state.error != null) {
      // Le chargement des créneaux a échoué après coup : on le dit dans
      // l'étape plutôt que de laisser l'utilisateur devant une liste vide.
      return _SlotErrorHint(message: state.error!);
    }
    if (date == null) {
      return _InlineHint(message: l10n.rdvChooseDateHint);
    }
    if (state.isLoadingSlots) {
      return const _SlotListSkeleton();
    }
    if (state.slots.isEmpty) {
      return _SlotEmptyHint(message: l10n.rdvNoSlots);
    }
    final selected = state.selectedSlot;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final slot in state.slots)
          _SlotCard(
            slot: slot,
            selected: selected?.id == slot.id,
            onSelect: () => onSelect(slot),
          ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            // Tant qu'aucun créneau n'est choisi, le bouton est inactif : la
            // réservation reste un geste délibéré.
            onPressed:
                selected != null && !state.isBooking ? onContinue : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(TondeRadius.md),
              ),
            ),
            child: Text(l10n.rdvContinue),
          ),
        ),
        if (selected == null) ...[
          const SizedBox(height: 8),
          Text(
            l10n.rdvChooseSlotHint,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ],
    );
  }
}

/// Carte de créneau : horaire, durée, places restantes.
///
/// Un créneau fermé (ou complet) reste affiché, grisé et non sélectionnable
/// — on sait ainsi que l'horaire existe mais n'est pas prenable.
class _SlotCard extends StatelessWidget {
  const _SlotCard({
    required this.slot,
    required this.selected,
    required this.onSelect,
  });

  final Slot slot;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final time = _formatTime(slot.startAt, Localizations.localeOf(context));
    final closed = slot.status == SlotStatus.closed;
    final unavailable = !slot.available;
    final accent = closed || slot.isFull
        ? scheme.onSurfaceVariant
        : TondeColors.success;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: RdvTapCard(
        // Un créneau indisponible reste affiché mais n'est pas tapable.
        onTap: unavailable ? null : onSelect,
        child: RdvCard(
          padding: const EdgeInsets.all(14),
          child: Container(
            decoration: selected
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(TondeRadius.md),
                    border: Border.all(
                      color: scheme.primary,
                      width: 2,
                    ),
                  )
                : null,
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                RdvIconChip(
                  icon: closed
                      ? CupertinoIcons.lock_fill
                      : CupertinoIcons.clock_fill,
                  color: accent,
                  size: 40,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        time,
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        closed
                            ? l10n.rdvSlotClosed
                            : slot.isFull
                                ? l10n.rdvSlotFull
                                : '${l10n.rdvSlotRemaining} ${slot.remaining}',
                        style: text.bodySmall?.copyWith(color: accent),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${l10n.rdvSlotDuration} : '
                        '${slot.durationMinutes} ${l10n.rdvMinutesUnit}',
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Icon(
                    CupertinoIcons.checkmark_circle_fill,
                    color: scheme.primary,
                    size: 22,
                  )
                else if (slot.isFull && !closed)
                  Icon(
                    CupertinoIcons.xmark_circle_fill,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }


  String _formatTime(String? iso, Locale locale) {
    final parsed = DateTime.tryParse(iso ?? '');
    if (parsed == null) return '—';
    return RdvFormats.time(parsed.toLocal(), locale);
  }
}

/// Charge des créneaux : squelette de cartes, pas un spinner centré.
class _SlotListSkeleton extends StatelessWidget {
  const _SlotListSkeleton();

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: Column(
        children: const [
          SkeletonBox(height: 92, radius: TondeRadius.xl),
          SizedBox(height: 10),
          SkeletonBox(height: 92, radius: TondeRadius.xl),
          SizedBox(height: 10),
          SkeletonBox(height: 92, radius: TondeRadius.xl),
        ],
      ),
    );
  }
}

/// Aucun créneau ce jour : icône, explication, invitation à changer de jour.
class _SlotEmptyHint extends StatelessWidget {
  const _SlotEmptyHint({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return RdvCard(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          RdvIconChip(
            icon: CupertinoIcons.calendar_badge_minus,
            color: scheme.onSurfaceVariant,
            size: 48,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.rdvNoSlotsHint,
            textAlign: TextAlign.center,
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Le chargement des créneaux a échoué : on reste dans le parcours, avec une
/// invitation à réessayer plutôt qu'un écran mort.
class _SlotErrorHint extends StatelessWidget {
  const _SlotErrorHint({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return RdvCard(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          RdvIconChip(
            icon: CupertinoIcons.wifi_slash,
            color: scheme.error,
            size: 48,
          ),
          const SizedBox(height: 12),
          Text(
            l10n.rdvErrorTitle,
            textAlign: TextAlign.center,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.rdvErrorHint,
            textAlign: TextAlign.center,
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Message court dans une étape (pas assez grave pour un écran d'erreur).
class _InlineHint extends StatelessWidget {
  const _InlineHint({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(
            CupertinoIcons.info_circle,
            size: 18,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Écran de chargement du flux : squelette d'étapes.
class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: Column(
        children: const [
          SkeletonBox(height: 76, radius: TondeRadius.xl),
          SizedBox(height: 12),
          SkeletonBox(height: 76, radius: TondeRadius.xl),
          SizedBox(height: 12),
          SkeletonBox(height: 76, radius: TondeRadius.xl),
        ],
      ),
    );
  }
}

/// Le flux est en erreur avant même d'avoir chargé une agence : on affiche
/// l'erreur à la place de la liste, avec un bouton pour réessayer.
class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RdvIconChip(
            icon: CupertinoIcons.exclamationmark_triangle,
            color: scheme.error,
            size: 56,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.rdvErrorTitle,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.rdvErrorHint,
            textAlign: TextAlign.center,
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(CupertinoIcons.arrow_clockwise, size: 18),
            label: Text(l10n.rdvRefresh),
          ),
        ],
      ),
    );
  }
}

/// Dernière étape : le récapitulatif, puis la confirmation.
///
/// Il reprend les quatre choix du parcours et ne réserve qu'à l'appui du
/// bouton de confirmation — jamais au simple choix du créneau.
class _ReviewPane extends StatelessWidget {
  const _ReviewPane({
    required this.state,
    required this.onConfirm,
    required this.onBack,
  });

  final BookingFlowState state;
  final VoidCallback onConfirm;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final agency = state.selectedAgency;
    final service = state.selectedService;
    final slot = state.selectedSlot;

    if (agency == null || service == null || slot == null) {
      return _InlineHint(message: l10n.rdvChooseSlotHint);
    }

    final date = state.selectedDate;
    final dateLabel = date == null
        ? '—'
        : _dayLabel(date, l10n, Localizations.localeOf(context));

    return ListView(
      padding: const EdgeInsets.only(bottom: 8),
      children: [
        RdvCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  RdvIconChip(
                    icon: CupertinoIcons.doc_text,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.rdvConfirmTitle,
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.rdvConfirmSummary,
                          style: text.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              RdvInfoLine(
                icon: CupertinoIcons.location,
                label: l10n.rdvSummaryAgency,
                value: agency.name,
              ),
              if (agency.address.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                RdvInfoLine(
                  icon: CupertinoIcons.map_pin,
                  label: l10n.rdvSummaryAddress,
                  value: agency.address,
                ),
              ],
              const SizedBox(height: 10),
              RdvInfoLine(
                icon: CupertinoIcons.square_on_square,
                label: l10n.rdvSummaryService,
                value: service.name,
              ),
              const SizedBox(height: 10),
              RdvInfoLine(
                icon: CupertinoIcons.calendar,
                label: l10n.rdvSummaryDate,
                value: dateLabel,
              ),
              const SizedBox(height: 10),
              RdvInfoLine(
                icon: CupertinoIcons.clock,
                label: l10n.rdvSummarySlot,
                value: _formatTime(
                  slot.startAt,
                  Localizations.localeOf(context),
                ),
              ),
              const SizedBox(height: 10),
              RdvInfoLine(
                icon: CupertinoIcons.timer,
                label: l10n.rdvSlotDuration,
                value: '${slot.durationMinutes} ${l10n.rdvMinutesUnit}',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: state.isBooking ? null : onConfirm,
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(TondeRadius.md),
              ),
            ),
            child: state.isBooking
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.rdvConfirmBook),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: onBack,
            child: Text(l10n.rdvBack),
          ),
        ),
      ],
    );
  }

  String _formatTime(String? iso, Locale locale) {
    final parsed = DateTime.tryParse(iso ?? '');
    if (parsed == null) return '—';
    return RdvFormats.time(parsed.toLocal(), locale);
  }
}

/// Sélecteur de date en feuille modale, à la Cupertino.
///
/// Un `showDatePicker` Material imposerait la locale MaterialLocalizations en
/// plus de la nôtre ; la feuille repart de nos propres libellés et garde le
/// sélecteur dans le style de l'application.
class _DatePickerSheet extends StatelessWidget {
  const _DatePickerSheet({
    required this.initial,
    required this.firstDate,
    required this.lastDate,
    required this.title,
  });

  final DateTime initial;
  final DateTime firstDate;
  final DateTime lastDate;
  final String title;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    var selected = initial.isBefore(firstDate)
        ? firstDate
        : (initial.isAfter(lastDate) ? lastDate : initial);
    selected = DateTime(selected.year, selected.month, selected.day);

    return Container(
      color: scheme.surfaceContainerLow,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(CupertinoIcons.xmark),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 216,
              child: CupertinoDatePicker(
                initialDateTime: selected,
                minimumDate: firstDate,
                maximumDate: lastDate,
                mode: CupertinoDatePickerMode.date,
                onDateTimeChanged: (value) {
                  selected = DateTime(value.year, value.month, value.day);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(selected),
                  child: Text(
                    MaterialLocalizations.of(context).okButtonLabel,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
