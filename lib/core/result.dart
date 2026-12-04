import 'failure.dart';

/// The outcome of an operation that can fail: [Ok] or [Err].
sealed class Result<T> {
  const Result();

  /// Folds the result into a single value.
  R when<R>({
    required R Function(T value) ok,
    required R Function(Failure failure) err,
  }) => switch (this) {
    Ok<T>(:final value) => ok(value),
    Err<T>(:final failure) => err(failure),
  };

  /// The value, or null when this is an [Err].
  T? get valueOrNull => switch (this) {
    Ok<T>(:final value) => value,
    Err<T>() => null,
  };

  /// The failure, or null when this is an [Ok].
  Failure? get failureOrNull => switch (this) {
    Ok<T>() => null,
    Err<T>(:final failure) => failure,
  };
}

/// A successful result.
final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

/// A failed result.
final class Err<T> extends Result<T> {
  const Err(this.failure);
  final Failure failure;
}
