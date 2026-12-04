import 'package:flutter_test/flutter_test.dart';
import 'package:sebiot/core/number_format.dart';
import 'package:sebiot/core/time_format.dart';

void main() {
  group('U-09 AppTime', () {
    final t = DateTime.utc(2026, 12, 4, 14, 5, 12);

    test('U-09 formats date and time in Africa/Accra', () {
      expect(AppTime.dateTime(t), '4 Dec 2026, 14:05');
      expect(AppTime.date(t), '4 Dec 2026');
      expect(AppTime.time(t), '14:05');
    });

    test('U-09 age buckets at their boundaries', () {
      String age(Duration d) => AppTime.age(d);
      expect(age(const Duration(seconds: 9)), 'just now');
      expect(age(const Duration(seconds: 10)), '10 s ago');
      expect(age(const Duration(seconds: 59)), '59 s ago');
      expect(age(const Duration(seconds: 60)), '1 min ago');
      expect(age(const Duration(minutes: 59)), '59 min ago');
      expect(age(const Duration(minutes: 60)), '1 h ago');
      expect(age(const Duration(hours: 23)), '23 h ago');
      expect(age(const Duration(hours: 24)), '1 d ago');
    });

    test('U-09 durations', () {
      expect(AppTime.duration(const Duration(seconds: 45)), '45 s');
      expect(AppTime.duration(const Duration(minutes: 12)), '12 min');
      expect(AppTime.duration(const Duration(minutes: 80)), '1 h 20 min');
      expect(AppTime.duration(const Duration(hours: 51)), '2 d 3 h');
    });

    test('U-09 start of day and month', () {
      expect(AppTime.startOfDay(t), DateTime.utc(2026, 12, 4));
      expect(AppTime.startOfMonth(t), DateTime.utc(2026, 12));
    });
  });

  group('U-09 AppNumbers', () {
    test('U-09 readings use the 10.4 formats', () {
      expect(AppNumbers.watts(1240.4), '1,240');
      expect(AppNumbers.volts(231.44), '231.4');
      expect(AppNumbers.amps(5.364), '5.36');
      expect(AppNumbers.kwhFromWattHours(3470), '3.47');
      expect(AppNumbers.kwhFromWattHours(3475), '3.48');
      expect(AppNumbers.kwhFromWattHours(1234567), '1,234.57');
      expect(AppNumbers.cedisFromPesewas(1852), '18.52');
      expect(AppNumbers.cedisFromPesewas(5), '0.05');
    });
  });
}
