/// Energy and cost history strings.
abstract final class HistoryStrings {
  static const title = 'Energy and cost';
  static const latestReading = 'Latest reading';
  static const voltage = 'Voltage';
  static const current = 'Current';
  static const power = 'Power';
  static const totalEnergyMeter = 'Total energy';
  static const day = 'Day';
  static const week = 'Week';
  static const month = 'Month';
  static const energy = 'Energy';
  static const cost = 'Cost';
  static const totalEnergy = 'Total energy';
  static const estimatedCost = 'Estimated cost';
  static const peakPower = 'Peak power';
  static const note = 'Costs use your current tariff.';
  static String noteWithTariff(String tariff) => '$note $tariff';
  static const emptyTitle = 'No readings yet';
  static const emptyBody =
      'Readings appear here after the board has been reporting for a while.';
  static const noTariff = 'Set your tariff to see costs.';
  static const setTariff = 'Set tariff';
  static String barSemantics(String period, String value) => '$period, $value';
  static const chartSemantics = 'Bar chart of whole-board energy';
}
