import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../data/fake/fake_backend.dart';
import '../data/uuid_id_generator.dart';
import '../features/shared/providers.dart';

/// Composition root for the dev flavour: every repository comes from one
/// in-memory [FakeBackend].
List<Override> devOverrides(FakeBackend backend) => [
  authRepositoryProvider.overrideWithValue(FakeAuthRepository(backend)),
  boardRepositoryProvider.overrideWithValue(FakeBoardRepository(backend)),
  commandRepositoryProvider.overrideWithValue(FakeCommandRepository(backend)),
  readingRepositoryProvider.overrideWithValue(FakeReadingRepository(backend)),
  eventRepositoryProvider.overrideWithValue(FakeEventRepository(backend)),
  scheduleRepositoryProvider.overrideWithValue(FakeScheduleRepository(backend)),
  settingsRepositoryProvider.overrideWithValue(FakeSettingsRepository(backend)),
  liveRepositoryProvider.overrideWithValue(FakeLiveRepository(backend)),
  pushRepositoryProvider.overrideWithValue(FakePushRepository(backend)),
  idGeneratorProvider.overrideWithValue(UuidIdGenerator()),
  simulatorControlsProvider.overrideWithValue(backend),
  isDemoProvider.overrideWithValue(true),
];

/// Composition root for prod. The real data layer (master prompt WP 10:
/// dio client, live channel, drift cache, secure storage, push) is not
/// built yet, so prod refuses to start rather than run on demo data.
List<Override> prodOverrides() {
  const api = String.fromEnvironment('API_BASE_URL');
  const ws = String.fromEnvironment('WS_URL');
  if (!api.startsWith('https://') || !ws.startsWith('wss://')) {
    throw StateError(
      'API_BASE_URL must start with https:// and WS_URL with wss://.',
    );
  }
  throw UnimplementedError(
    'The real data layer (WP 10) is not built yet. Run the dev flavour.',
  );
}

/// No retries: a failed load shows its error and a "Try again" button.
Duration? noRetry(int retryCount, Object error) => null;

/// Builds the scope used by both entry points.
ProviderScope buildScope({
  required List<Override> overrides,
  required Widget child,
}) => ProviderScope(overrides: overrides, retry: noRetry, child: child);
