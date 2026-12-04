import '../../core/result.dart';
import '../entities/board.dart';
import '../entities/tariff.dart';

/// Tariff and policy.
abstract interface class SettingsRepository {
  /// Null until the owner sets one.
  Future<Result<Tariff?>> getTariff();

  /// The confirmed policy.
  Future<Result<RestorationPolicy>> getPolicy();
}
