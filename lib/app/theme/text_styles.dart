import 'package:material_ui/material_ui.dart';

/// The two reading styles. Every number on screen uses one of them, so
/// figures stay tabular and aligned.
@immutable
class ReadingStyles extends ThemeExtension<ReadingStyles> {
  const ReadingStyles({
    required this.reading,
    required this.readingUnit,
    required this.readingSmall,
    required this.readingSmallUnit,
    required this.label,
  });

  /// Large figure for the hero value.
  final TextStyle reading;

  /// Unit beside [reading].
  final TextStyle readingUnit;

  /// Figure at body size.
  final TextStyle readingSmall;

  /// Unit beside [readingSmall].
  final TextStyle readingSmallUnit;

  /// Small label above a figure.
  final TextStyle label;

  static const _tabular = [FontFeature.tabularFigures()];

  factory ReadingStyles.from(ColorScheme scheme) => ReadingStyles(
    reading: TextStyle(
      fontFamily: 'Inter',
      fontSize: 60,
      height: 1.0,
      fontWeight: FontWeight.w600,
      letterSpacing: -2.4,
      color: scheme.onSurface,
      fontFeatures: _tabular,
    ),
    readingUnit: TextStyle(
      fontFamily: 'Inter',
      fontSize: 22,
      height: 1.0,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.3,
      color: scheme.onSurfaceVariant,
      fontFeatures: _tabular,
    ),
    readingSmall: TextStyle(
      fontFamily: 'Inter',
      fontSize: 20,
      height: 1.15,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.5,
      color: scheme.onSurface,
      fontFeatures: _tabular,
    ),
    readingSmallUnit: TextStyle(
      fontFamily: 'Inter',
      fontSize: 13,
      height: 1.15,
      fontWeight: FontWeight.w500,
      color: scheme.onSurfaceVariant,
      fontFeatures: _tabular,
    ),
    label: TextStyle(
      fontFamily: 'Inter',
      fontSize: 12,
      height: 1.3,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.2,
      color: scheme.onSurfaceVariant,
    ),
  );

  @override
  ReadingStyles copyWith({
    TextStyle? reading,
    TextStyle? readingUnit,
    TextStyle? readingSmall,
    TextStyle? readingSmallUnit,
    TextStyle? label,
  }) => ReadingStyles(
    reading: reading ?? this.reading,
    readingUnit: readingUnit ?? this.readingUnit,
    readingSmall: readingSmall ?? this.readingSmall,
    readingSmallUnit: readingSmallUnit ?? this.readingSmallUnit,
    label: label ?? this.label,
  );

  @override
  ReadingStyles lerp(ThemeExtension<ReadingStyles>? other, double t) {
    if (other is! ReadingStyles) return this;
    return ReadingStyles(
      reading: TextStyle.lerp(reading, other.reading, t)!,
      readingUnit: TextStyle.lerp(readingUnit, other.readingUnit, t)!,
      readingSmall: TextStyle.lerp(readingSmall, other.readingSmall, t)!,
      readingSmallUnit: TextStyle.lerp(
        readingSmallUnit,
        other.readingSmallUnit,
        t,
      )!,
      label: TextStyle.lerp(label, other.label, t)!,
    );
  }
}

/// Material 3 type scale in Inter, tuned tighter for an instrument feel.
TextTheme buildTextTheme(ColorScheme scheme) {
  TextStyle s(double size, FontWeight w, {double ls = 0, double h = 1.3}) =>
      TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: const ['Roboto'],
        fontSize: size,
        fontWeight: w,
        letterSpacing: ls,
        height: h,
        color: scheme.onSurface,
      );
  return TextTheme(
    displaySmall: s(34, FontWeight.w600, ls: -1.0, h: 1.1),
    headlineMedium: s(26, FontWeight.w600, ls: -0.6, h: 1.15),
    headlineSmall: s(22, FontWeight.w600, ls: -0.4, h: 1.2),
    titleLarge: s(20, FontWeight.w600, ls: -0.3, h: 1.25),
    titleMedium: s(16, FontWeight.w600, ls: -0.1),
    titleSmall: s(14, FontWeight.w600),
    bodyLarge: s(16, FontWeight.w400, h: 1.45),
    bodyMedium: s(14, FontWeight.w400, h: 1.45),
    bodySmall: s(
      12,
      FontWeight.w400,
      h: 1.4,
    ).copyWith(color: scheme.onSurfaceVariant),
    labelLarge: s(14, FontWeight.w600, ls: 0.1),
    labelMedium: s(12, FontWeight.w600, ls: 0.2),
    labelSmall: s(11, FontWeight.w600, ls: 0.3),
  );
}
