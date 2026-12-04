import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../core/clock.dart';
import '../../core/constants.dart';
import '../../domain/entities/live_event.dart';
import '../dto/dtos.dart';
import '../mappers/dto_mappers.dart';

/// Factory for opening a WebSocket with Bearer Authorization header.
/// Overridden in tests (U-14) with a fake channel.
typedef WebSocketConnector =
    Future<WebSocketChannel> Function(Uri uri, Map<String, Object> headers);

/// Production live WebSocket channel (`wss://<host>/v1/live`) implementing
/// Master Prompt section 11.3:
/// - Sends `Authorization: Bearer <token>` in headers (never URL)
/// - Replies to `ping` with `pong`
/// - Reconnects with 1, 2, 4, 8, 16, 30 s exponential backoff +/- 20% jitter
/// - Resets backoff after a stable 10 s connection
final class LiveChannel {
  LiveChannel({
    required this._wsUri,
    required this._getAccessToken,
    required this._refreshAccessToken,
    required this._onSessionExpired,
    WebSocketConnector? connector,
    this._clock = const SystemClock(),
    Random? random,
  }) : _connector = connector ?? _defaultConnect,
       _random = random ?? Random();

  final Uri _wsUri;
  final Future<String?> Function() _getAccessToken;
  final Future<String?> Function() _refreshAccessToken;
  final Future<void> Function() _onSessionExpired;
  final WebSocketConnector _connector;
  final Clock _clock;
  final Random _random;

  final _events = StreamController<LiveEvent>.broadcast();
  final _commandResults = StreamController<CommandResultDto>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<Object?>? _sub;
  Timer? _reconnectTimer;
  DateTime? _connectedAtUtc;
  int _attempt = 0;
  bool _started = false;
  bool _disposed = false;
  bool _connected = false;

  /// True while the WebSocket is currently open.
  bool get isConnected => _connected;

  /// Stream of domain [LiveEvent]s (including [LiveConnectionChanged]).
  Stream<LiveEvent> watch() {
    if (!_started && !_disposed) {
      _started = true;
      unawaited(_connect());
    }
    return _events.stream;
  }

  /// Stream of `command_result` payloads pushed over the live socket.
  Stream<CommandResultDto> get commandResults => _commandResults.stream;

  /// Pure backoff calculation for attempt index [attempt] (0-based), exported
  /// so U-14 can assert exact bounds.
  static Duration backoffFor(int attempt, {required double jitterSample}) {
    final idx = attempt.clamp(0, kLiveBackoffSeconds.length - 1);
    final baseMs = kLiveBackoffSeconds[idx] * 1000;
    // jitterSample in [0, 1) maps to [-kLiveJitterFraction, +kLiveJitterFraction]
    final factor = 1 + ((jitterSample * 2) - 1) * kLiveJitterFraction;
    return Duration(milliseconds: (baseMs * factor).round());
  }

  static Future<WebSocketChannel> _defaultConnect(
    Uri uri,
    Map<String, Object> headers,
  ) async {
    final channel = IOWebSocketChannel.connect(uri, headers: headers);
    await channel.ready;
    return channel;
  }

  Future<void> _connect({bool retriedAuth = false}) async {
    if (_disposed) return;
    final token = await _getAccessToken();
    if (token == null || token.isEmpty) {
      _scheduleReconnect();
      return;
    }
    try {
      final channel = await _connector(_wsUri, {
        'Authorization': 'Bearer $token',
      });
      if (_disposed) {
        await channel.sink.close();
        return;
      }
      _channel = channel;
      _connected = true;
      _connectedAtUtc = _clock.nowUtc();
      if (!_events.isClosed) {
        _events.add(const LiveConnectionChanged(connected: true));
      }
      _sub = channel.stream.listen(
        _onMessage,
        onError: (_) => _handleDisconnect(),
        onDone: _handleDisconnect,
        cancelOnError: true,
      );
    } catch (e) {
      final msg = e.toString();
      if (!retriedAuth && msg.contains('401')) {
        final fresh = await _refreshAccessToken();
        if (fresh != null) {
          await _connect(retriedAuth: true);
          return;
        }
        await _onSessionExpired();
        return;
      }
      _handleDisconnect();
    }
  }

  void _onMessage(Object? raw) {
    if (raw is! String) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) return;
      final type = decoded['type'] as String?;
      final data = decoded['data'];
      if (type == 'ping') {
        _channel?.sink.add(jsonEncode(const {'type': 'pong'}));
        return;
      }
      if (data is! Map<String, Object?>) return;
      switch (type) {
        case 'reading':
          _events.add(
            ReadingReceived(
              DtoMappers.readingFromDto(ReadingDto.fromJson(data)),
            ),
          );
        case 'board':
          _events.add(
            BoardChanged(DtoMappers.boardFromDto(BoardDto.fromJson(data))),
          );
        case 'socket':
          _events.add(
            SocketChanged(DtoMappers.socketFromDto(SocketDto.fromJson(data))),
          );
        case 'power_event':
          _events.add(
            PowerEventReceived(
              DtoMappers.eventFromDto(EventDto.fromJson(data)),
            ),
          );
        case 'command_result':
          _commandResults.add(CommandResultDto.fromJson(data));
      }
    } catch (_) {
      // Malformed frames are ignored rather than crashing the stream.
    }
  }

  void _handleDisconnect() {
    if (_disposed) return;
    final wasConnected = _connected;
    final connectedAt = _connectedAtUtc;
    _connected = false;
    _connectedAtUtc = null;
    unawaited(_sub?.cancel());
    _sub = null;
    _channel = null;
    if (wasConnected && !_events.isClosed) {
      _events.add(const LiveConnectionChanged(connected: false));
    }
    if (connectedAt != null &&
        _clock.nowUtc().difference(connectedAt) >= kLiveStableResetAfter) {
      _attempt = 0;
    }
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    _reconnectTimer?.cancel();
    final delay = backoffFor(_attempt, jitterSample: _random.nextDouble());
    _attempt++;
    _reconnectTimer = Timer(delay, () => unawaited(_connect()));
  }

  Future<void> dispose() async {
    _disposed = true;
    _reconnectTimer?.cancel();
    await _sub?.cancel();
    await _channel?.sink.close();
    await _events.close();
    await _commandResults.close();
  }
}
