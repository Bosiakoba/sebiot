import 'package:material_ui/material_ui.dart';

/// Spacing on the 8 dp grid (with a 4 dp half-step).
abstract final class Space {
  static const xxs = 2.0;
  static const xs = 4.0;
  static const sm = 8.0;
  static const smd = 12.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
}

/// Corner radii.
abstract final class Radii {
  static const card = 20.0;
  static const control = 14.0;
  static const chip = 999.0;
  static const badge = 10.0;
  static const dock = 32.0;
  static const sheet = 28.0;
}

/// Fixed sizes.
abstract final class Sizes {
  static const touch = 48.0;
  static const hairline = 1.0;
  static const iconXs = 14.0;
  static const iconSm = 16.0;
  static const iconMd = 20.0;
  static const iconLg = 24.0;
  static const iconXl = 40.0;
  static const spinner = 12.0;
  static const spinnerStroke = 1.6;
  static const progressStroke = 2.4;
  static const numberBadge = 32.0;
  static const sparklineHeight = 64.0;
  static const chartHeight = 220.0;
  static const chartBarRadius = 6.0;
  static const formMaxWidth = 440.0;
  static const statusDot = 8.0;
  static const sheetHandleWidth = 40.0;
  static const sheetHandleHeight = 4.0;
  static const sheetIconOrb = 52.0;
  static const socketMini = 42.0;
  static const socketStage = 60.0;
  static const socketHero = 52.0;
  static const socketShowcase = 152.0;
  static const dockHeight = 66.0;
  static const dockBlur = 24.0;
  static const dockSpread = 2.0;
  static const glowBlur = 32.0;
  static const glowSpread = 4.0;
  static const orbButton = 46.0;
  static const orbButtonLarge = 58.0;
  static const orbPowerHero = 68.0;
  static const pickerWheelHeight = 144.0;
  static const pickerItemExtent = 44.0;
}

/// Durations and animation curves.
abstract final class Motion {
  static const confirmedFlash = Duration(milliseconds: 1500);
  static const quick = Duration(milliseconds: 180);
  static const settle = Duration(milliseconds: 340);
  static const entrance = Duration(milliseconds: 420);
  static const staggerStep = Duration(milliseconds: 55);
  static const pulse = Duration(milliseconds: 2200);
  static const loaderOrbit = Duration(milliseconds: 1600);
  static const setupSequence = Duration(milliseconds: 2100);
  static const counter = Duration(milliseconds: 480);
  static const pressScale = 0.975;
  static const slideOffset = 14.0;
}

/// Status colours from section 4. Never used alone: always with an icon
/// and a word.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.confirmed,
    required this.pending,
    required this.fault,
    required this.offline,
  });

  final Color confirmed, pending, fault, offline;

  @override
  StatusColors copyWith({
    Color? confirmed,
    Color? pending,
    Color? fault,
    Color? offline,
  }) => StatusColors(
    confirmed: confirmed ?? this.confirmed,
    pending: pending ?? this.pending,
    fault: fault ?? this.fault,
    offline: offline ?? this.offline,
  );

  @override
  StatusColors lerp(ThemeExtension<StatusColors>? other, double t) {
    if (other is! StatusColors) return this;
    return StatusColors(
      confirmed: Color.lerp(confirmed, other.confirmed, t)!,
      pending: Color.lerp(pending, other.pending, t)!,
      fault: Color.lerp(fault, other.fault, t)!,
      offline: Color.lerp(offline, other.offline, t)!,
    );
  }
}

const lightStatus = StatusColors(
  confirmed: Color(0xFF15803D),
  pending: Color(0xFFB45309),
  fault: Color(0xFFB91C1C),
  offline: Color(0xFF6B7280),
);
const darkStatus = StatusColors(
  confirmed: Color(0xFF4ADE80),
  pending: Color(0xFFFFD426),
  fault: Color(0xFFF87171),
  offline: Color(0xFF9CA3AF),
);

/// Tactile hardware rendering tokens for the 3D socket visuals, ambient
/// warm glow, and floating capsule navigation dock.
@immutable
class TactileColors extends ThemeExtension<TactileColors> {
  const TactileColors({
    required this.socketBodyTop,
    required this.socketBodyBottom,
    required this.socketDishOuter,
    required this.socketDishInner,
    required this.socketPinHole,
    required this.socketRimHighlight,
    required this.glowActive,
    required this.glowFault,
    required this.dockBackground,
    required this.dockShadow,
    required this.orbOuter,
    required this.orbInner,
    required this.switchThumb,
  });

  final Color socketBodyTop;
  final Color socketBodyBottom;
  final Color socketDishOuter;
  final Color socketDishInner;
  final Color socketPinHole;
  final Color socketRimHighlight;
  final Color glowActive;
  final Color glowFault;
  final Color dockBackground;
  final Color dockShadow;
  final Color orbOuter;
  final Color orbInner;
  final Color switchThumb;

  @override
  TactileColors copyWith({
    Color? socketBodyTop,
    Color? socketBodyBottom,
    Color? socketDishOuter,
    Color? socketDishInner,
    Color? socketPinHole,
    Color? socketRimHighlight,
    Color? glowActive,
    Color? glowFault,
    Color? dockBackground,
    Color? dockShadow,
    Color? orbOuter,
    Color? orbInner,
    Color? switchThumb,
  }) => TactileColors(
    socketBodyTop: socketBodyTop ?? this.socketBodyTop,
    socketBodyBottom: socketBodyBottom ?? this.socketBodyBottom,
    socketDishOuter: socketDishOuter ?? this.socketDishOuter,
    socketDishInner: socketDishInner ?? this.socketDishInner,
    socketPinHole: socketPinHole ?? this.socketPinHole,
    socketRimHighlight: socketRimHighlight ?? this.socketRimHighlight,
    glowActive: glowActive ?? this.glowActive,
    glowFault: glowFault ?? this.glowFault,
    dockBackground: dockBackground ?? this.dockBackground,
    dockShadow: dockShadow ?? this.dockShadow,
    orbOuter: orbOuter ?? this.orbOuter,
    orbInner: orbInner ?? this.orbInner,
    switchThumb: switchThumb ?? this.switchThumb,
  );

  @override
  TactileColors lerp(ThemeExtension<TactileColors>? other, double t) {
    if (other is! TactileColors) return this;
    return TactileColors(
      socketBodyTop: Color.lerp(socketBodyTop, other.socketBodyTop, t)!,
      socketBodyBottom: Color.lerp(
        socketBodyBottom,
        other.socketBodyBottom,
        t,
      )!,
      socketDishOuter: Color.lerp(socketDishOuter, other.socketDishOuter, t)!,
      socketDishInner: Color.lerp(socketDishInner, other.socketDishInner, t)!,
      socketPinHole: Color.lerp(socketPinHole, other.socketPinHole, t)!,
      socketRimHighlight: Color.lerp(
        socketRimHighlight,
        other.socketRimHighlight,
        t,
      )!,
      glowActive: Color.lerp(glowActive, other.glowActive, t)!,
      glowFault: Color.lerp(glowFault, other.glowFault, t)!,
      dockBackground: Color.lerp(dockBackground, other.dockBackground, t)!,
      dockShadow: Color.lerp(dockShadow, other.dockShadow, t)!,
      orbOuter: Color.lerp(orbOuter, other.orbOuter, t)!,
      orbInner: Color.lerp(orbInner, other.orbInner, t)!,
      switchThumb: Color.lerp(switchThumb, other.switchThumb, t)!,
    );
  }
}

const lightTactile = TactileColors(
  socketBodyTop: Color(0xFFFAFAFC),
  socketBodyBottom: Color(0xFFDADAE0),
  socketDishOuter: Color(0xFFC5C5CD),
  socketDishInner: Color(0xFFEBEBF0),
  socketPinHole: Color(0xFF28282E),
  socketRimHighlight: Color(0xFFFFFFFF),
  glowActive: Color(0xFFF5B800),
  glowFault: Color(0xFFDC2626),
  dockBackground: Color(0xFFFFFFFF),
  dockShadow: Color(0x1F000000),
  orbOuter: Color(0xFFECEAE2),
  orbInner: Color(0xFFFFFFFF),
  switchThumb: Color(0xFFFFFFFF),
);

const darkTactile = TactileColors(
  socketBodyTop: Color(0xFFECECEF),
  socketBodyBottom: Color(0xFFBCBCC4),
  socketDishOuter: Color(0xFFAFAFB8),
  socketDishInner: Color(0xFFD9D9E0),
  socketPinHole: Color(0xFF202026),
  socketRimHighlight: Color(0xFFFFFFFF),
  glowActive: Color(0xFFFFD426),
  glowFault: Color(0xFFF87171),
  dockBackground: Color(0xFF1F1F23),
  dockShadow: Color(0xAA000000),
  orbOuter: Color(0xFF2A2A30),
  orbInner: Color(0xFF18181C),
  switchThumb: Color(0xFFFFFFFF),
);

/// Brand and surface palette: tactile obsidian & warm electric gold in dark
/// mode, paired with crisp warm ceramic in light mode.
abstract final class Palette {
  static const seed = Color(0xFFFFD426);

  static const lightBackground = Color(0xFFF4F3EF);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightContainerLow = Color(0xFFEBEAE4);
  static const lightContainer = Color(0xFFE1E0D8);
  static const lightHairline = Color(0xFFD9D7CE);
  static const lightInk = Color(0xFF141416);
  static const lightMuted = Color(0xFF5D5D66);
  static const lightPrimary = Color(0xFFC48B00);
  static const lightOnPrimary = Color(0xFFFFFFFF);
  static const lightPrimaryContainer = Color(0xFFFFE680);
  static const lightOnPrimaryContainer = Color(0xFF2B2000);

  static const darkBackground = Color(0xFF101012);
  static const darkSurface = Color(0xFF1A1A1D);
  static const darkContainerLow = Color(0xFF222226);
  static const darkContainer = Color(0xFF2B2B30);
  static const darkHairline = Color(0xFF2E2E34);
  static const darkInk = Color(0xFFF4F4F6);
  static const darkMuted = Color(0xFF9898A2);
  static const darkPrimary = Color(0xFFFFD426);
  static const darkOnPrimary = Color(0xFF141208);
  static const darkPrimaryContainer = Color(0xFF332B10);
  static const darkOnPrimaryContainer = Color(0xFFFFDF5E);
}

/// Opacity constants for layered surfaces, glows and disabled controls.
abstract final class Emphasis {
  static const disabled = 0.38;
  static const subtle = 0.14;
  static const faint = 0.07;
  static const glowSoft = 0.22;
  static const glowStrong = 0.36;
  static const rim = 0.65;
}
