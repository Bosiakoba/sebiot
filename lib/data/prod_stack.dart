import 'package:dio/dio.dart';

import '../core/constants.dart';
import '../domain/repositories/auth_repository.dart';
import '../domain/repositories/board_repository.dart';
import '../domain/repositories/command_repository.dart';
import '../domain/repositories/event_repository.dart';
import '../domain/repositories/live_repository.dart';
import '../domain/repositories/push_repository.dart';
import '../domain/repositories/reading_repository.dart';
import '../domain/repositories/schedule_repository.dart';
import '../domain/repositories/settings_repository.dart';
import 'local/local_cache_store.dart';
import 'local/secure_token_store.dart';
import 'remote/api_client.dart';
import 'remote/firebase_auth_client.dart';
import 'remote/live_channel.dart';
import 'remote/token_interceptor.dart';
import 'repositories/auth_repository_impl.dart';
import 'repositories/board_repository_impl.dart';
import 'repositories/command_repository_impl.dart';
import 'repositories/event_repository_impl.dart';
import 'repositories/live_repository_impl.dart';
import 'repositories/push_repository_impl.dart';
import 'repositories/reading_repository_impl.dart';
import 'repositories/schedule_repository_impl.dart';
import 'repositories/settings_repository_impl.dart';

/// Assembled production repository suite (Firebase Auth + Cloudflare Workers/D1
/// + Durable Objects WSS). Keeps `dio` and `flutter_secure_storage` strictly
/// inside `lib/data` (AR-04).
final class ProdDataStack {
  const ProdDataStack({
    required this.auth,
    required this.board,
    required this.command,
    required this.reading,
    required this.event,
    required this.schedule,
    required this.settings,
    required this.live,
    required this.push,
  });

  final AuthRepository auth;
  final BoardRepository board;
  final CommandRepository command;
  final ReadingRepository reading;
  final EventRepository event;
  final ScheduleRepository schedule;
  final SettingsRepository settings;
  final LiveRepository live;
  final PushRepository push;

  factory ProdDataStack.create({
    required String apiBaseUrl,
    required String wsUrl,
    required String firebaseApiKey,
  }) {
    final tokenStore = FlutterSecureTokenStore();
    final cacheStore = LocalCacheStore();
    final firebaseAuth = FirebaseAuthClient(apiKey: firebaseApiKey);
    final authRepo = AuthRepositoryImpl(
      firebase: firebaseAuth,
      tokenStore: tokenStore,
      cacheStore: cacheStore,
    );

    final baseOptions = BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: kHttpConnectTimeout,
      receiveTimeout: kHttpReceiveTimeout,
      headers: const {'Content-Type': 'application/json'},
    );
    final retryDio = Dio(baseOptions);
    final apiDio = Dio(baseOptions)
      ..interceptors.add(
        TokenInterceptor(
          tokenStore: tokenStore,
          retryDio: retryDio,
          refreshAccessToken: authRepo.refreshAccessToken,
          onSessionExpired: authRepo.forceSessionExpired,
        ),
      );
    final apiClient = ApiClient(apiDio);

    final liveChannel = LiveChannel(
      wsUri: Uri.parse(wsUrl),
      getAccessToken: () async => (await tokenStore.read())?.accessToken,
      refreshAccessToken: authRepo.refreshAccessToken,
      onSessionExpired: authRepo.forceSessionExpired,
    );

    return ProdDataStack(
      auth: authRepo,
      board: BoardRepositoryImpl(apiClient, cacheStore),
      command: CommandRepositoryImpl(
        api: apiClient,
        commandResults: liveChannel.commandResults,
        isLiveConnected: () => liveChannel.isConnected,
      ),
      reading: ReadingRepositoryImpl(apiClient, cacheStore),
      event: EventRepositoryImpl(apiClient, cacheStore),
      schedule: ScheduleRepositoryImpl(apiClient, cacheStore),
      settings: SettingsRepositoryImpl(apiClient, cacheStore),
      live: LiveRepositoryImpl(liveChannel),
      push: PushRepositoryImpl(apiClient, cacheStore),
    );
  }
}
