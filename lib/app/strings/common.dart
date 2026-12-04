/// Strings shared across screens.
abstract final class CommonStrings {
  static const appName = 'Smart Extension Board';
  static const demoData = 'Demo data';
  static const draft = 'Draft';
  static const tryAgain = 'Try again';
  static const cancel = 'Cancel';
  static const save = 'Save';
  static const dismiss = 'Dismiss';
  static const delete = 'Delete';
  static const loading = 'Loading';
  static const lastKnown = 'last known';
  static const wholeBoard = 'Whole board';
  static const estimated = 'Estimated';
  static const noValue = '—';
  static const separator = ' · ';

  // Status chip words.
  static const live = 'Live';
  static const lastKnownChip = 'Last known';
  static const offline = 'Offline';
  static const confirmed = 'Confirmed';
  static const pending = 'Pending';
  static const failed = 'Failed';
  static const on = 'On';
  static const off = 'Off';
  static const unknown = 'Unknown';

  // Units.
  static const unitW = 'W';
  static const unitV = 'V';
  static const unitA = 'A';
  static const unitKwh = 'kWh';
  static const currency = 'GH₵';

  // Navigation.
  static const navDashboard = 'Dash';
  static const navSockets = 'Sockets';
  static const navHistory = 'History';
  static const navEvents = 'Events';
  static const navMore = 'More';
  static const timersAndSchedules = 'Timers and schedules';
  static const settingsAndPolicy = 'Settings and policy';
  static const timersSubtitle = 'Countdowns and daily schedules';
  static const settingsSubtitle = 'Tariff, restoration policy and account';
  static const tariffSubtitle = 'Single rate or monthly kWh blocks';
  static const wifiSubtitle = 'Pair or reconnect the board to Wi-Fi';
  static const simulatorSubtitle = 'Test outages, delays and offline states';
  static const openSettings = 'Open settings';
  static const quickShortcuts = 'Shortcuts';
  static const toolsSection = 'Board tools';
  static const close = 'Close';

  static String age(String age) => age;
  static String lastKnownAge(String age) => '$age · $lastKnown';
  static String updated(String age) => 'Updated $age';
  static String money(String cedis) => '$currency $cedis';
  static String socketNumber(int n) => 'Socket $n';
  static String socketBadge(int n) => n.toString().padLeft(2, '0');

  // Spoken state changes.
  static String announceSocketConfirmed(int n, bool on) =>
      'Socket $n confirmed ${on ? 'on' : 'off'}';
  static const announceMainsOff = 'Mains off';
  static const announceBoardOffline = 'Board offline';
}
