import 'package:sebiot/core/clock.dart';
import 'package:sebiot/core/id_generator.dart';

/// A clock tests can move by hand.
class FixedClock implements Clock {
  FixedClock(this.now);
  DateTime now;
  @override
  DateTime nowUtc() => now;
}

/// Ids "cmd-1", "cmd-2", ...
class SequentialIds implements IdGenerator {
  int _n = 0;
  @override
  String next() => 'cmd-${++_n}';
}
