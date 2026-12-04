import '../../core/result.dart';
import '../entities/board.dart';
import '../entities/command.dart';
import '../value_objects/command_id.dart';
import 'send_command.dart';

/// Sends a new restoration policy.
final class SaveRestorationPolicy extends SendCommand {
  /// Creates the use case.
  const SaveRestorationPolicy(super.commands, super.clock, {super.timeout});

  /// Sends the policy.
  Future<Result<Acknowledged>> call(
    RestorationPolicy policy, {
    required CommandId id,
  }) => send(id, SetPolicyCommand(policy));
}
