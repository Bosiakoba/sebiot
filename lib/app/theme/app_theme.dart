import 'package:material_ui/material_ui.dart';

import 'text_styles.dart';
import 'tokens.dart';

ColorScheme _scheme(Brightness b) {
  final base = ColorScheme.fromSeed(seedColor: Palette.seed, brightness: b);
  final light = b == Brightness.light;
  return base.copyWith(
    primary: light ? Palette.lightPrimary : Palette.darkPrimary,
    onPrimary: light ? Palette.lightOnPrimary : Palette.darkOnPrimary,
    primaryContainer: light
        ? Palette.lightPrimaryContainer
        : Palette.darkPrimaryContainer,
    onPrimaryContainer: light
        ? Palette.lightOnPrimaryContainer
        : Palette.darkOnPrimaryContainer,
    surface: light ? Palette.lightBackground : Palette.darkBackground,
    surfaceContainerLowest: light ? Palette.lightSurface : Palette.darkSurface,
    surfaceContainerLow: light ? Palette.lightSurface : Palette.darkSurface,
    surfaceContainer: light
        ? Palette.lightContainerLow
        : Palette.darkContainerLow,
    surfaceContainerHigh: light
        ? Palette.lightContainer
        : Palette.darkContainer,
    surfaceContainerHighest: light
        ? Palette.lightContainer
        : Palette.darkContainer,
    onSurface: light ? Palette.lightInk : Palette.darkInk,
    onSurfaceVariant: light ? Palette.lightMuted : Palette.darkMuted,
    outline: light ? Palette.lightMuted : Palette.darkMuted,
    outlineVariant: light ? Palette.lightHairline : Palette.darkHairline,
  );
}

/// One ThemeData per brightness, built from the tokens.
ThemeData buildTheme(Brightness b) {
  final scheme = _scheme(b);
  final text = buildTextTheme(scheme);
  final tactile = b == Brightness.light ? lightTactile : darkTactile;
  final hairline = BorderSide(
    color: scheme.outlineVariant,
    width: Sizes.hairline,
  );
  final controlShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Radii.control),
  );
  const buttonSize = Size(Sizes.touch, Sizes.touch);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Inter',
    textTheme: text,
    scaffoldBackgroundColor: scheme.surface,
    splashFactory: InkSparkle.splashFactory,
    extensions: [
      b == Brightness.light ? lightStatus : darkStatus,
      tactile,
      ReadingStyles.from(scheme),
    ],
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge,
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLowest,
      surfaceTintColor: scheme.surfaceContainerLowest,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: hairline,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      thickness: Sizes.hairline,
      space: Sizes.hairline,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        shape: controlShape,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        textStyle: text.labelLarge,
        padding: const EdgeInsets.symmetric(horizontal: Space.lg),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        shape: controlShape,
        side: hairline,
        textStyle: text.labelLarge,
        foregroundColor: scheme.onSurface,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: buttonSize,
        shape: controlShape,
        textStyle: text.labelLarge,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: buttonSize),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainer,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Space.md,
        vertical: Space.md,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        borderSide: hairline,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        borderSide: hairline,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        borderSide: BorderSide(
          color: scheme.primary,
          width: Sizes.hairline * 2,
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: Sizes.dockHeight,
      backgroundColor: tactile.dockBackground,
      surfaceTintColor: tactile.dockBackground,
      indicatorColor: b == Brightness.dark
          ? scheme.primary
          : scheme.primaryContainer,
      indicatorShape: const StadiumBorder(),
      elevation: 0,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return IconThemeData(
            size: Sizes.iconMd,
            color: b == Brightness.dark
                ? scheme.onPrimary
                : scheme.onPrimaryContainer,
          );
        }
        return IconThemeData(size: Sizes.iconMd, color: scheme.onSurfaceVariant);
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return text.labelSmall?.copyWith(color: scheme.onSurface);
        }
        return text.labelSmall?.copyWith(color: scheme.onSurfaceVariant);
      }),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        minimumSize: buttonSize,
        side: hairline,
        selectedBackgroundColor: scheme.primaryContainer,
        selectedForegroundColor: scheme.onPrimaryContainer,
        textStyle: text.labelMedium,
        shape: controlShape,
      ),
    ),
    switchTheme: SwitchThemeData(
      materialTapTargetSize: MaterialTapTargetSize.padded,
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return scheme.onSurfaceVariant.withValues(alpha: Emphasis.disabled);
        }
        return tactile.switchThumb;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return states.contains(WidgetState.disabled)
              ? scheme.primary.withValues(alpha: Emphasis.disabled)
              : scheme.primary;
        }
        return scheme.surfaceContainerHigh;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return scheme.primary.withValues(alpha: 0);
        }
        return scheme.outlineVariant;
      }),
    ),
    listTileTheme: ListTileThemeData(
      minTileHeight: Sizes.touch + Space.sm,
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.md),
      titleTextStyle: text.bodyLarge,
      subtitleTextStyle: text.bodySmall,
      iconColor: scheme.onSurfaceVariant,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: scheme.surfaceContainerLowest,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: controlShape,
    ),
    chipTheme: ChipThemeData(
      side: hairline,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.control),
      ),
      labelStyle: text.labelMedium,
    ),
    tabBarTheme: TabBarThemeData(
      labelStyle: text.labelLarge,
      unselectedLabelStyle: text.labelLarge,
      dividerColor: scheme.outlineVariant,
      indicatorSize: TabBarIndicatorSize.label,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: scheme.surfaceContainerHigh,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
      },
    ),
  );
}
