import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/id_generator.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/board_repository.dart';
import '../../domain/repositories/command_repository.dart';
import '../../domain/repositories/event_repository.dart';
import '../../domain/repositories/live_repository.dart';
import '../../domain/repositories/push_repository.dart';
import '../../domain/repositories/reading_repository.dart';
import '../../domain/repositories/schedule_repository.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/repositories/simulator_controls.dart';
import '../../domain/usecases/cancel_countdown.dart';
import '../../domain/usecases/get_board_snapshot.dart';
import '../../domain/usecases/get_history.dart';
import '../../domain/usecases/get_settings.dart';
import '../../domain/usecases/get_today_energy_and_cost.dart';
import '../../domain/usecases/list_power_events.dart';
import '../../domain/usecases/list_schedules.dart';
import '../../domain/usecases/pair_board.dart';
import '../../domain/usecases/remove_schedule.dart';
import '../../domain/usecases/rename_socket.dart';
import '../../domain/usecases/restore_session.dart';
import '../../domain/usecases/save_restoration_policy.dart';
import '../../domain/usecases/save_schedule.dart';
import '../../domain/usecases/save_tariff.dart';
import '../../domain/usecases/send_password_reset.dart';
import '../../domain/usecases/set_countdown.dart';
import '../../domain/usecases/sign_in.dart';
import '../../domain/usecases/sign_out.dart';
import '../../domain/usecases/sign_up.dart';
import '../../domain/usecases/switch_socket.dart';
import '../../domain/usecases/watch_live_events.dart';

// Repositories: bootstrap.dart overrides every one of these per flavour.
// Nothing else constructs a repository.
Never _missing() => throw UnimplementedError('Provided by bootstrap.dart');

final authRepositoryProvider = Provider<AuthRepository>((ref) => _missing());
final boardRepositoryProvider = Provider<BoardRepository>((ref) => _missing());
final commandRepositoryProvider = Provider<CommandRepository>(
  (ref) => _missing(),
);
final readingRepositoryProvider = Provider<ReadingRepository>(
  (ref) => _missing(),
);
final eventRepositoryProvider = Provider<EventRepository>((ref) => _missing());
final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => _missing(),
);
final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => _missing(),
);
final liveRepositoryProvider = Provider<LiveRepository>((ref) => _missing());
final pushRepositoryProvider = Provider<PushRepository>((ref) => _missing());
final clockProvider = Provider<Clock>((ref) => const SystemClock());
final idGeneratorProvider = Provider<IdGenerator>((ref) => _missing());

/// Debug switches; null outside the dev flavour.
final simulatorControlsProvider = Provider<SimulatorControls?>((ref) => null);

/// True when the fake backend is active, so the "Demo data" tag shows.
final isDemoProvider = Provider<bool>((ref) => false);

// Use cases.
final signInProvider = Provider(
  (ref) => SignIn(ref.watch(authRepositoryProvider)),
);
final signUpProvider = Provider(
  (ref) => SignUp(ref.watch(authRepositoryProvider)),
);
final sendPasswordResetProvider = Provider(
  (ref) => SendPasswordReset(ref.watch(authRepositoryProvider)),
);
final signOutProvider = Provider(
  (ref) => SignOut(ref.watch(authRepositoryProvider)),
);
final restoreSessionProvider = Provider(
  (ref) => RestoreSession(ref.watch(authRepositoryProvider)),
);
final pairBoardProvider = Provider(
  (ref) => PairBoard(ref.watch(boardRepositoryProvider)),
);
final getBoardSnapshotProvider = Provider(
  (ref) => GetBoardSnapshot(
    ref.watch(boardRepositoryProvider),
    ref.watch(readingRepositoryProvider),
  ),
);
final switchSocketProvider = Provider(
  (ref) => SwitchSocket(
    ref.watch(commandRepositoryProvider),
    ref.watch(clockProvider),
  ),
);
final renameSocketProvider = Provider(
  (ref) => RenameSocket(
    ref.watch(commandRepositoryProvider),
    ref.watch(clockProvider),
  ),
);
final getTodayEnergyAndCostProvider = Provider(
  (ref) => GetTodayEnergyAndCost(
    ref.watch(readingRepositoryProvider),
    ref.watch(settingsRepositoryProvider),
    ref.watch(clockProvider),
  ),
);
final getHistoryProvider = Provider(
  (ref) => GetHistory(
    ref.watch(readingRepositoryProvider),
    ref.watch(settingsRepositoryProvider),
  ),
);
final listPowerEventsProvider = Provider(
  (ref) => ListPowerEvents(ref.watch(eventRepositoryProvider)),
);
final listSchedulesProvider = Provider(
  (ref) => ListSchedules(ref.watch(scheduleRepositoryProvider)),
);
final saveScheduleProvider = Provider(
  (ref) => SaveSchedule(
    ref.watch(commandRepositoryProvider),
    ref.watch(clockProvider),
  ),
);
final removeScheduleProvider = Provider(
  (ref) => RemoveSchedule(
    ref.watch(commandRepositoryProvider),
    ref.watch(clockProvider),
  ),
);
final setCountdownProvider = Provider(
  (ref) => SetCountdown(
    ref.watch(commandRepositoryProvider),
    ref.watch(clockProvider),
  ),
);
final cancelCountdownProvider = Provider(
  (ref) => CancelCountdown(
    ref.watch(commandRepositoryProvider),
    ref.watch(clockProvider),
  ),
);
final getSettingsProvider = Provider(
  (ref) => GetSettings(ref.watch(settingsRepositoryProvider)),
);
final saveTariffProvider = Provider(
  (ref) => SaveTariff(
    ref.watch(commandRepositoryProvider),
    ref.watch(clockProvider),
  ),
);
final saveRestorationPolicyProvider = Provider(
  (ref) => SaveRestorationPolicy(
    ref.watch(commandRepositoryProvider),
    ref.watch(clockProvider),
  ),
);
final watchLiveEventsProvider = Provider(
  (ref) => WatchLiveEvents(ref.watch(liveRepositoryProvider)),
);
