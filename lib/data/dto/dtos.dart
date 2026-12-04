/// Wire-format JSON DTOs matching Master Prompt section 11.2.
/// DTOs stay strictly inside `lib/data`.
library;

final class BoardDto {
  const BoardDto({
    required this.id,
    required this.name,
    required this.reachable,
    this.lastSeen,
    this.mainsPresent,
    required this.policy,
  });

  final String id;
  final String name;
  final bool reachable;
  final String? lastSeen;
  final bool? mainsPresent;
  final int policy;

  factory BoardDto.fromJson(Map<String, Object?> json) => BoardDto(
    id: json['id']! as String,
    name: json['name']! as String,
    reachable: json['reachable']! as bool,
    lastSeen: json['lastSeen'] as String?,
    mainsPresent: json['mainsPresent'] as bool?,
    policy: (json['policy']! as num).toInt(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'reachable': reachable,
    'lastSeen': lastSeen,
    'mainsPresent': mainsPresent,
    'policy': policy,
  };
}

final class SocketDto {
  const SocketDto({
    required this.number,
    required this.name,
    required this.state,
    this.confirmedAt,
  });

  final int number;
  final String name;
  final String state;
  final String? confirmedAt;

  factory SocketDto.fromJson(Map<String, Object?> json) => SocketDto(
    number: (json['number']! as num).toInt(),
    name: json['name']! as String,
    state: json['state']! as String,
    confirmedAt: json['confirmedAt'] as String?,
  );

  Map<String, Object?> toJson() => {
    'number': number,
    'name': name,
    'state': state,
    'confirmedAt': confirmedAt,
  };
}

final class ReadingDto {
  const ReadingDto({
    required this.timestamp,
    required this.vrms,
    required this.irms,
    required this.activePowerW,
    required this.totalWattHours,
  });

  final String timestamp;
  final double vrms;
  final double irms;
  final double activePowerW;
  final int totalWattHours;

  factory ReadingDto.fromJson(Map<String, Object?> json) => ReadingDto(
    timestamp: json['timestamp']! as String,
    vrms: (json['vrms']! as num).toDouble(),
    irms: (json['irms']! as num).toDouble(),
    activePowerW: (json['activePowerW']! as num).toDouble(),
    totalWattHours: (json['totalWattHours']! as num).toInt(),
  );

  Map<String, Object?> toJson() => {
    'timestamp': timestamp,
    'vrms': vrms,
    'irms': irms,
    'activePowerW': activePowerW,
    'totalWattHours': totalWattHours,
  };
}

final class BucketDto {
  const BucketDto({
    required this.start,
    required this.wattHours,
    required this.avgPowerW,
    required this.peakPowerW,
  });

  final String start;
  final int wattHours;
  final double avgPowerW;
  final double peakPowerW;

  factory BucketDto.fromJson(Map<String, Object?> json) => BucketDto(
    start: json['start']! as String,
    wattHours: (json['wattHours']! as num).toInt(),
    avgPowerW: (json['avgPowerW']! as num).toDouble(),
    peakPowerW: (json['peakPowerW']! as num).toDouble(),
  );

  Map<String, Object?> toJson() => {
    'start': start,
    'wattHours': wattHours,
    'avgPowerW': avgPowerW,
    'peakPowerW': peakPowerW,
  };
}

final class EventDto {
  const EventDto({
    required this.id,
    required this.outageStart,
    this.restored,
    required this.bufferedOnBoard,
    this.syncedAt,
  });

  final String id;
  final String outageStart;
  final String? restored;
  final bool bufferedOnBoard;
  final String? syncedAt;

  factory EventDto.fromJson(Map<String, Object?> json) => EventDto(
    id: json['id']! as String,
    outageStart: json['outageStart']! as String,
    restored: json['restored'] as String?,
    bufferedOnBoard: json['bufferedOnBoard']! as bool,
    syncedAt: json['syncedAt'] as String?,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'outageStart': outageStart,
    'restored': restored,
    'bufferedOnBoard': bufferedOnBoard,
    'syncedAt': syncedAt,
  };
}

final class ScheduleDto {
  const ScheduleDto({
    required this.id,
    required this.socket,
    required this.days,
    required this.onAt,
    required this.offAt,
    required this.enabled,
    this.confirmed,
  });

  final String id;
  final int socket;
  final List<String> days;
  final String onAt;
  final String offAt;
  final bool enabled;
  final bool? confirmed;

  factory ScheduleDto.fromJson(Map<String, Object?> json) => ScheduleDto(
    id: json['id']! as String,
    socket: (json['socket']! as num).toInt(),
    days: [for (final d in json['days']! as List<Object?>) d! as String],
    onAt: json['onAt']! as String,
    offAt: json['offAt']! as String,
    enabled: json['enabled']! as bool,
    confirmed: json['confirmed'] as bool?,
  );

  Map<String, Object?> toJson({bool includeConfirmed = true}) => {
    'id': id,
    'socket': socket,
    'days': days,
    'onAt': onAt,
    'offAt': offAt,
    'enabled': enabled,
    if (includeConfirmed && confirmed != null) 'confirmed': confirmed,
  };
}

final class CountdownDto {
  const CountdownDto({
    required this.socket,
    required this.target,
    required this.endsAt,
  });

  final int socket;
  final String target;
  final String endsAt;

  factory CountdownDto.fromJson(Map<String, Object?> json) => CountdownDto(
    socket: (json['socket']! as num).toInt(),
    target: json['target']! as String,
    endsAt: json['endsAt']! as String,
  );

  Map<String, Object?> toJson() => {
    'socket': socket,
    'target': target,
    'endsAt': endsAt,
  };
}

final class TariffBlockDto {
  const TariffBlockDto({this.upToWh, required this.rateMicroCedisPerKwh});

  final int? upToWh;
  final int rateMicroCedisPerKwh;

  factory TariffBlockDto.fromJson(Map<String, Object?> json) => TariffBlockDto(
    upToWh: (json['upToWh'] as num?)?.toInt(),
    rateMicroCedisPerKwh: (json['rateMicroCedisPerKwh']! as num).toInt(),
  );

  Map<String, Object?> toJson() => {
    'upToWh': upToWh,
    'rateMicroCedisPerKwh': rateMicroCedisPerKwh,
  };
}

final class TariffDto {
  const TariffDto({
    required this.name,
    required this.setAt,
    required this.blocks,
  });

  final String name;
  final String setAt;
  final List<TariffBlockDto> blocks;

  factory TariffDto.fromJson(Map<String, Object?> json) => TariffDto(
    name: json['name']! as String,
    setAt: json['setAt']! as String,
    blocks: [
      for (final b in json['blocks']! as List<Object?>)
        TariffBlockDto.fromJson(b! as Map<String, Object?>),
    ],
  );

  Map<String, Object?> toJson() => {
    'name': name,
    'setAt': setAt,
    'blocks': [for (final b in blocks) b.toJson()],
  };
}

final class CommandResultDto {
  const CommandResultDto({
    required this.id,
    required this.status,
    this.code,
    this.confirmedAt,
  });

  final String id;
  final String status;
  final String? code;
  final String? confirmedAt;

  factory CommandResultDto.fromJson(Map<String, Object?> json) =>
      CommandResultDto(
        id: json['id']! as String,
        status: json['status']! as String,
        code: json['code'] as String?,
        confirmedAt: json['confirmedAt'] as String?,
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'status': status,
    'code': code,
    'confirmedAt': confirmedAt,
  };
}
