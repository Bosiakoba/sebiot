import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../../../domain/entities/power_event.dart';
import '../../../domain/services/event_merger.dart';
import '../../shared/application/board_session_controller.dart';
import '../../shared/providers.dart';

/// The outage log. Live events merge in by id, so a buffered event never
/// appears twice and an ongoing outage becomes a finished one in place.
class EventsController extends AsyncNotifier<List<PowerEvent>> {
  static const _merger = EventMerger();

  @override
  Future<List<PowerEvent>> build() async {
    ref.listen(boardSessionProvider.select((s) => s.lastPowerEvent), (_, e) {
      final held = state.value;
      if (e != null && held != null) {
        state = AsyncData(_merger.merge(held, [e]));
      }
    });
    ref.listen(boardSessionProvider.select((s) => s.liveConnected), (was, now) {
      if (now && was == false) refresh();
    });
    return _load(const []);
  }

  Future<List<PowerEvent>> _load(List<PowerEvent> held) async {
    final r = await ref.read(listPowerEventsProvider).call(held: held);
    return switch (r) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  /// Reloads, keeping what is held if the call fails.
  Future<void> refresh() async {
    final held = state.value ?? const <PowerEvent>[];
    final r = await ref.read(listPowerEventsProvider).call(held: held);
    if (!ref.mounted) return;
    switch (r) {
      case Ok(:final value):
        state = AsyncData(value);
      case Err(:final failure):
        if (state.value == null) {
          state = AsyncError(failure, StackTrace.current);
        }
    }
  }
}

final eventsProvider =
    AsyncNotifierProvider<EventsController, List<PowerEvent>>(
      EventsController.new,
    );
