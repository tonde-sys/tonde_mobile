import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/brand_header.dart';
import 'package:tonde/core/widgets/skeleton.dart';
import 'package:tonde/features/rdv/presentation/controllers/booking_flow_controller.dart';
import 'package:tonde/features/rdv/presentation/rdv_clock_provider.dart';
import 'package:tonde/features/rdv/presentation/widgets/rdv_ui.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Calendrier de sélection de la date — étape 3 du parcours de réservation.
///
/// Contrairement à un sélecteur `CupertinoDatePicker`, la carte montre le
/// **mois** et distingue les jours qui ont au moins un créneau publié de ceux
/// qui n'en ont pas. La disponibilité par mois n'est pas encore exposée par le
/// backend : tant qu'elle manque, tous les jours futurs restent sélectionnables
/// et la légende le dit (voir `SlotService.availableDates`).
class BookingCalendarPage extends ConsumerStatefulWidget {
  const BookingCalendarPage({super.key, this.initialDate});

  /// Jour pré-sélectionné à l'ouverture (celui du flux, s'il y en a un).
  final DateTime? initialDate;

  @override
  ConsumerState<BookingCalendarPage> createState() =>
      _BookingCalendarPageState();
}

class _BookingCalendarPageState extends ConsumerState<BookingCalendarPage> {
  late DateTime _month;
  DateTime? _selected;

  @override
  void initState() {
    super.initState();
    // `read` (pas `watch`) : l'état se fige à l'ouverture de la page, et un
    // provider ne se lit jamais pendant la construction.
    final now = ref.read(rdvClockProvider)();
    final initial = widget.initialDate ?? now;
    _month = DateTime(initial.year, initial.month);
    _selected = initial;
  }

  void _changeMonth(int delta) {
    // Le chargement du nouveau mois est déclenché par `build`, qui observe le
    // mois affiché — un provider ne se modifie jamais pendant la construction.
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  void _select(DateTime day) {
    setState(() => _selected = day);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context);
    final state = ref.watch(bookingFlowControllerProvider);
    final agency = state.selectedAgency;
    final service = state.selectedService;

    final now = ref.watch(rdvClockProvider)();
    final todayDay = DateTime(now.year, now.month, now.day);
    final monthStart = DateTime(_month.year, _month.month);
    final monthEnd = DateTime(_month.year, _month.month + 1, 0);
    final bounds = state.availabilityMonth == monthStart;

    // Le calendrier peut être ouvert avant que l'agence et le service soient
    // connus (étapes 1 et 2 non franchies) : la disponibilité du mois n'a pas
    // pu être chargée à l'ouverture. Dès que le contexte est disponible, on la
    // déclenche — hors du build, comme partout dans ce projet.
    if (state.hasAgency &&
        state.hasService &&
        !bounds &&
        !state.isLoadingAvailability &&
        state.availabilityError == null) {
      Future.microtask(() {
        if (!mounted) return;
        ref
            .read(bookingFlowControllerProvider.notifier)
            .loadAvailableDates(monthStart);
      });
    }

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: l10n.rdvBack,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(CupertinoIcons.arrow_left),
                  ),
                  Expanded(
                    child: BrandHeader(
                      titleRegion: Text(
                        l10n.rdvPickDate,
                        style: text.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (agency != null && service != null) ...[
                RdvCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RdvInfoLine(
                        icon: CupertinoIcons.location,
                        label: l10n.rdvSummaryAgency,
                        value: agency.name,
                      ),
                      const SizedBox(height: 10),
                      RdvInfoLine(
                        icon: CupertinoIcons.square_on_square,
                        label: l10n.rdvSummaryService,
                        value: service.name,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              _MonthNavigation(
                month: _month,
                locale: locale,
                onPrevious: _month.year == now.year &&
                        _month.month == now.month
                    ? null
                    : () => _changeMonth(-1),
                onNext: monthEnd.isBefore(todayDay)
                    ? null
                    : () => _changeMonth(1),
              ),
              const SizedBox(height: 12),
              // La date choisie est répétée en toutes lettres : le visiteur
              // confirme le jour avant de revenir aux créneaux.
              Text(
                _selected == null
                    ? l10n.rdvPickDate
                    : '${l10n.rdvCalendarSelectedLabel} : '
                        '${RdvFormats.day(_selected!, locale)}',
                style: text.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: state.isLoadingAvailability
                    ? const _CalendarSkeleton()
                    : state.availabilityError != null
                        ? _CalendarMessage(
                            icon: CupertinoIcons.wifi_slash,
                            title: l10n.rdvErrorTitle,
                            message: l10n.rdvErrorHint,
                            color: scheme.error,
                          )
                        // Un mois sans aucun jour disponible est un état à
                        // part entière : le message remplace la grille, plutôt
                        // que d'être relégué sous une grille devenue inutile.
                        : bounds &&
                              !state.availabilityUnknown &&
                              state.availableDays.isEmpty
                            ? _CalendarMessage(
                                icon: CupertinoIcons.calendar_badge_minus,
                                title: l10n.rdvCalendarEmptyMonth,
                                message: l10n.rdvNoSlotsHint,
                                color: scheme.onSurfaceVariant,
                              )
                            : _MonthGrid(
                                month: _month,
                                locale: locale,
                                today: todayDay,
                                availableDays: bounds
                                    ? state.availableDays
                                    : const <int>{},
                                unknownAvailability:
                                    bounds && state.availabilityUnknown,
                                selected: _selected,
                                onSelect: _select,
                              ),
              ),
              if (!state.isLoadingAvailability &&
                  state.availabilityError == null) ...[
                const SizedBox(height: 8),
                _CalendarLegend(
                  unknown: bounds && state.availabilityUnknown,
                  empty: bounds &&
                      !state.availabilityUnknown &&
                      state.availableDays.isEmpty,
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _selected == null
                      ? null
                      : () => Navigator.of(context).pop(_selected),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(TondeRadius.md),
                    ),
                  ),
                  child: Text(l10n.rdvContinue),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Navigation de mois : précédent / libellé / suivant.
class _MonthNavigation extends StatelessWidget {
  const _MonthNavigation({
    required this.month,
    required this.locale,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final Locale locale;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final label = RdvFormats.month(month, locale);
    return Row(
      children: [
        IconButton(
          tooltip: MaterialLocalizations.of(context).previousMonthTooltip,
          onPressed: onPrevious,
          icon: const Icon(CupertinoIcons.chevron_left),
        ),
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          tooltip: MaterialLocalizations.of(context).nextMonthTooltip,
          onPressed: onNext,
          icon: const Icon(CupertinoIcons.chevron_right),
        ),
      ],
    );
  }
}

/// Grille mensuelle : lundi en première colonne.
class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.locale,
    required this.today,
    required this.availableDays,
    required this.unknownAvailability,
    required this.selected,
    required this.onSelect,
  });

  final DateTime month;
  final Locale locale;
  final DateTime today;
  final Set<int> availableDays;
  final bool unknownAvailability;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final firstDay = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leading = (firstDay.weekday - DateTime.monday) % 7;
    final cells = <DateTime?>[
      for (var i = 0; i < leading; i++) null,
      for (var day = 1; day <= daysInMonth; day++)
        DateTime(month.year, month.month, day),
    ];
    // La dernière ligne est complétée par des cases vides : chaque rangée de
    // la grille a exactement sept colonnes, y compris la dernière.
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    final rows = cells.length ~/ 7;

    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Center(
                  child: Text(
                    _weekdayLabel(locale, i),
                    style: text.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (var row = 0; row < rows; row++)
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(child: _dayCell(context, cells[row * 7 + col])),
            ],
          ),
      ],
    );
  }

  String _weekdayLabel(Locale locale, int index) {
    // Lundi + index, ramené sur une date réelle pour le formateur de `intl`.
    final base = DateTime(2026, 1, 5); // lundi
    return RdvFormats.weekdayShort(base.add(Duration(days: index)), locale);
  }

  Widget _dayCell(BuildContext context, DateTime? day) {
    if (day == null) return const SizedBox(height: 48);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final isPast = day.isBefore(today);
    final isAvailable = unknownAvailability || availableDays.contains(day.day);
    final isSelected = selected?.day == day.day &&
        selected?.month == day.month &&
        selected?.year == day.year;
    final enabled = !isPast && isAvailable;

    final TextStyle style = text.bodyMedium!.copyWith(
      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
      color: isSelected
          ? scheme.onPrimary
          : enabled
              ? scheme.onSurface
              : scheme.onSurfaceVariant.withValues(alpha: 0.45),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: GestureDetector(
        onTap: enabled ? () => onSelect(day) : null,
        child: SizedBox(
          height: 48,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? scheme.primary
                      : isAvailable && !unknownAvailability
                          ? scheme.primaryContainer
                          : Colors.transparent,
                ),
              ),
              Text('${day.day}', style: style),
              if (isAvailable && !unknownAvailability && !isSelected)
                Positioned(
                  bottom: 3,
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scheme.primary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Légende de disponibilité, sous la grille.
class _CalendarLegend extends StatelessWidget {
  const _CalendarLegend({required this.unknown, required this.empty});

  final bool unknown;
  final bool empty;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final style = text.bodySmall?.copyWith(color: scheme.onSurfaceVariant);

    if (unknown) {
      return Text(l10n.rdvCalendarLegendUnknown, style: style);
    }
    return Row(
      children: [
        _dot(scheme.primary),
        const SizedBox(width: 6),
        Text(l10n.rdvCalendarLegendAvailable, style: style),
        const SizedBox(width: 16),
        _dot(scheme.onSurfaceVariant.withValues(alpha: 0.45)),
        const SizedBox(width: 6),
        Text(l10n.rdvCalendarLegendClosed, style: style),
        if (empty) ...[
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              l10n.rdvCalendarEmptyMonth,
              style: style,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ],
    );
  }

  Widget _dot(Color color) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );
}

/// Message plein écran (mois fermé, erreur réseau).
class _CalendarMessage extends StatelessWidget {
  const _CalendarMessage({
    required this.icon,
    required this.title,
    required this.message,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String message;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: color),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Squelette de la grille pendant le chargement du mois.
class _CalendarSkeleton extends StatelessWidget {
  const _CalendarSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SkeletonBox(height: 20, width: 200),
        const SizedBox(height: 16),
        for (var row = 0; row < 5; row++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: const [
                Expanded(
                  child: SkeletonBox(height: 48, radius: TondeRadius.sm),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: SkeletonBox(height: 48, radius: TondeRadius.sm),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: SkeletonBox(height: 48, radius: TondeRadius.sm),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: SkeletonBox(height: 48, radius: TondeRadius.sm),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
