import '../../core/result.dart';

/// Outage notifications.
abstract interface class PushRepository {
  /// True if the owner allowed notifications.
  Future<Result<bool>> requestPermission();

  /// Null while the owner has not decided.
  Future<Result<bool?>> permissionDecided();

  /// Records that the owner chose "Not now", so the prompt is not shown again.
  Future<Result<void>> declinePermission();

  /// Sends the device token to the backend.
  Future<Result<void>> registerDevice();

  /// Event ids from notifications the owner tapped.
  Stream<String> watchOpenedEventIds();
}
