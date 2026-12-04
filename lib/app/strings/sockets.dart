/// Socket control strings.
abstract final class SocketStrings {
  static const title = 'Socket control';
  static const caption =
      'Changes are confirmed only after the board acknowledges them.';
  static String onConfirmed(String time) => 'On · Confirmed $time';
  static String offConfirmed(String time) => 'Off · Confirmed $time';
  static const onNoTime = 'On · Confirmed';
  static const offNoTime = 'Off · Confirmed';
  static const switchingOn = 'Switching on… Pending';
  static const switchingOff = 'Switching off… Pending';
  static const renaming = 'Renaming… Pending';
  static const stateUnknown = 'State unknown';
  static const offlineBanner =
      "The board is offline, so sockets can't be switched.";
  static const renameTitle = 'Rename socket';
  static const renameField = 'Name';
  static const renameError = 'Enter a name of 1 to 24 characters.';
  static const renameHint = 'Tap the name to rename';
  static String semantics(int n, String name, String state, String sync) =>
      'Socket $n, $name, $state, $sync';
  static String renameSemantics(String name) => 'Rename $name';
  static const powerControl = 'Power control';
  static const boardLocation = 'Extension board';
  static const socketDetails = 'Socket details';
  static const schedulesForSocket = 'Schedules';
  static const activeCountdown = 'Countdown timer';
  static const openSocketHint = 'Tap socket for full controls';
  static const noSchedulesForSocket = 'No daily schedules on this socket yet.';
  static const togglePowerSemantics = 'Switch socket power';
  static const back = 'Back';
  static const renameSubtitle =
      'Name the appliance plugged into this socket. Saved on the board.';
  static String boardLocationLine(int n) => '$boardLocation · Socket $n';
  static String schedulesCount(int n) =>
      n == 1 ? '1 daily schedule' : '$n daily schedules';
}
