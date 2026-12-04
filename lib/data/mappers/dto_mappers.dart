import '../../domain/entities/board.dart';
import '../../domain/entities/command.dart';
import '../../domain/entities/power_event.dart';
import '../../domain/entities/reading.dart';
import '../../domain/entities/schedule.dart';
import '../../domain/entities/socket_unit.dart';
import '../../domain/entities/tariff.dart';
import '../../domain/value_objects/amps.dart';
import '../../domain/value_objects/socket_number.dart';
import '../../domain/value_objects/volts.dart';
import '../../domain/value_objects/watt_hours.dart';
import '../../domain/value_objects/watts.dart';
import '../dto/dtos.dart';

/// Pure conversions between wire DTOs and domain entities.
abstract final class DtoMappers {
  static DateTime _utc(String iso) => DateTime.parse(iso).toUtc();

  static String _iso(DateTime dt) => dt.toUtc().toIso8601String();

  static SwitchState _switchState(String raw) => switch (raw) {
    'on' => SwitchState.on,
    'off' => SwitchState.off,
    _ => SwitchState.unknown,
  };

  static String _switchStateWire(SwitchState s) => switch (s) {
    SwitchState.on => 'on',
    SwitchState.off => 'off',
    SwitchState.unknown => 'unknown',
  };

  static RestorationPolicy _policy(int code) => code == 2
      ? RestorationPolicy.keepOff
      : RestorationPolicy.restorePrevious;

  static Weekday _weekday(String raw) => switch (raw) {
    'mon' => Weekday.mon,
    'tue' => Weekday.tue,
    'wed' => Weekday.wed,
    'thu' => Weekday.thu,
    'fri' => Weekday.fri,
    'sat' => Weekday.sat,
    'sun' => Weekday.sun,
    _ => throw FormatException('Unknown weekday: $raw'),
  };

  static TimeOfDayValue _time(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) throw FormatException('Invalid time: $hhmm');
    return TimeOfDayValue(int.parse(parts[0]), int.parse(parts[1]));
  }

  static String _timeWire(TimeOfDayValue t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  static Board boardFromDto(BoardDto dto) => Board(
    id: dto.id,
    name: dto.name,
    isReachable: dto.reachable,
    lastSeenUtc: dto.lastSeen == null ? null : _utc(dto.lastSeen!),
    mainsPresent: dto.mainsPresent,
    policy: _policy(dto.policy),
  );

  static BoardDto boardToDto(Board b) => BoardDto(
    id: b.id,
    name: b.name,
    reachable: b.isReachable,
    lastSeen: b.lastSeenUtc == null ? null : _iso(b.lastSeenUtc!),
    mainsPresent: b.mainsPresent,
    policy: b.policy.code,
  );

  static SocketUnit socketFromDto(SocketDto dto) {
    final num = SocketNumber.tryFrom(dto.number);
    if (num == null) throw FormatException('Invalid socket: ${dto.number}');
    return SocketUnit(
      number: num,
      name: dto.name,
      confirmed: _switchState(dto.state),
      lastConfirmedUtc: dto.confirmedAt == null ? null : _utc(dto.confirmedAt!),
    );
  }

  static SocketDto socketToDto(SocketUnit s) => SocketDto(
    number: s.number.value,
    name: s.name,
    state: _switchStateWire(s.confirmed),
    confirmedAt: s.lastConfirmedUtc == null ? null : _iso(s.lastConfirmedUtc!),
  );

  static Reading readingFromDto(ReadingDto dto) => Reading(
    timestampUtc: _utc(dto.timestamp),
    vrms: Volts(dto.vrms < 0 ? 0 : dto.vrms),
    irms: Amps(dto.irms < 0 ? 0 : dto.irms),
    activePower: Watts(dto.activePowerW < 0 ? 0 : dto.activePowerW),
    totalEnergy: WattHours(dto.totalWattHours < 0 ? 0 : dto.totalWattHours),
  );

  static ReadingDto readingToDto(Reading r) => ReadingDto(
    timestamp: _iso(r.timestampUtc),
    vrms: r.vrms.value,
    irms: r.irms.value,
    activePowerW: r.activePower.value,
    totalWattHours: r.totalEnergy.value,
  );

  static ReadingBucket bucketFromDto(BucketDto dto) => ReadingBucket(
    startUtc: _utc(dto.start),
    energy: WattHours(dto.wattHours < 0 ? 0 : dto.wattHours),
    averagePower: Watts(dto.avgPowerW < 0 ? 0 : dto.avgPowerW),
    peakPower: Watts(dto.peakPowerW < 0 ? 0 : dto.peakPowerW),
  );

  static BucketDto bucketToDto(ReadingBucket b) => BucketDto(
    start: _iso(b.startUtc),
    wattHours: b.energy.value,
    avgPowerW: b.averagePower.value,
    peakPowerW: b.peakPower.value,
  );

  static PowerEvent eventFromDto(EventDto dto) => PowerEvent(
    id: dto.id,
    outageStartUtc: _utc(dto.outageStart),
    restoredUtc: dto.restored == null ? null : _utc(dto.restored!),
    bufferedOnBoard: dto.bufferedOnBoard,
    syncedAtUtc: dto.syncedAt == null ? null : _utc(dto.syncedAt!),
  );

  static EventDto eventToDto(PowerEvent e) => EventDto(
    id: e.id,
    outageStart: _iso(e.outageStartUtc),
    restored: e.restoredUtc == null ? null : _iso(e.restoredUtc!),
    bufferedOnBoard: e.bufferedOnBoard,
    syncedAt: e.syncedAtUtc == null ? null : _iso(e.syncedAtUtc!),
  );

  static Schedule scheduleFromDto(ScheduleDto dto) {
    final socket = SocketNumber.tryFrom(dto.socket);
    if (socket == null) throw FormatException('Invalid socket: ${dto.socket}');
    return Schedule(
      id: dto.id,
      socket: socket,
      days: {for (final d in dto.days) _weekday(d)},
      onAt: _time(dto.onAt),
      offAt: _time(dto.offAt),
      enabled: dto.enabled,
      confirmed: dto.confirmed ?? false,
    );
  }

  static ScheduleDto scheduleToDto(Schedule s, {bool includeConfirmed = true}) =>
      ScheduleDto(
        id: s.id,
        socket: s.socket.value,
        days: [for (final d in s.days) d.name],
        onAt: _timeWire(s.onAt),
        offAt: _timeWire(s.offAt),
        enabled: s.enabled,
        confirmed: includeConfirmed ? s.confirmed : null,
      );

  static Countdown countdownFromDto(CountdownDto dto) {
    final socket = SocketNumber.tryFrom(dto.socket);
    if (socket == null) throw FormatException('Invalid socket: ${dto.socket}');
    return Countdown(
      socket: socket,
      target: _switchState(dto.target),
      endsAtUtc: _utc(dto.endsAt),
    );
  }

  static CountdownDto countdownToDto(Countdown c) => CountdownDto(
    socket: c.socket.value,
    target: _switchStateWire(c.target),
    endsAt: _iso(c.endsAtUtc),
  );

  static Tariff tariffFromDto(TariffDto dto) {
    final blocks = [
      for (final b in dto.blocks)
        TariffBlock(
          upTo: b.upToWh == null ? null : WattHours(b.upToWh!),
          rateMicroCedisPerKwh: b.rateMicroCedisPerKwh,
        ),
    ];
    final created = Tariff.create(
      name: dto.name,
      setAtUtc: _utc(dto.setAt),
      blocks: blocks,
    );
    final value = created.valueOrNull;
    if (value == null) throw FormatException('Invalid tariff DTO: ${dto.name}');
    return value;
  }

  static TariffDto tariffToDto(Tariff t) => TariffDto(
    name: t.name,
    setAt: _iso(t.setAtUtc),
    blocks: [
      for (final b in t.blocks)
        TariffBlockDto(
          upToWh: b.upTo?.value,
          rateMicroCedisPerKwh: b.rateMicroCedisPerKwh,
        ),
    ],
  );

  static Map<String, Object?> commandToJson(Command c) {
    final (type, payload) = switch (c.payload) {
      SwitchSocketCommand(:final socket, :final on) => (
        'switch_socket',
        <String, Object?>{'socket': socket.value, 'on': on},
      ),
      SetPolicyCommand(:final policy) => (
        'set_policy',
        <String, Object?>{'policy': policy.code},
      ),
      SetTariffCommand(:final tariff) => (
        'set_tariff',
        tariffToDto(tariff).toJson(),
      ),
      SaveScheduleCommand(:final schedule) => (
        'save_schedule',
        scheduleToDto(schedule, includeConfirmed: false).toJson(
          includeConfirmed: false,
        ),
      ),
      RemoveScheduleCommand(:final scheduleId) => (
        'remove_schedule',
        <String, Object?>{'scheduleId': scheduleId},
      ),
      SetCountdownCommand(:final countdown) => (
        'set_countdown',
        countdownToDto(countdown).toJson(),
      ),
      CancelCountdownCommand(:final socket) => (
        'cancel_countdown',
        <String, Object?>{'socket': socket.value},
      ),
      RenameSocketCommand(:final socket, :final name) => (
        'rename_socket',
        <String, Object?>{'socket': socket.value, 'name': name},
      ),
    };
    return {
      'id': c.id.value,
      'type': type,
      'createdAt': _iso(c.createdAtUtc),
      'payload': payload,
    };
  }
}
