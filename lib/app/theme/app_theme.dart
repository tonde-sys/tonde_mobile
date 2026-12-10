import 'package:flutter/material.dart';
import 'package:tonde/app/theme/app_colors.dart';
import 'package:tonde/app/theme/tonde_motion.dart';
import 'package:tonde/app/theme/tonde_radius.dart';

/// Thèmes clair et sombre de l'application.
///
/// Direction : sobre et net, dans l'esprit des applications Apple.
/// - **Une police** (Inter), titres en gras serré, corps sans interlettrage.
/// - **Un bleu** de marque, des neutres gris, aucune teinte lavande : le
///   schéma Material est calculé en « fidélité » (le bleu reste le bleu) puis
///   ses surfaces sont remplacées par l'échelle de gris iOS.
/// - **Des cartes blanches sur fond gris**, sans ombre ni contour : la
///   hiérarchie vient du contraste des surfaces, pas des effets.
/// - Champs pleins, boutons pleine largeur à coins doux, barres sans relief.
///
/// Presque tout l'habillage passe par ici : les écrans utilisent les
/// composants standards (`Card`, `FilledButton`, `TextField`…), qui héritent de
/// ces réglages sans modification.
abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  /// Police de l'interface.
  static const String fontFamily = 'Inter';

  /// Police des grands titres.
  static const String displayFontFamily = 'InterDisplay';

  static ColorScheme _scheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final seed = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    return seed.copyWith(
      primary: isDark ? AppColors.primaryDark : AppColors.primary,
      onPrimary: Colors.white,
      primaryContainer: isDark
          ? const Color(0xFF14254A)
          : const Color(0xFFE6EEFD),
      onPrimaryContainer: isDark
          ? const Color(0xFFD5E3FF)
          : const Color(0xFF0B2A6B),
      secondary: isDark ? const Color(0xFFA9B4C8) : const Color(0xFF4B5567),
      onSecondary: Colors.white,
      secondaryContainer: isDark
          ? const Color(0xFF1B2A47)
          : const Color(0xFFE6EEFD),
      onSecondaryContainer: isDark
          ? const Color(0xFFD5E3FF)
          : const Color(0xFF0B2A6B),
      // Accent chaud (pause de guichet, rappels) : orange lisible sur les
      // deux fonds. Les dégradés de marque, eux, lisent
      // `TondeColors.brandGradient`.
      tertiary: isDark ? const Color(0xFFFFB340) : const Color(0xFFB45309),
      onTertiary: isDark ? const Color(0xFF3A2400) : Colors.white,
      tertiaryContainer: isDark
          ? const Color(0xFF3A2A12)
          : const Color(0xFFFEF3E2),
      onTertiaryContainer: isDark
          ? const Color(0xFFFFD9A8)
          : const Color(0xFF7A3E00),
      error: isDark ? const Color(0xFFFF6961) : const Color(0xFFD92D20),
      onError: Colors.white,
      errorContainer: isDark
          ? const Color(0xFF3B1715)
          : const Color(0xFFFDECEA),
      onErrorContainer: isDark
          ? const Color(0xFFFFB4AB)
          : const Color(0xFF8C1D18),
      surface: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      onSurface: isDark ? AppColors.darkLabel : AppColors.lightLabel,
      onSurfaceVariant: isDark
          ? AppColors.darkSecondaryLabel
          : AppColors.lightSecondaryLabel,
      surfaceContainerLowest: isDark
          ? AppColors.darkBackground
          : AppColors.lightCard,
      surfaceContainerLow: isDark ? AppColors.darkCard : AppColors.lightCard,
      surfaceContainer: isDark ? AppColors.darkCard : AppColors.lightCard,
      surfaceContainerHigh: isDark
          ? AppColors.darkElevated
          : const Color(0xFFF5F5F8),
      surfaceContainerHighest: isDark
          ? AppColors.darkFill
          : AppColors.lightFill,
      surfaceDim: isDark ? AppColors.darkBackground : const Color(0xFFE5E5EA),
      surfaceBright: isDark ? AppColors.darkElevated : AppColors.lightCard,
      outline: isDark ? AppColors.darkOutline : AppColors.lightOutline,
      outlineVariant: isDark
          ? AppColors.darkSeparator
          : AppColors.lightSeparator,
      // Pas de voile coloré sur les surfaces surélevées.
      surfaceTint: Colors.transparent,
      shadow: Colors.black,
      inverseSurface: isDark ? AppColors.darkLabel : const Color(0xFF1C1C1E),
      onInverseSurface: isDark ? const Color(0xFF1C1C1E) : AppColors.darkLabel,
      inversePrimary: isDark ? AppColors.primary : AppColors.primaryDark,
    );
  }

  static TextTheme _textTheme(TextTheme base, ColorScheme scheme) {
    TextStyle? display(TextStyle? style, double tracking) => style?.copyWith(
      fontFamily: displayFontFamily,
      fontWeight: FontWeight.w700,
      letterSpacing: tracking,
    );
    TextStyle? title(TextStyle? style, FontWeight weight, double tracking) =>
        style?.copyWith(fontWeight: weight, letterSpacing: tracking);
    TextStyle? body(TextStyle? style) =>
        style?.copyWith(letterSpacing: 0, height: 1.4);

    final themed = base.apply(
      fontFamily: fontFamily,
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    return themed.copyWith(
      displayLarge: display(themed.displayLarge, -1.2),
      displayMedium: display(themed.displayMedium, -1),
      displaySmall: display(themed.displaySmall, -0.8),
      headlineLarge: display(themed.headlineLarge, -0.8),
      headlineMedium: display(themed.headlineMedium, -0.6),
      headlineSmall: display(themed.headlineSmall, -0.5),
      titleLarge: title(themed.titleLarge, FontWeight.w700, -0.4),
      titleMedium: title(themed.titleMedium, FontWeight.w600, -0.2),
      titleSmall: title(themed.titleSmall, FontWeight.w600, -0.1),
      bodyLarge: body(themed.bodyLarge),
      bodyMedium: body(themed.bodyMedium),
      bodySmall: body(
        themed.bodySmall,
      )?.copyWith(color: scheme.onSurfaceVariant),
      labelLarge: title(themed.labelLarge, FontWeight.w600, 0),
      labelMedium: title(themed.labelMedium, FontWeight.w500, 0),
      labelSmall: title(themed.labelSmall, FontWeight.w500, 0.1),
    );
  }

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = _scheme(brightness);
    final base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      fontFamily: fontFamily,
    );
    final text = _textTheme(base.textTheme, scheme);
    final card = isDark ? AppColors.darkCard : AppColors.lightCard;
    // Champs gris pleins, comme la recherche iOS : visibles aussi bien sur le
    // fond de page que dans une carte ou une feuille blanche.
    final fill = scheme.surfaceContainerHighest;
    const controlRadius = BorderRadius.all(Radius.circular(14));
    const controlShape = RoundedRectangleBorder(borderRadius: controlRadius);
    const buttonSize = Size(64, 50);
    final buttonText = text.labelLarge?.copyWith(fontSize: 16);

    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      textTheme: text,
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surface,
      // Navigation courte (200 ms) : voir `TondePageTransitionsBuilder`.
      pageTransitionsTheme: tondePageTransitions,
      splashFactory: InkRipple.splashFactory,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        titleTextStyle: text.titleLarge?.copyWith(
          fontSize: 20,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(TondeRadius.xl)),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.primary,
        titleTextStyle: text.bodyLarge?.copyWith(
          fontWeight: FontWeight.w500,
          color: scheme.onSurface,
        ),
        subtitleTextStyle: text.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 0.6,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: inputBorder(Colors.transparent),
        enabledBorder: inputBorder(Colors.transparent),
        disabledBorder: inputBorder(Colors.transparent),
        focusedBorder: inputBorder(scheme.primary, 1.6),
        errorBorder: inputBorder(scheme.error),
        focusedErrorBorder: inputBorder(scheme.error, 1.6),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        hintStyle: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
        labelStyle: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
        floatingLabelStyle: text.bodyMedium?.copyWith(color: scheme.primary),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          shape: controlShape,
          textStyle: buttonText,
          padding: const EdgeInsets.symmetric(horizontal: 22),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: buttonSize,
          shape: controlShape,
          elevation: 0,
          textStyle: buttonText,
          backgroundColor: card,
          foregroundColor: scheme.primary,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          shape: controlShape,
          textStyle: buttonText,
          side: BorderSide(color: scheme.outline),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: text.labelLarge?.copyWith(fontSize: 15),
          shape: controlShape,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: scheme.onSurface),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide.none,
        backgroundColor: scheme.surfaceContainerHighest,
        selectedColor: scheme.primaryContainer,
        labelStyle: text.labelLarge?.copyWith(color: scheme.onSurface),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.outline,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHighest,
        circularTrackColor: Colors.transparent,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: scheme.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(24)),
        ),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        shape: const RoundedRectangleBorder(borderRadius: controlRadius),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: controlRadius),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: card,
        indicatorColor: scheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: scheme.primary),
        selectedLabelTextStyle: text.labelMedium?.copyWith(
          color: scheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        highlightElevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
        ),
      ),
    );
  }
}
