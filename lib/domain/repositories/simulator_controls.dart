/// Debug switches for the dev-flavour simulator (master prompt 11.6).
/// Only the fake backend implements it; prod provides none.
abstract interface class SimulatorControls {
  /// Delay before the fake board acknowledges a command.
  Duration get ackDelay;
  set ackDelay(Duration value);

  /// The next command is rejected.
  void rejectNextCommand();

  /// Whether the board has internet.
  bool get boardOnline;
  set boardOnline(bool value);

  /// Whether the phone can reach the service.
  bool get serviceReachable;
  set serviceReachable(bool value);

  /// Whether mains is present.
  bool get mainsPresent;

  /// Starts a mains outage.
  void startOutage();

  /// Restores mains.
  void restoreMains();

  /// Adds events the board buffered while offline.
  void addBufferedEvents();

  /// Expires the session.
  void expireSession();

  /// Clears all data.
  void resetToEmpty();
}
