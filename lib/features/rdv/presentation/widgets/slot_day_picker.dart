import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/features/rdv/domain/entities/slot.dart';
import 'package:tonde/features/rdv/presentation/rdv_error_message.dart';
import 'package:tonde/features/rdv/presentation/widgets/rdv_ui.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';
import 'package:intl/intl.dart';

/// Sélecteur de créneaux réutilisable (Parcours A étape 2, reprogrammation,
/// sélecteur de créneau de l'explorateur).
///
/// - Bandeau horizontal de 14 jours avec pastilles des jours ouverts.
/// - Horodatage « Créneaux mis à jour il y a X min » (+ mention cache hors ligne).
/// - Grille Matin / Après-midi avec places restantes, « Disponible » / « Complet ».
/// - État vide : « Aucun créneau disponible cette semaine » et les deux boutons
///   « Prendre un ticket sur place » et « Me prévenir si un créneau se libère ».
class SlotDayPicker extends StatelessWidget {
  const SlotDayPicker({
    super.key,
    required this.selectedDate,
    required this.availableDates,
    required this.slots,
    required this.isLoading,
    required this.onDateSelected,
    required this.onSlotSelected,
    required this.onTakeOnSiteTicket,
    required this.onSubscribeAlert,
    this.selectedSlotId,
    this.error,
    required this.onRetry,
    this.updatedAt,
    this.fromCache = false,
    this.alertSubscribed = false,
    this.availabilityUnknown = false,
    this.today,
  });

  final DateTime selectedDate;
  final Set<DateTime> availableDates;
  final List<Slot> slots;
  final bool isLoading;
  final String? error;
  final String? selectedSlotId;
  final VoidCallback onRetry;
  final DateTime? updatedAt;
  final bool fromCache;
  final bool alertSubscribed;
  final bool availabilityUnknown;
  final DateTime? today;

  final void Function(DateTime date) onDateSelected;
  final void Function(Slot slot) onSlotSelected;
  final VoidCallback onTakeOnSiteTicket;
  final VoidCallback onSubscribeAlert;

  bool _isAvailableDay(DateTime day) {
    if (availabilityUnknown) return false;
    for (final d in availableDates) {
      if (d.year == day.year && d.month == day.month && d.day == day.day) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final now = today ?? DateTime.now();
    final baseDay = DateTime(now.year, now.month, now.day);

    final morning = slots.where((s) => s.isMorning).toList(growable: false);
    final afternoon = slots.where((s) => !s.isMorning).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 86,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 14,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final day = baseDay.add(Duration(days: index));
              final selected =
                  selectedDate.year == day.year &&
                  selectedDate.month == day.month &&
                  selectedDate.day == day.day;
              final hasOpen = _isAvailableDay(day);
              return GestureDetector(
                onTap: () => onDateSelected(day),
                child: Container(
                  width: 64,
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 4,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? scheme.primary
                        : scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(TondeRadius.md),
                    border: Border.all(
                      color: selected
                          ? scheme.primary
                          : scheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat.E(locale).format(day),
                        maxLines: 1,
                        style: text.labelSmall?.copyWith(
                          color: selected
                              ? scheme.onPrimary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${day.day}',
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: selected ? scheme.onPrimary : scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: !hasOpen
                              ? Colors.transparent
                              : selected
                              ? scheme.onPrimary
                              : scheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                RdvFormats.day(selectedDate, Localizations.localeOf(context)),
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            if (updatedAt != null) ...[
              Icon(
                fromCache ? CupertinoIcons.wifi_slash : Icons.update_outlined,
                size: 14,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  fromCache
                      ? l10n.rdvSlotsFromCache
                      : rdvFreshnessLabel(l10n, updatedAt, now: now),
                  style: text.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        if (isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CupertinoActivityIndicator(radius: 16)),
          )
        else if (error != null && slots.isEmpty)
          _EmptySlotsCard(
            title: l10n.rdvErrOfflineRetry,
            actionLabel: l10n.rdvRetry,
            onAction: onRetry,
            secondaryLabel: l10n.rdvNotifyIfSlotOpens,
            onSecondary: onSubscribeAlert,
            alertSubscribed: alertSubscribed,
          )
        else if (slots.isEmpty)
          _EmptySlotsCard(
            title: l10n.rdvNoSlotsThisWeek,
            body: l10n.rdvNoSlotsHint,
            actionLabel: l10n.rdvTakeOnSiteTicket,
            onAction: onTakeOnSiteTicket,
            secondaryLabel: l10n.rdvNotifyIfSlotOpens,
            onSecondary: onSubscribeAlert,
            alertSubscribed: alertSubscribed,
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (morning.isNotEmpty) ...[
                Text(
                  l10n.rdvMorning,
                  style: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                _SlotWrap(
                  slots: morning,
                  selectedSlotId: selectedSlotId,
                  onSlotSelected: onSlotSelected,
                ),
                const SizedBox(height: 16),
              ],
              if (afternoon.isNotEmpty) ...[
                Text(
                  l10n.rdvAfternoon,
                  style: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                _SlotWrap(
                  slots: afternoon,
                  selectedSlotId: selectedSlotId,
                  onSlotSelected: onSlotSelected,
                ),
              ],
            ],
          ),
      ],
    );
  }
}

class _SlotWrap extends StatelessWidget {
  const _SlotWrap({
    required this.slots,
    required this.selectedSlotId,
    required this.onSlotSelected,
  });

  final List<Slot> slots;
  final String? selectedSlotId;
  final void Function(Slot slot) onSlotSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final slot in slots)
          _SlotChip(
            slot: slot,
            selected: slot.id == selectedSlotId,
            onTap: () => onSlotSelected(slot),
          ),
      ],
    );
  }
}

class _SlotChip extends StatelessWidget {
  const _SlotChip({
    required this.slot,
    required this.selected,
    required this.onTap,
  });

  final Slot slot;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final available = slot.available && slot.status == SlotStatus.open;
    final timeLabel =
        slot.startTime ??
        (slot.startDateTime != null
            ? RdvFormats.time(
                slot.startDateTime!.toLocal(),
                Localizations.localeOf(context),
              )
            : slot.startAt);

    return Semantics(
      button: true,
      enabled: available,
      child: Material(
        color: selected
            ? scheme.primaryContainer
            : available
            ? scheme.surface
            : scheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(TondeRadius.md),
        child: InkWell(
          onTap: available ? onTap : null,
          borderRadius: BorderRadius.circular(TondeRadius.md),
          child: Container(
            width: 112,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(TondeRadius.md),
              border: Border.all(
                color: selected
                    ? scheme.primary
                    : available
                    ? scheme.primary.withValues(alpha: 0.35)
                    : scheme.outlineVariant,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  timeLabel,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: available
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  available
                      ? (slot.remaining > 0
                            ? '${l10n.rdvSlotAvailable} · ${slot.remaining}'
                            : l10n.rdvSlotAvailable)
                      : l10n.rdvSlotFull,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: available ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptySlotsCard extends StatelessWidget {
  const _EmptySlotsCard({
    required this.title,
    required this.actionLabel,
    required this.onAction,
    required this.secondaryLabel,
    required this.onSecondary,
    required this.alertSubscribed,
    this.body,
  });

  final String title;
  final String? body;
  final String actionLabel;
  final VoidCallback onAction;
  final String secondaryLabel;
  final VoidCallback onSecondary;
  final bool alertSubscribed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return RdvCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (body != null) ...[
            const SizedBox(height: 6),
            Text(
              body!,
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onAction,
            icon: const Icon(CupertinoIcons.ticket, size: 18),
            label: Text(actionLabel),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: alertSubscribed ? null : onSecondary,
            icon: Icon(
              alertSubscribed
                  ? CupertinoIcons.checkmark_alt_circle
                  : CupertinoIcons.bell,
              size: 18,
            ),
            label: Text(secondaryLabel, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}
