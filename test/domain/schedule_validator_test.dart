import 'package:flutter_test/flutter_test.dart';
import 'package:sebiot/domain/entities/schedule.dart';
import 'package:sebiot/domain/services/schedule_validator.dart';
import 'package:sebiot/domain/value_objects/socket_number.dart';

Schedule _s(
  String id, {
  SocketNumber socket = SocketNumber.two,
  Set<Weekday> days = const {Weekday.mon},
  TimeOfDayValue on = const TimeOfDayValue(18, 0),
  TimeOfDayValue off = const TimeOfDayValue(22, 30),
}) => Schedule(
  id: id,
  socket: socket,
  days: days,
  onAt: on,
  offAt: off,
  enabled: true,
  confirmed: true,
);

void main() {
  const v = ScheduleValidator(maxPerSocket: 8);

  group('U-08 ScheduleValidator', () {
    test('U-08 no days is invalid', () {
      expect(v.check(_s('x', days: const {}), const []), ScheduleIssue.noDays);
    });

    test('U-08 equal times are invalid', () {
      expect(
        v.check(_s('x', off: const TimeOfDayValue(18, 0)), const []),
        ScheduleIssue.sameTimes,
      );
    });

    test('U-08 an overnight window is valid and flagged overnight', () {
      final s = _s(
        'x',
        on: const TimeOfDayValue(22, 0),
        off: const TimeOfDayValue(6, 0),
      );
      expect(v.check(s, const []), isNull);
      expect(s.isOvernight, isTrue);
    });

    test('U-08 the ninth schedule on one socket is rejected', () {
      final eight = [for (var i = 0; i < 8; i++) _s('s$i')];
      expect(v.check(_s('new'), eight), ScheduleIssue.tooMany);
    });

    test(
      'U-08 editing one of eight is allowed; other sockets do not count',
      () {
        final eight = [for (var i = 0; i < 8; i++) _s('s$i')];
        expect(v.check(_s('s3'), eight), isNull);
        expect(v.check(_s('new', socket: SocketNumber.one), eight), isNull);
      },
    );
  });
}
