import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tonde/app/theme/tonde_colors.dart';
import 'package:tonde/app/theme/tonde_motion.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/skeleton.dart';
import 'package:tonde/features/rdv/domain/entities/slot.dart';
import 'package:tonde/features/rdv/presentation/pages/booking_calendar_page.dart';
import 'package:tonde/features/rdv/presentation/rdv_error_message.dart';
import 'package:tonde/features/rdv/presentation/widgets/rdv_ui.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Sélecteur de date et de créneaux (Parcours A étape 2, reprogrammation,
/// sélecteur de créneau de l'explorateur).
///
/// Refonte UI/UX :
/// - Bandeau horizontal couvrant 14 jours passés et 28 jours à venir : les
///   jours passés sont à gauche du jour sélectionné, les jours à venir à
///   droite. Le jour sélectionné est **centré** dans le bandeau et s'y
///   replace en douceur à chaque sélection.
/// - Horodatage « Créneaux mis à jour il y a X min » (+ mention cache hors ligne).
/// - Grille régulière (3 colonnes sur téléphone, plus sur tablette) Matin /
///   Après-midi : cartes uniformes, apparition en cascade, états clairs
///   (sélectionné plein, disponible bordé, complet estompé).
/// - État vide : « Aucun créneau disponible cette semaine » et les deux boutons
///   « Prendre un ticket sur place » et « Me prévenir si un créneau se libère ».
class SlotDayPicker extends StatefulWidget {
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
    this.onOpenCalendar,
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

  /// Ouvre un calendrier mensuel et renvoie la date choisie (ou `null` si
  /// annulé). Par défaut : pousse [BookingCalendarPage] et renvoie son résultat.
  final Future<DateTime?> Function(BuildContext context, DateTime initialDate)?
  onOpenCalendar;

  final void Function(DateTime date) onDateSelected;
  final void Function(Slot slot) onSlotSelected;
  final VoidCallback onTakeOnSiteTicket;
  final VoidCallback onSubscribeAlert;

  @override
  State<SlotDayPicker> createState() => _SlotDayPickerState();
}

class _SlotDayPickerState extends State<SlotDayPicker> {
  static const int pastDaysCount = 14;
  static const int futureDaysCount =
      28; // inclut aujourd'hui → 42 jours au total
  static const double inactiveWidth = SlotDayPickerItemMetrics.inactiveWidth;
  static const double activeWidth = SlotDayPickerItemMetrics.activeWidth;
  static const double itemSpacing = 8;
  static const double stride = inactiveWidth + itemSpacing;

  /// Onglet de période affiché : 0 = Matin, 1 = Après-midi.
  int _periodIndex = 0;
  String? _lastSyncedSlotId;

  static int get _totalDays => pastDaysCount + futureDaysCount;

  ScrollController? _scrollController;
  double? _lastViewportWidth;

  DateTime get _baseDay {
    final now = widget.today ?? DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static int _calendarDaysBetween(DateTime from, DateTime to) {
    final a = DateTime.utc(from.year, from.month, from.day);
    final b = DateTime.utc(to.year, to.month, to.day);
    return b.difference(a).inDays;
  }

  DateTime _dayAt(int index) =>
      _baseDay.add(Duration(days: index - pastDaysCount));

  int _indexForDate(DateTime date) =>
      (_calendarDaysBetween(_baseDay, date) + pastDaysCount).clamp(
        0,
        _totalDays - 1,
      );

  @override
  void didUpdateWidget(covariant SlotDayPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedDate.year != widget.selectedDate.year ||
        oldWidget.selectedDate.month != widget.selectedDate.month ||
        oldWidget.selectedDate.day != widget.selectedDate.day) {
      if (widget.selectedSlotId == null) _periodIndex = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _centerOnSelected(animate: true);
      });
    }
  }

  @override
  void dispose() {
    _scrollController?.dispose();
    super.dispose();
  }

  void _centerOnSelected({required bool animate}) {
    final controller = _scrollController;
    if (controller == null || !controller.hasClients) return;
    final target = (_indexForDate(widget.selectedDate) * stride).clamp(
      0.0,
      controller.position.maxScrollExtent,
    );
    if ((controller.offset - target).abs() < 1) return;
    if (!animate || TondeMotion.reduced(context)) {
      controller.jumpTo(target);
    } else {
      controller.animateTo(
        target,
        duration: TondeMotion.page,
        curve: TondeMotion.enter,
      );
    }
  }

  void _handleDayTap(DateTime day) {
    // Centrage immédiat au toucher pour un retour visuel instantané ; la
    // réponse de `didUpdateWidget` reste idempotente (même cible).
    final index = _indexForDate(day);
    final controller = _scrollController;
    if (controller != null && controller.hasClients) {
      final target = (index * stride).clamp(
        0.0,
        controller.position.maxScrollExtent,
      );
      if ((controller.offset - target).abs() >= 1) {
        if (TondeMotion.reduced(context)) {
          controller.jumpTo(target);
        } else {
          controller.animateTo(
            target,
            duration: TondeMotion.medium,
            curve: TondeMotion.enter,
          );
        }
      }
    }
    widget.onDateSelected(day);
  }

  void _stepDay(int delta) {
    final next = (_indexForDate(widget.selectedDate) + delta).clamp(
      0,
      _totalDays - 1,
    );
    _handleDayTap(_dayAt(next));
  }

  Future<void> _openCalendar() async {
    final initial = DateTime(
      widget.selectedDate.year,
      widget.selectedDate.month,
      widget.selectedDate.day,
    );
    final custom = widget.onOpenCalendar;
    final Future<DateTime?> future;
    if (custom != null) {
      future = custom(context, initial);
    } else {
      future = Navigator.of(context).push<DateTime>(
        MaterialPageRoute<DateTime>(
          builder: (_) => BookingCalendarPage(initialDate: initial),
        ),
      );
    }
    final picked = await future;
    if (!mounted || picked == null) return;
    _handleDayTap(DateTime(picked.year, picked.month, picked.day));
  }

  bool _isAvailableDay(DateTime day) {
    if (widget.availabilityUnknown) return false;
    for (final d in widget.availableDates) {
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
    final locale = Localizations.localeOf(context);
    final now = widget.today ?? DateTime.now();
    final selectedDate = widget.selectedDate;
    final isTodaySelected = _calendarDaysBetween(_baseDay, selectedDate) == 0;

    // Synchronise l'onglet Matin/Après-midi avec un créneau sélectionné (ex. RDV initial).
    if (widget.selectedSlotId != _lastSyncedSlotId) {
      _lastSyncedSlotId = widget.selectedSlotId;
      if (widget.selectedSlotId != null) {
        for (final slot in widget.slots) {
          if (slot.id == widget.selectedSlotId) {
            _periodIndex = slot.isMorning ? 0 : 1;
            break;
          }
        }
      }
    }

    final morning = widget.slots
        .where((s) => s.isMorning)
        .toList(growable: false);
    final afternoon = widget.slots
        .where((s) => !s.isMorning)
        .toList(growable: false);
    final showingMorning = _periodIndex == 0;
    final activePeriodSlots = showingMorning ? morning : afternoon;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    key: const ValueKey('rdv-carousel-month-label'),
                    RdvFormats.capitalize(
                      RdvFormats.month(selectedDate, locale),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.rdvCarouselHint,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: scheme.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(TondeRadius.md),
              child: InkWell(
                key: const ValueKey('rdv-open-calendar-button'),
                onTap: _openCalendar,
                borderRadius: BorderRadius.circular(TondeRadius.md),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 42),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.calendar,
                          size: 15,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          l10n.rdvSeeCalendar,
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            color: scheme.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final viewportWidth = constraints.maxWidth;
            // 34 px réservés de chaque côté aux flèches : elles ne recouvrent
            // jamais le numéro des cartes voisines visibles en entier.
            const gutter = 34.0;
            final listWidth = math.max(80.0, viewportWidth - gutter * 2);
            final sidePadding = math.max(24.0, (listWidth - activeWidth) / 2);
            final initialOffset = _indexForDate(selectedDate) * stride;

            if (_scrollController == null) {
              _scrollController = ScrollController(
                initialScrollOffset: initialOffset,
              );
              _lastViewportWidth = viewportWidth;
            } else if (_lastViewportWidth != viewportWidth) {
              _lastViewportWidth = viewportWidth;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _centerOnSelected(animate: false);
              });
            }

            final selectedIndex = _indexForDate(selectedDate);
            return SizedBox(
              height: 128,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    left: gutter,
                    right: gutter,
                    child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (rect) => LinearGradient(
                        colors: [
                          Colors.transparent,
                          Colors.white,
                          Colors.white,
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.13, 0.87, 1.0],
                      ).createShader(rect),
                      child: ListView.separated(
                        controller: _scrollController,
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.symmetric(horizontal: sidePadding),
                        itemCount: _totalDays,
                        separatorBuilder: (_, _) =>
                            const SizedBox(width: itemSpacing),
                        itemBuilder: (context, index) {
                          final day = _dayAt(index);
                          final selected =
                              selectedDate.year == day.year &&
                              selectedDate.month == day.month &&
                              selectedDate.day == day.day;
                          final isPast = day.isBefore(_baseDay);
                          return Center(
                            child: _DayCard(
                              key: ValueKey(
                                'rdv-day-${day.year}-${day.month}-${day.day}',
                              ),
                              day: day,
                              label: RdvFormats.capitalize(
                                RdvFormats.weekdayShort(day, locale),
                              ),
                              monthLabel: RdvFormats.monthBadge(day, locale),
                              selected: selected,
                              isPast: isPast,
                              isToday: day == _baseDay,
                              hasOpen: _isAvailableDay(day),
                              onTap: () => _handleDayTap(day),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    left: 2,
                    child: _CarouselArrowButton(
                      key: const ValueKey('rdv-prev-day-button'),
                      icon: CupertinoIcons.chevron_left,
                      onTap: selectedIndex > 0 ? () => _stepDay(-1) : null,
                    ),
                  ),
                  Positioned(
                    right: 2,
                    child: _CarouselArrowButton(
                      key: const ValueKey('rdv-next-day-button'),
                      icon: CupertinoIcons.chevron_right,
                      onTap: selectedIndex < _totalDays - 1
                          ? () => _stepDay(1)
                          : null,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        _CarouselIndicator(
          index: _indexForDate(selectedDate),
          count: _totalDays,
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Icon(CupertinoIcons.time, size: 19, color: scheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.rdvSelectSlotTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            if (isTodaySelected) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(TondeRadius.pill),
                ),
                child: Text(
                  l10n.rdvToday,
                  style: text.labelSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        if (widget.isLoading)
          const _SlotsSkeletonGrid()
        else if (widget.error != null && widget.slots.isEmpty)
          _EmptySlotsCard(
            icon: CupertinoIcons.wifi_slash,
            title: l10n.rdvErrOfflineRetry,
            actionLabel: l10n.rdvRetry,
            actionIcon: CupertinoIcons.arrow_clockwise,
            onAction: widget.onRetry,
            secondaryLabel: l10n.rdvNotifyIfSlotOpens,
            onSecondary: widget.onSubscribeAlert,
            alertSubscribed: widget.alertSubscribed,
          )
        else if (widget.slots.isEmpty)
          _EmptySlotsCard(
            title: l10n.rdvNoSlotsThisWeek,
            body: l10n.rdvNoSlotsHint,
            actionLabel: l10n.rdvTakeOnSiteTicket,
            onAction: widget.onTakeOnSiteTicket,
            secondaryLabel: l10n.rdvNotifyIfSlotOpens,
            onSecondary: widget.onSubscribeAlert,
            alertSubscribed: widget.alertSubscribed,
          )
        else ...[
          _PeriodTabs(
            morningLabel: l10n.rdvMorning,
            afternoonLabel: l10n.rdvAfternoon,
            periodIndex: _periodIndex,
            onChanged: (index) => setState(() => _periodIndex = index),
          ),
          const SizedBox(height: 12),
          if (activePeriodSlots.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(TondeRadius.md),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                l10n.rdvSlotGridEmptyDay,
                textAlign: TextAlign.center,
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            )
          else
            _SlotGrid(
              key: ValueKey(
                showingMorning
                    ? 'rdv-morning-grid-${selectedDate.day}'
                    : 'rdv-afternoon-grid-${selectedDate.day}',
              ),
              date: selectedDate,
              slots: activePeriodSlots,
              selectedSlotId: widget.selectedSlotId,
              onSlotSelected: widget.onSlotSelected,
            ),
        ],
        if (widget.updatedAt != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.only(left: 12, right: 4),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(TondeRadius.pill),
            ),
            child: Row(
              children: [
                Icon(
                  widget.fromCache
                      ? CupertinoIcons.wifi_slash
                      : CupertinoIcons.bolt_fill,
                  size: 13,
                  color: scheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.fromCache
                        ? l10n.rdvSlotsFromCache
                        : rdvFreshnessLabel(l10n, widget.updatedAt, now: now),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                InkWell(
                  key: const ValueKey('rdv-refresh-slots'),
                  onTap: widget.onRetry,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(
                      CupertinoIcons.arrow_clockwise,
                      size: 16,
                      color: scheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Bouton fléché circulaire blanc superposé aux extrémités du carousel.
class _CarouselArrowButton extends StatelessWidget {
  const _CarouselArrowButton({
    super.key,
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    return Material(
      color: scheme.surfaceContainerLow,
      shape: const CircleBorder(),
      elevation: 2.5,
      shadowColor: scheme.shadow.withValues(alpha: 0.22),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 30,
          height: 30,
          child: Icon(
            icon,
            size: 15,
            color: enabled
                ? scheme.primary
                : scheme.onSurfaceVariant.withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }
}

/// Indicateur de progression à 4 segments sous le carousel.
class _CarouselIndicator extends StatelessWidget {
  const _CarouselIndicator({required this.index, required this.count});

  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final activeSegment = count <= 1 ? 0 : ((index * 4) ~/ count).clamp(0, 3);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(width: 5),
          AnimatedContainer(
            duration: TondeMotion.medium,
            curve: TondeMotion.enter,
            width: i == activeSegment ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: i == activeSegment
                  ? scheme.primary
                  : scheme.primary.withValues(alpha: 0.30),
              borderRadius: BorderRadius.circular(TondeRadius.pill),
            ),
          ),
        ],
      ],
    );
  }
}

/// Carte de jour extensible façon GPT : compacte blanche avec pastille de
/// disponibilité, ou grande carte bleue en dégradé avec coche blanche quand
/// elle est sélectionnée. La largeur et la hauteur s'animent en douceur.
class _DayCard extends StatelessWidget {
  const _DayCard({
    super.key,
    required this.day,
    required this.label,
    required this.monthLabel,
    required this.selected,
    required this.isPast,
    required this.isToday,
    required this.hasOpen,
    required this.onTap,
  });

  final DateTime day;
  final String label;
  final String monthLabel;
  final bool selected;
  final bool isPast;
  final bool isToday;
  final bool hasOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final inactiveFg = isPast
        ? scheme.onSurfaceVariant.withValues(alpha: 0.7)
        : scheme.onSurface;

    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: PressScale(
          child: AnimatedContainer(
            duration: TondeMotion.medium,
            curve: TondeMotion.enter,
            width: selected
                ? SlotDayPickerItemMetrics.activeWidth
                : SlotDayPickerItemMetrics.inactiveWidth,
            height: selected
                ? SlotDayPickerItemMetrics.activeHeight
                : SlotDayPickerItemMetrics.inactiveHeight,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              gradient: selected
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        scheme.primary,
                        TondeColors.passDeepBlue(scheme.primary),
                      ],
                    )
                  : null,
              color: selected
                  ? null
                  : (isToday
                        ? scheme.primary.withValues(alpha: 0.10)
                        : scheme.surfaceContainerLow),
              borderRadius: BorderRadius.circular(TondeRadius.lg + 4),
              border: Border.all(
                color: selected
                    ? Colors.transparent
                    : isToday
                    ? scheme.primary.withValues(alpha: 0.45)
                    : scheme.outlineVariant.withValues(alpha: 0.45),
                width: selected ? 0 : 1,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: scheme.primary.withValues(alpha: 0.28),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: scheme.shadow.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: selected
                        ? scheme.onPrimary.withValues(alpha: 0.95)
                        : inactiveFg,
                    fontWeight: FontWeight.w600,
                    fontSize: selected ? 12.5 : 11.5,
                    height: 1.1,
                  ),
                ),
                SizedBox(height: selected ? 3 : 2),
                Text(
                  '${day.day}',
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    color: selected ? scheme.onPrimary : inactiveFg,
                    fontWeight: FontWeight.w800,
                    fontSize: selected ? 28 : 20,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  monthLabel,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: selected
                        ? scheme.onPrimary.withValues(alpha: 0.92)
                        : scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                    fontSize: selected ? 12 : 10.5,
                    height: 1.1,
                  ),
                ),
                SizedBox(height: selected ? 6 : 7),
                if (selected)
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      CupertinoIcons.checkmark_alt,
                      size: 14,
                      color: scheme.primary,
                    ),
                  )
                else
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: hasOpen
                          ? (isPast
                                ? TondeColors.success.withValues(alpha: 0.45)
                                : TondeColors.success)
                          : scheme.outline.withValues(alpha: 0.45),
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

/// Dimensions partagées des cartes de jour extensibles.
abstract final class SlotDayPickerItemMetrics {
  static const double inactiveWidth = 60;
  static const double activeWidth = 100;
  static const double inactiveHeight = 102;
  static const double activeHeight = 122;

  // Conservés pour compatibilité éventuelle.
  static const double width = inactiveWidth;
  static const double height = inactiveHeight;
}

/// Deux onglets segmentés « Matin » et « Après-midi » façon GPT image 2 :
/// pilule bleue active avec icône soleil/lune, piste bleu très pâle.
class _PeriodTabs extends StatelessWidget {
  const _PeriodTabs({
    required this.morningLabel,
    required this.afternoonLabel,
    required this.periodIndex,
    required this.onChanged,
  });

  final String morningLabel;
  final String afternoonLabel;
  final int periodIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(TondeRadius.pill),
      ),
      child: Row(
        children: [
          Expanded(
            child: _PeriodTabButton(
              key: const ValueKey('rdv-period-morning'),
              label: morningLabel,
              icon: CupertinoIcons.sun_max_fill,
              selected: periodIndex == 0,
              iconColor: periodIndex == 0 ? TondeColors.star : scheme.primary,
              onTap: () => onChanged(0),
            ),
          ),
          Expanded(
            child: _PeriodTabButton(
              key: const ValueKey('rdv-period-afternoon'),
              label: afternoonLabel,
              icon: CupertinoIcons.moon_fill,
              selected: periodIndex == 1,
              iconColor: periodIndex == 1 ? scheme.onPrimary : scheme.primary,
              onTap: () => onChanged(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodTabButton extends StatelessWidget {
  const _PeriodTabButton({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.iconColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(TondeRadius.pill),
          child: AnimatedContainer(
            duration: TondeMotion.fast,
            curve: TondeMotion.enter,
            decoration: BoxDecoration(
              color: selected ? scheme.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(TondeRadius.pill),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: scheme.primary.withValues(alpha: 0.24),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: iconColor),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected
                          ? scheme.onPrimary
                          : scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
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

/// Grille compacte des horaires de la période choisie (4 colonnes sur
/// téléphone standard, 3 sur très petit écran, 5 sur largeur étendue).
class _SlotGrid extends StatelessWidget {
  const _SlotGrid({
    super.key,
    required this.date,
    required this.slots,
    required this.selectedSlotId,
    required this.onSlotSelected,
  });

  final DateTime date;
  final List<Slot> slots;
  final String? selectedSlotId;
  final void Function(Slot slot) onSlotSelected;

  @override
  Widget build(BuildContext context) {
    final dateKey = '${date.year}-${date.month}-${date.day}';

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final crossAxis = maxW >= 560 ? 5 : (maxW >= 330 ? 4 : 3);
        const spacing = 8.0;
        final cardWidth = (maxW - spacing * (crossAxis - 1)) / crossAxis;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (var i = 0; i < slots.length; i++)
              FadeSlideIn(
                key: ValueKey('slot-$dateKey-${slots[i].id}'),
                order: i,
                child: SizedBox(
                  width: cardWidth,
                  child: _SlotChip(
                    slot: slots[i],
                    selected: slots[i].id == selectedSlotId,
                    onTap: () => onSlotSelected(slots[i]),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Carte de créneau uniforme : heure lisible en grand, disponibilité courte
/// en dessous ; plein et contrasté quand sélectionné, estompé quand complet.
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

    final statusLabel = available
        ? (slot.remaining > 0
              ? l10n.rdvSlotPlaces(slot.remaining)
              : l10n.rdvSlotAvailable)
        : l10n.rdvSlotFull;

    return Semantics(
      button: true,
      enabled: available,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(TondeRadius.md),
        child: PressScale(
          child: InkWell(
            onTap: available ? onTap : null,
            borderRadius: BorderRadius.circular(TondeRadius.md),
            child: AnimatedContainer(
              duration: TondeMotion.fast,
              curve: TondeMotion.enter,
              height: 62,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              decoration: BoxDecoration(
                color: selected
                    ? scheme.primary
                    : available
                    ? scheme.surfaceContainerLow
                    : scheme.surfaceContainerHighest.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(TondeRadius.md),
                border: Border.all(
                  color: selected
                      ? scheme.primary
                      : available
                      ? scheme.outlineVariant.withValues(alpha: 0.55)
                      : Colors.transparent,
                  width: selected ? 1.4 : 1,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: scheme.primary.withValues(alpha: 0.22),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        timeLabel,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          height: 1.15,
                          color: selected
                              ? scheme.onPrimary
                              : available
                              ? scheme.onSurface
                              : scheme.onSurfaceVariant.withValues(alpha: 0.6),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        statusLabel,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? scheme.onPrimary.withValues(alpha: 0.94)
                              : available
                              ? scheme.primary
                              : scheme.onSurfaceVariant.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                  if (selected)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          CupertinoIcons.checkmark_alt,
                          size: 10,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SlotsSkeletonGrid extends StatelessWidget {
  const _SlotsSkeletonGrid();

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: LayoutBuilder(
        builder: (context, constraints) {
          const spacing = 10.0;
          final cardWidth = (constraints.maxWidth - spacing * 2) / 3;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (var i = 0; i < 6; i++)
                SkeletonBox(
                  width: cardWidth,
                  height: 66,
                  radius: TondeRadius.lg,
                ),
            ],
          );
        },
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
    this.icon = CupertinoIcons.calendar_badge_minus,
    this.actionIcon = CupertinoIcons.ticket,
    this.body,
  });

  final String title;
  final String? body;
  final IconData icon;
  final String actionLabel;
  final IconData actionIcon;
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
          Center(
            child: RdvIconChip(icon: icon, color: scheme.primary, size: 48),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (body != null) ...[
            const SizedBox(height: 6),
            Text(
              body!,
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onAction,
            icon: Icon(actionIcon, size: 18),
            label: Text(actionLabel, textAlign: TextAlign.center),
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
