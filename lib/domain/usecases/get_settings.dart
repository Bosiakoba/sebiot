import '../../core/result.dart';
import '../entities/board.dart';
import '../entities/tariff.dart';
import '../repositories/settings_repository.dart';

/// Tariff and policy together.
final class SettingsSnapshot {
  /// Creates the value.
  const SettingsSnapshot({required this.tariff, required this.policy});

  /// Null until set.
  final Tariff? tariff;

  /// The confirmed policy.
  final RestorationPolicy policy;
}

/// Loads settings.
final class GetSettings {
  /// Creates the use case.
  const GetSettings(this._settings);
  final SettingsRepository _settings;

  /// Loads both.
  Future<Result<SettingsSnapshot>> call() async {
    final t = await _settings.getTariff();
    if (t case Err(:final failure)) return Err(failure);
    final p = await _settings.getPolicy();
    if (p case Err(:final failure)) return Err(failure);
    return Ok(SettingsSnapshot(tariff: t.valueOrNull, policy: p.valueOrNull!));
  }
}
