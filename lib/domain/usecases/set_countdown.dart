import '../../core/failure.dart';
import '../../core/result.dart';
import '../entities/command.dart';
import '../entities/schedule.dart';
import '../entities/socket_unit.dart';
import '../value_objects/command_id.dart';
import '../value_objects/socket_number.dart';
import 'send_command.dart';

/// Starts a countdown, converting the duration to an absolute UTC end.
final class SetCountdown extends SendCommand {
  /// Creates the use case.
  const SetCountdown(super.commands, super.clock, {super.timeout});

  /// Sends the countdown. A zero or negative [after], or an unknown
  /// [target], gives a [ValidationFailure].
  Future<Result<Acknowledged>> call(
    SocketNumber socket, {
    required SwitchState target,
    required Duration after,
    required CommandId id,
  }) async {
    if (after <= Duration.zero || target == SwitchState.unknown) {
      return const Err(ValidationFailure('countdown'));
    }
    return send(
      id,
      SetCountdownCommand(
        Countdown(
          socket: socket,
          target: target,
          endsAtUtc: clock.nowUtc().add(after),
        ),
      ),
    );
  }
}
