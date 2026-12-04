import 'board.dart';
import 'power_event.dart';
import 'reading.dart';
import 'socket_unit.dart';

/// Something the backend pushes to the app.
sealed class LiveEvent {
  const LiveEvent();
}

/// A new whole-board reading.
final class ReadingReceived extends LiveEvent {
  /// Wraps a reading.
  const ReadingReceived(this.reading);

  /// The reading.
  final Reading reading;
}

/// The board record changed.
final class BoardChanged extends LiveEvent {
  /// Wraps a board.
  const BoardChanged(this.board);

  /// The board.
  final Board board;
}

/// A socket's confirmed state changed (app, button, timer or policy).
final class SocketChanged extends LiveEvent {
  /// Wraps a socket.
  const SocketChanged(this.socket);

  /// The socket.
  final SocketUnit socket;
}

/// An outage started or ended.
final class PowerEventReceived extends LiveEvent {
  /// Wraps an event.
  const PowerEventReceived(this.event);

  /// The event.
  final PowerEvent event;
}

/// The app's live link to the service opened or dropped.
final class LiveConnectionChanged extends LiveEvent {
  /// Creates the event.
  const LiveConnectionChanged({required this.connected});

  /// Whether the link is open.
  final bool connected;
}
