import 'package:intl/intl.dart';

/// Number formatting for every reading and amount, in the en_GB locale.
/// Energy and money arrive as integers so no float touches a cost.
abstract final class AppNumbers {
  static final _grouped = NumberFormat('#,##0', 'en_GB');
  static final _oneDp = NumberFormat('#,##0.0', 'en_GB');
  static final _twoDp = NumberFormat('#,##0.00', 'en_GB');

  /// Whole watts: "1,240".
  static String watts(double w) => _grouped.format(w.round());

  /// One decimal: "231.4".
  static String volts(double v) => _oneDp.format(v);

  /// Two decimals: "5.36".
  static String amps(double a) => _twoDp.format(a);

  /// Watt-hours shown as kWh with two decimals: 3470 gives "3.47".
  static String kwhFromWattHours(int wattHours) {
    final hundredths = (wattHours + 5) ~/ 10; // round half up
    return '${_grouped.format(hundredths ~/ 100)}.'
        '${(hundredths % 100).toString().padLeft(2, '0')}';
  }

  /// Pesewas shown as cedis: 1852 gives "18.52".
  static String cedisFromPesewas(int pesewas) =>
      '${_grouped.format(pesewas ~/ 100)}.'
      '${(pesewas % 100).toString().padLeft(2, '0')}';

  /// Plain grouped integer.
  static String integer(int n) => _grouped.format(n);
}
