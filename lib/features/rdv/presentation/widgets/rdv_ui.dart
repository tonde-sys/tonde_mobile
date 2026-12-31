import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:tonde/app/theme/tonde_colors.dart';
import 'package:tonde/app/theme/tonde_motion.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/features/rdv/domain/entities/booking.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Composants d'interface partagés par les écrans Rendez-vous & créneaux.
///
/// Refonte UI/UX lot B : icônes Cupertino (pas les icônes Material par
/// défaut), badges de statut teintés, cartes au style sobre et moderne,
/// lisibles en clair et en sombre.

/// Formats de date et d'heure du lot Rendez-vous & créneaux.
///
/// La locale est passée explicitement : `DateFormat` ne lit pas la locale du
/// contexte, et sans elle les jours et mois resteraient en anglais dans une
/// application pourtant localisée en français.
abstract final class RdvFormats {
  /// Heure au format 24 h, « 09:30 ».
  static String time(DateTime value, Locale locale) =>
      _dateFormat('HH:mm', locale).format(value);

  /// Jour complet, « jeudi 18 décembre ».
  static String day(DateTime value, Locale locale) =>
      _dateFormat('EEEE d MMMM', locale).format(value);

  /// Jour court, « 18 déc. ».
  static String dayShort(DateTime value, Locale locale) =>
      _dateFormat('d MMM', locale).format(value);

  /// Date et heure, « jeudi 18 décembre, 09:30 ».
  static String full(DateTime value, Locale locale) =>
      _dateFormat('EEEE d MMMM, HH:mm', locale).format(value);

  /// Date seule, « 18 décembre 2026 ».
  static String dateOnly(DateTime value, Locale locale) =>
      _dateFormat('d MMMM yyyy', locale).format(value);

  /// Mois et année, « décembre 2026 ».
  static String month(DateTime value, Locale locale) =>
      _dateFormat('MMMM yyyy', locale).format(value);

  /// Mois abrégé, « déc. » (affiche « Déc » après nettoyage du point).
  static String monthShort(DateTime value, Locale locale) =>
      _dateFormat('MMM', locale).format(value);

  /// Première lettre en majuscule, sans toucher au reste (« décembre » →
  /// « Décembre », « jeu. » → « Jeu. »).
  static String capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }

  /// Libellé de mois court sans point final pour les cartes compactes
  /// (« déc. » → « Déc »).
  static String monthBadge(DateTime value, Locale locale) {
    final raw = monthShort(value, locale).replaceAll('.', '').trim();
    return capitalize(raw);
  }

  /// Jour de semaine court, « lun. ».
  static String weekdayShort(DateTime value, Locale locale) =>
      _dateFormat('EEE', locale).format(value);

  /// Jour de semaine complet, « lundi ».
  static String weekdayFull(DateTime value, Locale locale) =>
      _dateFormat('EEEE', locale).format(value);
}

bool _dateSymbolsInitialized = false;

/// `intl` ne connaît les symboles de date qu'après initialisation.
///
/// Sans cet appel, `DateFormat` lève une `LocaleDataException` dès qu'on lui
/// passe une locale — y compris dans les tests, qui ne passent pas par
/// `main()`. L'initialisation est synchrone et idempotente, faite une fois.
void _ensureDateSymbols() {
  if (_dateSymbolsInitialized) return;
  initializeDateFormatting();
  _dateSymbolsInitialized = true;
}

/// Construit un `DateFormat` pour la locale demandée, sans jamais casser
/// l'affichage : une locale sans symboles chargés (le Kirundi, absent
/// d'`intl`) retombe sur la locale d'`intl` par défaut plutôt que de
/// propager l'`ArgumentError` jusqu'à l'écran.
DateFormat _dateFormat(String pattern, Locale locale) {
  _ensureDateSymbols();
  try {
    return DateFormat(pattern, locale.toString());
  } on ArgumentError {
    return DateFormat(pattern);
  }
}

abstract final class RdvStatus {
  /// Icône du statut (Cupertino, pas Material par défaut).
  static IconData icon(BookingStatus status) => switch (status) {
    BookingStatus.confirmed => CupertinoIcons.checkmark_seal_fill,
    BookingStatus.completed => CupertinoIcons.checkmark_circle_fill,
    BookingStatus.pending => CupertinoIcons.hourglass,
    BookingStatus.cancelled => CupertinoIcons.xmark_circle_fill,
    BookingStatus.absent => CupertinoIcons.xmark_circle_fill,
  };

  /// Couleur de texte/icône du statut, lisible sur les deux thèmes.
  ///
  /// Les teintes d'état viennent de [TondeColors] — la source unique : un
  /// test interdit toute couleur recopiée en dur dans `lib/features`.
  static Color color(BookingStatus status, ColorScheme scheme) =>
      switch (status) {
        BookingStatus.confirmed => scheme.primary,
        BookingStatus.completed => TondeColors.success,
        BookingStatus.pending => TondeColors.warning,
        BookingStatus.cancelled => TondeColors.danger,
        BookingStatus.absent => TondeColors.absent,
      };

  /// Fond teinté du badge, composé sur l'arrière-plan courant.
  static Color bg(BookingStatus status, ColorScheme scheme) =>
      color(status, scheme).withValues(alpha: 0.12);

  /// Libellé localisé du statut.
  static String label(BookingStatus status, AppLocalizations l10n) =>
      switch (status) {
        BookingStatus.pending => l10n.rdvStatusPending,
        BookingStatus.confirmed => l10n.rdvStatusConfirmed,
        BookingStatus.completed => l10n.rdvStatusCompleted,
        BookingStatus.cancelled => l10n.rdvStatusCancelled,
        BookingStatus.absent => l10n.rdvStatusAbsent,
      };
}

/// Carte sobre : fond de conteneur léger, coins doux, pas d'ombre.
class RdvCard extends StatelessWidget {
  const RdvCard({
    super.key,
    this.padding = const EdgeInsets.all(16),
    required this.child,
  });

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(TondeRadius.xl),
      ),
      child: child,
    );
  }
}

/// Carte tapable : ripple clippé au rayon de la carte, léger retrait à
/// l'appui pour confirmer la prise en compte du geste.
class RdvTapCard extends StatelessWidget {
  const RdvTapCard({
    super.key,
    this.onTap,
    required this.child,
    this.onLongPress,
  });

  /// Action au tap ; nul = carte non interactive (créneau indisponible).
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(TondeRadius.xl),
      child: InkWell(
        borderRadius: BorderRadius.circular(TondeRadius.xl),
        onTap: onTap,
        onLongPress: onLongPress,
        child: PressScale(child: child),
      ),
    );
  }
}

/// Badge de statut : icône + libellé sur fond teinté.
class RdvStatusBadge extends StatelessWidget {
  const RdvStatusBadge({super.key, required this.status, required this.l10n});

  final BookingStatus status;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = RdvStatus.color(status, scheme);
    final label = RdvStatus.label(status, l10n);
    return TondeValueSwitcher(
      // Largeur naturelle (pas de minWidth) : un badge de 96 px minimum
      // étranglait la colonne de texte des cartes de RDV sur téléphone.
      child: Container(
        key: ValueKey(status),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: RdvStatus.bg(status, scheme),
          borderRadius: BorderRadius.circular(TondeRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(RdvStatus.icon(status), size: 15, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Icône principale en cercle teinté (écran de détail).
class RdvHeroIcon extends StatelessWidget {
  const RdvHeroIcon({super.key, required this.status, this.size = 56});

  final BookingStatus status;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = RdvStatus.color(status, scheme);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: RdvStatus.bg(status, scheme),
        borderRadius: BorderRadius.circular(TondeRadius.lg),
      ),
      child: Icon(RdvStatus.icon(status), size: size * 0.5, color: color),
    );
  }
}

/// Cercle teinté avec une icône Cupertino (icône de liste, carte…).
class RdvIconChip extends StatelessWidget {
  const RdvIconChip({
    super.key,
    required this.icon,
    this.color,
    this.size = 44,
  });

  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.primary;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(TondeRadius.md),
      ),
      child: Icon(icon, size: size * 0.5, color: c),
    );
  }
}

/// Étiquette de section (petite, majuscule, couleur secondaire).
class RdvSectionLabel extends StatelessWidget {
  const RdvSectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        color: scheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
        fontSize: 13,
        letterSpacing: 0.6,
      ),
    );
  }
}

/// Ligne d'information « libellé · valeur », espacée et alignée.
///
/// Sert dans le détail d'un rendez-vous (durée, rappel, annulation…) et dans
/// une carte de créneau (capacité, places restantes).
class RdvInfoLine extends StatelessWidget {
  const RdvInfoLine({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.color,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: color ?? scheme.onSurfaceVariant),
          const SizedBox(width: 10),
        ],
        // Les deux côtés sont flexibles : un libellé ou une valeur long ne
        // provoque pas de dépassement, il se tronque ou se poursuit sur une
        // seconde ligne.
        Flexible(
          flex: 2,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 14),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color ?? scheme.onSurface,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}

/// Cercle de validation animé, affiché quand une réservation aboutit.
///
/// La coche se pose d'un mouvement sec (`easeOutBack`), puis le titre et le
/// rappel de l'horaire suivent — une confirmation qu'on lit d'un coup
/// d'œil, sans être aveuglé.
class RdvSuccessMark extends StatefulWidget {
  const RdvSuccessMark({
    super.key,
    required this.label,
    required this.body,
    this.onClose,
  });

  final String label;
  final String body;
  final VoidCallback? onClose;

  @override
  State<RdvSuccessMark> createState() => _RdvSuccessMarkState();
}

class _RdvSuccessMarkState extends State<RdvSuccessMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: TondeMotion.medium,
    );
    _scale = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Avec « réduire les animations », la coche est posée d'emblée.
    if (TondeMotion.reduced(context)) {
      _controller
        ..stop()
        ..value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ScaleTransition(
          scale: _scale,
          child: Container(
            width: 84,
            height: 84,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: TondeColors.success.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(TondeRadius.pill),
            ),
            child: Icon(
              CupertinoIcons.checkmark_seal_fill,
              size: 44,
              color: TondeColors.success,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          widget.label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: scheme.onSurface,
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.body,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: scheme.onSurfaceVariant,
            fontSize: 15,
            height: 1.45,
          ),
        ),
        if (widget.onClose != null) ...[
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: widget.onClose,
            icon: const Icon(CupertinoIcons.arrow_right),
            label: Text(MaterialLocalizations.of(context).okButtonLabel),
          ),
        ],
      ],
    );
  }
}
