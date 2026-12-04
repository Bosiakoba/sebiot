/// Every way an operation can fail. [message] is for logs only; the UI maps
/// each type to its own wording.
sealed class Failure {
  const Failure(this.message);
  final String message;

  @override
  String toString() => '$runtimeType($message)';
}

final class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

final class TimeoutFailure extends Failure {
  const TimeoutFailure(super.message);
}

final class UnauthorisedFailure extends Failure {
  const UnauthorisedFailure(super.message);
}

final class BoardOfflineFailure extends Failure {
  const BoardOfflineFailure(super.message);
}

final class RejectedFailure extends Failure {
  const RejectedFailure(super.message, this.code);
  final String code;
}

/// [message] is written for the person (the controller chooses it).
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}

final class StorageFailure extends Failure {
  const StorageFailure(super.message);
}

final class UnknownFailure extends Failure {
  const UnknownFailure(super.message);
}
