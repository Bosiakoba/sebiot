import '../../domain/entities/live_event.dart';
import '../../domain/repositories/live_repository.dart';
import '../remote/live_channel.dart';

/// Production [LiveRepository] wrapping [LiveChannel].
final class LiveRepositoryImpl implements LiveRepository {
  LiveRepositoryImpl(this._channel);
  final LiveChannel _channel;

  @override
  Stream<LiveEvent> watch() => _channel.watch();
}
