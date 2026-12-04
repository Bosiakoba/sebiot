/// Source of the current time, so tests can control it.
abstract interface class Clock {
  DateTime nowUtc();
}

/// The real wall clock.
final class SystemClock implements Clock {
  const SystemClock();
  @override
  DateTime nowUtc() => DateTime.now().toUtc();
}
