import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../data/fake/fake_backend.dart';
import '../data/prod_stack.dart';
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

/// Composition root for prod: Firebase Authentication + Cloudflare Workers/D1
/// REST API + Cloudflare Durable Objects WebSocket Secure live channel.
List<Override> prodOverrides({
  String apiBaseUrl = const String.fromEnvironment('API_BASE_URL'),
  String wsUrl = const String.fromEnvironment('WS_URL'),
  String firebaseApiKey = const String.fromEnvironment('FIREBASE_API_KEY'),
}) {
  if (!apiBaseUrl.startsWith('https://') || !wsUrl.startsWith('wss://')) {
    throw StateError(
      'API_BASE_URL must start with https:// and WS_URL with wss://.',
    );
  }
  if (firebaseApiKey.isEmpty) {
    throw StateError(
      'FIREBASE_API_KEY must be provided via --dart-define for prod.',
    );
  }

  final stack = ProdDataStack.create(
    apiBaseUrl: apiBaseUrl,
    wsUrl: wsUrl,
    firebaseApiKey: firebaseApiKey,
  );

  return [
    authRepositoryProvider.overrideWithValue(stack.auth),
    boardRepositoryProvider.overrideWithValue(stack.board),
    commandRepositoryProvider.overrideWithValue(stack.command),
    readingRepositoryProvider.overrideWithValue(stack.reading),
    eventRepositoryProvider.overrideWithValue(stack.event),
    scheduleRepositoryProvider.overrideWithValue(stack.schedule),
    settingsRepositoryProvider.overrideWithValue(stack.settings),
    liveRepositoryProvider.overrideWithValue(stack.live),
    pushRepositoryProvider.overrideWithValue(stack.push),
    idGeneratorProvider.overrideWithValue(UuidIdGenerator()),
    isDemoProvider.overrideWithValue(false),
  ];
}

/// No retries: a failed load shows its error and a "Try again" button.
Duration? noRetry(int retryCount, Object error) => null;

/// Builds the scope used by both entry points.
ProviderScope buildScope({
  required List<Override> overrides,
  required Widget child,
}) => ProviderScope(overrides: overrides, retry: noRetry, child: child);
