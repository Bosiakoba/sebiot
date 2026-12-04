/// Parses a plain decimal string into an integer scaled by 10^[decimals],
/// without touching floating point. Returns null for anything that is not
/// digits with an optional single dot, at least one digit before the dot,
/// and no more than [decimals] digits after it.
int? parseDecimalToScaled(String text, {required int decimals}) {
  final match = RegExp(r'^(\d+)(?:\.(\d*))?$').firstMatch(text);
  if (match == null) return null;
  final whole = match.group(1)!;
  final fraction = match.group(2) ?? '';
  if (fraction.length > decimals) return null;
  final padded = fraction.padRight(decimals, '0');
  return int.parse(whole + padded);
}

/// Formats an integer scaled by 10^[decimals] back to text, trimming
/// trailing zeros after the dot (2_000_000 at 6 decimals gives "2").
String formatScaledDecimal(int scaled, {required int decimals}) {
  final text = scaled.toString().padLeft(decimals + 1, '0');
  final whole = text.substring(0, text.length - decimals);
  final fraction = text
      .substring(text.length - decimals)
      .replaceFirst(RegExp(r'0+$'), '');
  return fraction.isEmpty ? whole : '$whole.$fraction';
}
