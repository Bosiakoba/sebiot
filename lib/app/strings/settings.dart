/// Settings, tariff editor and Wi-Fi help strings.
abstract final class SettingsStrings {
  static const title = 'Settings and policy';
  static const account = 'Account';
  static const signOut = 'Sign out';
  static const signOutTitle = 'Sign out?';
  static const signOutBody =
      'Your sign-in and saved data on this phone will be removed.';
  static const board = 'Board';
  static const boardId = 'Board id';
  static String boardIdLine(String id) => '$boardId · $id';
  static const wifiSetup = 'Wi-Fi set-up';
  static const unpair = 'Unpair board';
  static const unpairTitle = 'Unpair this board?';
  static const unpairBody = 'You will need a pairing code to connect it again.';
  static const unpairConfirm = 'Unpair';
  static const afterPowerReturns = 'After power returns';
  static const policy1 =
      'Restore my sockets to how they were before the outage';
  static const policy2 = 'Keep all sockets off until I switch them on';
  static const policyHelper =
      'The board waits for a stable supply before applying this.';
  static const tariff = 'Tariff';
  static String tariffSummary(String name, String date) => '$name · set $date';
  static String singleRate(String rate) => 'GH₵ $rate per kWh';
  static String blocks(int n) => '$n blocks';
  static const editTariff = 'Edit tariff';
  static const noTariff = 'No tariff set';
  static const setTariff = 'Set tariff';
  static const about = 'About';
  static String version(String v, String b) => 'Version $v ($b)';
  static const appVersion = '0.1.0';
  static const appBuild = '1';

  // Tariff editor.
  static const tariffEditorTitle = 'Tariff';
  static const tariffName = 'Tariff name';
  static const single = 'Single rate';
  static const blocksMode = 'Blocks';
  static const rate = 'Rate (GH₵ per kWh)';
  static const upTo = 'Up to (kWh)';
  static const above = 'Above';
  static const addBlock = 'Add block';
  static const removeBlock = 'Remove block';
  static const saveTariff = 'Save tariff';
  static const nameError = 'Enter a name of 1 to 40 characters.';
  static const rateError = 'Enter a rate of 0 or more.';
  static const limitError = 'Enter a limit above 0.';
  static const increaseError =
      'Limits must increase from one block to the next.';
  static String blockLabel(int n) => 'Block $n';
  static String aboveLimit(String kwh) => 'Above $kwh kWh';

  // Wi-Fi help.
  static const wifiTitle = 'Wi-Fi set-up';
  static const wifiIntro =
      'The app never asks for or stores your Wi-Fi password. The board is '
      'set up directly.';
  static const wifiSteps = [
    'Hold the board\'s set-up button for 3 seconds until its status LED blinks rapidly.',
    'On your phone, open Wi-Fi settings and connect to the board\'s temporary network (SEB-Setup-XX).',
    'Open 192.168.4.1 in your browser (or tap the sign-in prompt), choose your home Wi-Fi, and enter its password.',
    'Reconnect your phone to normal internet, return to this app, and enter the pairing code printed on the board.',
  ];

  // Debug panel (dev flavour only).
  static const debugTitle = 'Simulator';
  static const debugAckDelay = 'Acknowledgement delay';
  static const debugAckNormal = '0.6 s';
  static const debugAckSlow = '3 s';
  static const debugAckTimeout = '12 s';
  static const debugReject = 'Reject next command';
  static const debugBoardOnline = 'Board online';
  static const debugService = 'Service reachable';
  static const debugStartOutage = 'Start outage';
  static const debugRestore = 'Restore mains';
  static const debugBuffered = 'Add buffered events';
  static const debugExpire = 'Expire the session';
  static const debugReset = 'Reset to empty';
  static const debugDone = 'Done';
}
