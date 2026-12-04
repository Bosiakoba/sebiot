import 'package:flutter_test/flutter_test.dart';
import 'package:sebiot/app/strings.dart';
import 'package:sebiot/domain/services/schedule_validator.dart';
import 'package:sebiot/domain/value_objects/watt_hours.dart';
import 'package:sebiot/features/settings/application/settings_controller.dart';
import 'package:sebiot/features/timers/presentation/schedule_form.dart';

TariffFormResult _v(String name, List<(String, String)> rows) =>
    validateTariffForm(
      name: name,
      rows: [for (final (l, r) in rows) TariffRowText(limit: l, rate: r)],
    );

void main() {
  group('W-04 tariff editor validation', () {
    test('W-04 a valid single rate parses without double', () {
      final r = _v('Residential', [('', '1.5')]);
      expect(r.errors, isEmpty);
      expect(r.blocks!.single.rateMicroCedisPerKwh, 1500000);
      expect(r.blocks!.single.upTo, isNull);
    });

    test('W-04 valid blocks', () {
      final r = _v('Home', [('50', '1'), ('300', '1.8'), ('', '2.5')]);
      expect(r.errors, isEmpty);
      expect(r.blocks!.map((b) => b.upTo), [
        const WattHours(50000),
        const WattHours(300000),
        null,
      ]);
    });

    test('W-04 messages match the strings in 12.6', () {
      expect(_v('', [('', '1')]).errors['name'], TariffFieldError.name);
      expect(_v('x' * 41, [('', '1')]).errors['name'], TariffFieldError.name);
      expect(_v('H', [('', '')]).errors['rate:0'], TariffFieldError.rate);
      expect(_v('H', [('', '-1')]).errors['rate:0'], TariffFieldError.rate);
      expect(_v('H', [('', '1,5')]).errors['rate:0'], TariffFieldError.rate);
      expect(
        _v('H', [('0', '1'), ('', '1')]).errors['limit:0'],
        TariffFieldError.limit,
      );
      expect(
        _v('H', [('50', '1'), ('50', '1'), ('', '1')]).errors['limit:1'],
        TariffFieldError.increase,
      );
      // The words themselves.
      expect(SettingsStrings.nameError, 'Enter a name of 1 to 40 characters.');
      expect(SettingsStrings.rateError, 'Enter a rate of 0 or more.');
      expect(SettingsStrings.limitError, 'Enter a limit above 0.');
      expect(
        SettingsStrings.increaseError,
        'Limits must increase from one block to the next.',
      );
    });
  });

  group('W-05 schedule form messages', () {
    test('W-05 each issue has its exact message', () {
      expect(
        scheduleIssueText(ScheduleIssue.noDays),
        'Choose at least one day.',
      );
      expect(
        scheduleIssueText(ScheduleIssue.sameTimes),
        'On and off times must be different.',
      );
      expect(
        scheduleIssueText(ScheduleIssue.tooMany),
        'This socket already has 8 schedules.',
      );
    });
  });
}
