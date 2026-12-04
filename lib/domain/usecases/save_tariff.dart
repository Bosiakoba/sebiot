import '../../core/result.dart';
import '../entities/command.dart';
import '../entities/tariff.dart';
import '../value_objects/command_id.dart';
import 'send_command.dart';

/// Validates and sends a tariff to the backend and the board.
final class SaveTariff extends SendCommand {
  /// Creates the use case.
  const SaveTariff(super.commands, super.clock, {super.timeout});

  /// Runs [Tariff.create] first; sends only a valid tariff.
  Future<Result<Acknowledged>> call({
    required String name,
    required List<TariffBlock> blocks,
    required CommandId id,
  }) async {
    final tariff = Tariff.create(
      name: name,
      setAtUtc: clock.nowUtc(),
      blocks: blocks,
    );
    return switch (tariff) {
      Ok(:final value) => send(id, SetTariffCommand(value)),
      Err(:final failure) => Err(failure),
    };
  }
}
