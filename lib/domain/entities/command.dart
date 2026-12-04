import 'package:equatable/equatable.dart';

import '../value_objects/command_id.dart';
import '../value_objects/socket_number.dart';
import 'board.dart';
import 'schedule.dart';
import 'tariff.dart';

/// What a command asks the board to do.
sealed class CommandPayload extends Equatable {
  const CommandPayload();
}

/// Switch one socket on or off.
final class SwitchSocketCommand extends CommandPayload {
  /// Creates the payload.
  const SwitchSocketCommand({required this.socket, required this.on});

  /// Which socket.
  final SocketNumber socket;

  /// Requested state.
  final bool on;

  @override
  List<Object?> get props => [socket, on];
}

/// Change the restoration policy.
final class SetPolicyCommand extends CommandPayload {
  /// Creates the payload.
  const SetPolicyCommand(this.policy);

  /// Requested policy.
  final RestorationPolicy policy;

  @override
  List<Object?> get props => [policy];
}

/// Replace the tariff.
final class SetTariffCommand extends CommandPayload {
  /// Creates the payload.
  const SetTariffCommand(this.tariff);

  /// Requested tariff.
  final Tariff tariff;

  @override
  List<Object?> get props => [tariff];
}

/// Create or update a schedule.
final class SaveScheduleCommand extends CommandPayload {
  /// Creates the payload.
  const SaveScheduleCommand(this.schedule);

  /// Requested schedule.
  final Schedule schedule;

  @override
  List<Object?> get props => [schedule];
}

/// Delete a schedule.
final class RemoveScheduleCommand extends CommandPayload {
  /// Creates the payload.
  const RemoveScheduleCommand(this.scheduleId);

  /// Schedule to delete.
  final String scheduleId;

  @override
  List<Object?> get props => [scheduleId];
}

/// Start a countdown.
final class SetCountdownCommand extends CommandPayload {
  /// Creates the payload.
  const SetCountdownCommand(this.countdown);

  /// Requested countdown.
  final Countdown countdown;

  @override
  List<Object?> get props => [countdown];
}

/// Cancel a socket's countdown.
final class CancelCountdownCommand extends CommandPayload {
  /// Creates the payload.
  const CancelCountdownCommand(this.socket);

  /// Which socket.
  final SocketNumber socket;

  @override
  List<Object?> get props => [socket];
}

/// Rename a socket.
final class RenameSocketCommand extends CommandPayload {
  /// Creates the payload.
  const RenameSocketCommand({required this.socket, required this.name});

  /// Which socket.
  final SocketNumber socket;

  /// New name.
  final String name;

  @override
  List<Object?> get props => [socket, name];
}

/// One change sent to the board.
final class Command extends Equatable {
  /// Creates a command.
  const Command({
    required this.id,
    required this.payload,
    required this.createdAtUtc,
  });

  /// Unique id.
  final CommandId id;

  /// What to do.
  final CommandPayload payload;

  /// When the app created it.
  final DateTime createdAtUtc;

  @override
  List<Object?> get props => [id, payload, createdAtUtc];
}

/// Outcome the board reports for a command.
sealed class CommandOutcome {
  const CommandOutcome();
}

/// The board applied and saved the command.
final class Acknowledged extends CommandOutcome {
  /// Creates an acknowledgement.
  const Acknowledged(this.confirmedAtUtc);

  /// When the board confirmed it.
  final DateTime confirmedAtUtc;
}
