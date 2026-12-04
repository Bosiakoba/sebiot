import 'package:flutter_test/flutter_test.dart';
import 'package:sebiot/core/decimal_parse.dart';

void main() {
  group('U-02 parseDecimalToScaled', () {
    final cases = <(String, int, int?)>[
      ('1.5', 6, 1500000),
      ('0.1234', 6, 123400),
      ('2', 6, 2000000),
      ('50', 3, 50000),
      ('0.5', 3, 500),
      ('50.0005', 3, null),
      ('1,5', 6, null),
      ('.5', 6, null),
      ('', 6, null),
    ];
    for (final (text, decimals, expected) in cases) {
      test('U-02 "$text" at $decimals decimals gives $expected', () {
        expect(parseDecimalToScaled(text, decimals: decimals), expected);
      });
    }

    test('U-02 rejects signs, spaces and two dots', () {
      expect(parseDecimalToScaled('-1', decimals: 6), isNull);
      expect(parseDecimalToScaled(' 1', decimals: 6), isNull);
      expect(parseDecimalToScaled('1.2.3', decimals: 6), isNull);
    });

    test('U-02 formatScaledDecimal round-trips', () {
      expect(formatScaledDecimal(1500000, decimals: 6), '1.5');
      expect(formatScaledDecimal(2000000, decimals: 6), '2');
      expect(formatScaledDecimal(500, decimals: 3), '0.5');
      expect(formatScaledDecimal(123400, decimals: 6), '0.1234');
    });
  });
}
