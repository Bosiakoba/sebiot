/// Dashboard strings.
abstract final class DashboardStrings {
  static const powerNow = 'Power now';
  static const noReadingYet = 'No reading yet';
  static const todaysEnergy = "Today's energy";
  static const costToday = 'Estimated cost today';
  static const setYourTariff = 'Set your tariff';
  static const mains = 'Mains';
  static const mainsPresent = 'Present';
  static const mainsOff = 'Off';
  static const mainsUnknown = 'Unknown';
  static const sockets = 'Sockets';
  static const mainsOffBanner = 'Mains off. Board on backup power.';
  static const recentPower = 'Recent whole-board power';
  static String offlineBanner(String age) =>
      'The board is offline. Showing the last reading from $age.';
  static String serviceBanner(String age) =>
      "Can't reach the service. Showing saved data from $age.";
  static const serviceBannerNoAge = "Can't reach the service.";
  static String tariffLine(String name, String date) => '$name · set $date';
  static String powerSemantics(String value) =>
      'Power, $value watts, whole board';
  static String socketCardSemantics(int n, String name, String state) =>
      'Socket $n, $name, $state. Opens socket control.';
}
