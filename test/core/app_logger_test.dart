import 'package:flutter_test/flutter_test.dart';
import 'package:sebiot/core/app_logger.dart';

void main() {
  test('AR-03 the logger redacts tokens, passwords and pairing codes', () {
    final lines = <String>[];
    AppLogger(minimum: LogLevel.debug, sink: lines.add).info(
      'login {"email":"a@b.gh","password":"hunter22","accessToken":"abc.def"} '
      'Authorization: Bearer xyz.123 pairingCode=SEB4K29Q',
    );
    final out = lines.single;
    for (final secret in ['hunter22', 'abc.def', 'xyz.123', 'SEB4K29Q']) {
      expect(out, isNot(contains(secret)));
    }
    expect(out, contains('a@b.gh'));
  });

  test('AR-03 release level drops debug and info', () {
    final lines = <String>[];
    AppLogger(minimum: LogLevel.warning, sink: lines.add)
      ..debug('d')
      ..info('i')
      ..warning('w');
    expect(lines, ['[warning] w']);
  });
}
