import '../../core/failure.dart';

/// The one place a [Failure] becomes words. A screen never builds its own.
abstract final class FailureMessages {
  static const network =
      "Can't reach the service. Check your internet connection.";
  static const timeout =
      'The board did not confirm in time. It may or may not have switched. '
      'The state shown is what the board last reported.';
  static const boardOffline =
      "The board is offline, so this change can't be sent.";
  static const socketFault = 'The board reported a fault on this socket.';
  static const invalidSchedule =
      'The board could not accept this schedule. Check the days and times.';
  static const refused = 'The board refused this change.';
  static const unauthorised = 'Your session has ended. Please sign in again.';
  static const generic = 'Something went wrong. Please try again.';

  static String of(Failure failure) => switch (failure) {
    NetworkFailure() => network,
    TimeoutFailure() => timeout,
    BoardOfflineFailure() => boardOffline,
    RejectedFailure(code: 'socket_fault') => socketFault,
    RejectedFailure(code: 'invalid_schedule') => invalidSchedule,
    RejectedFailure() => refused,
    UnauthorisedFailure() => unauthorised,
    ValidationFailure(:final message) => message,
    StorageFailure() || UnknownFailure() || NotFoundFailure() => generic,
  };
}
