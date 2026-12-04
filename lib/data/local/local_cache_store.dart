import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../core/clock.dart';
import '../../core/constants.dart';
import '../../domain/entities/power_event.dart';
import '../../domain/services/event_merger.dart';
import '../dto/dtos.dart';
import '../mappers/dto_mappers.dart';

/// Cached JSON entry with its UTC save timestamp.
final class CachedEntry {
  const CachedEntry({required this.json, required this.savedAtUtc});
  final Object? json;
  final DateTime savedAtUtc;
}

/// Local offline cache for non-secret board data (never stores tokens,
/// passwords, or Wi-Fi credentials). Wiped completely on sign-out.
final class LocalCacheStore {
  LocalCacheStore({
    this.clock = const SystemClock(),
    Future<File> Function()? fileResolver,
    this.persistent = true,
  }) : _fileResolver = fileResolver ?? _defaultFile;

  final Clock clock;
  final Future<File> Function() _fileResolver;
  final bool persistent;
  final EventMerger _merger = const EventMerger();

  bool _loaded = false;
  final Map<String, CachedEntry> _kv = {};
  List<PowerEvent> _events = const [];

  static Future<File> _defaultFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}${Platform.pathSeparator}sebiot_cache_v1.json');
  }

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    if (!persistent) return;
    try {
      final f = await _fileResolver();
      if (!await f.exists()) return;
      final decoded = jsonDecode(await f.readAsString());
      if (decoded is! Map<String, Object?>) return;
      final kvRaw = decoded['kv'];
      if (kvRaw is Map<String, Object?>) {
        kvRaw.forEach((k, v) {
          if (v is Map<String, Object?>) {
            final saved = DateTime.tryParse(v['savedAtUtc'] as String? ?? '');
            if (saved != null) {
              _kv[k] = CachedEntry(json: v['json'], savedAtUtc: saved.toUtc());
            }
          }
        });
      }
      final eventsRaw = decoded['events'];
      if (eventsRaw is List<Object?>) {
        _events = [
          for (final item in eventsRaw)
            if (item is Map<String, Object?>)
              DtoMappers.eventFromDto(EventDto.fromJson(item)),
        ];
      }
    } catch (_) {
      // Corrupted cache is treated as empty; network refresh repopulates it.
    }
  }

  Future<void> _flush() async {
    if (!persistent) return;
    try {
      final f = await _fileResolver();
      final payload = {
        'kv': {
          for (final e in _kv.entries)
            e.key: {
              'savedAtUtc': e.value.savedAtUtc.toUtc().toIso8601String(),
              'json': e.value.json,
            },
        },
        'events': [for (final e in _events) DtoMappers.eventToDto(e).toJson()],
      };
      await f.writeAsString(jsonEncode(payload), flush: true);
    } catch (_) {
      // Cache write errors never crash the user flow.
    }
  }

  Future<void> putJson(String key, Object? json) async {
    await _ensureLoaded();
    _kv[key] = CachedEntry(json: json, savedAtUtc: clock.nowUtc());
    await _flush();
  }

  Future<CachedEntry?> getJson(String key) async {
    await _ensureLoaded();
    return _kv[key];
  }

  Future<List<PowerEvent>> mergeEvents(List<PowerEvent> incoming) async {
    await _ensureLoaded();
    _events = _merger.merge(_events, incoming, limit: kEventsCached);
    await _flush();
    return _events;
  }

  Future<List<PowerEvent>> listEvents({
    DateTime? sinceUtc,
    int limit = kEventsShown,
  }) async {
    await _ensureLoaded();
    return _events
        .where((e) => sinceUtc == null || !e.outageStartUtc.isBefore(sinceUtc))
        .take(limit)
        .toList();
  }

  Future<void> clear() async {
    _loaded = true;
    _kv.clear();
    _events = const [];
    if (!persistent) return;
    try {
      final f = await _fileResolver();
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
