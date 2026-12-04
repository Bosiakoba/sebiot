import 'dart:developer' as developer;

/// Log levels, lowest first.
enum LogLevel { debug, info, warning, error }

/// The only logger. It redacts secrets before anything is written, and
/// release builds keep warning and above.
final class AppLogger {
  AppLogger({LogLevel? minimum, void Function(String line)? sink})
    : _minimum =
          minimum ??
          (const bool.fromEnvironment('dart.vm.product')
              ? LogLevel.warning
              : LogLevel.debug),
      _sink = sink ?? ((line) => developer.log(line, name: 'seb'));

  final LogLevel _minimum;
  final void Function(String line) _sink;

  static const _secretKeys = [
    'password',
    'accessToken',
    'refreshToken',
    'authorization',
    'pairingCode',
    'token',
  ];

  /// Removes secret values from [text].
  static String redact(String text) {
    var out = text.replaceAll(
      RegExp(r'Bearer\s+\S+', caseSensitive: false),
      'Bearer [redacted]',
    );
    for (final key in _secretKeys) {
      out = out.replaceAllMapped(
        RegExp(
          '("?$key"?\\s*[:=]\\s*)("[^"]*"|[^,}\\s]+)',
          caseSensitive: false,
        ),
        (m) => '${m.group(1)}[redacted]',
      );
    }
    return out;
  }

  void log(LogLevel level, String message) {
    if (level.index < _minimum.index) return;
    _sink('[${level.name}] ${redact(message)}');
  }

  void debug(String m) => log(LogLevel.debug, m);
  void info(String m) => log(LogLevel.info, m);
  void warning(String m) => log(LogLevel.warning, m);
  void error(String m) => log(LogLevel.error, m);
}
