/// Timers and schedules strings.
abstract final class TimerStrings {
  static const title = 'Timers and schedules';
  static const countdownTab = 'Countdown';
  static const schedulesTab = 'Schedules';
  static String turnsIn(bool on, String hms) =>
      'Turns ${on ? 'on' : 'off'} in $hms';
  static const ending = 'Ending';
  static const noTimer = 'No timer';
  static const cancel = 'Cancel';
  static const setTimer = 'Set timer';
  static const turnOff = 'Turn off';
  static const turnOn = 'Turn on';
  static const min15 = '15 min';
  static const min30 = '30 min';
  static const hour1 = '1 h';
  static const hour2 = '2 h';
  static const custom = 'Custom';
  static const hours = 'Hours';
  static const minutes = 'Minutes';
  static const startTimer = 'Start timer';
  static const savedOnBoard = 'Saved on board';
  static const waitingForBoard = 'Waiting for the board';
  static const edit = 'Edit';
  static const delete = 'Delete';
  static const addSchedule = 'Add schedule';
  static const editSchedule = 'Edit schedule';
  static const socket = 'Socket';
  static const days = 'Days';
  static const everyDay = 'Every day';
  static const turnOnAt = 'Turn on at';
  static const turnOffAt = 'Turn off at';
  static const enabled = 'Enabled';
  static const saveSchedule = 'Save schedule';
  static const noDays = 'Choose at least one day.';
  static const sameTimes = 'On and off times must be different.';
  static const tooMany = 'This socket already has 8 schedules.';
  static const deleteTitle = 'Delete schedule?';
  static const deleteBody = 'The schedule will be removed from the board.';
  static const emptyTitle = 'No schedules';
  static const emptyBody =
      'Add a schedule to switch a socket on and off at set times.';
  static const offlineMessage =
      'The board is offline, so timers and schedules cannot be changed.';
  static const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static String window(String on, String off) => '$on – $off';
  static const nextDay = ' (next day)';
  static String moreFor(String name) => 'Options for $name schedule';
  static const pickTimeTitle = 'Choose time';
  static const confirmTime = 'Set time';
  static const scheduleActionsTitle = 'Schedule options';
  static const colon = ':';
  static const customDurationError = 'Enter 0–23 hours and 0–59 minutes.';
}
