import 'package:equatable/equatable.dart';

import '../../core/constants.dart';
import '../entities/board.dart';

/// How fresh the board data is.
enum LinkState {
  /// No board is paired.
  notPaired,

  /// Fresh data over a live link.
  live,

  /// Last-known data, still recent.
  stale,

  /// The board is unreachable.
  offline,
}

/// Whether mains power is present at the board.
enum MainsState {
  /// 230 V present.
  present,

  /// Mains off.
  absent,

  /// Not known.
  unknown,
}

/// The two facts every screen shows about the board.
final class BoardStatus extends Equatable {
  /// Creates a status.
  const BoardStatus({
    required this.link,
    required this.mains,
    required this.serviceReachable,
    required this.dataAge,
  });

  /// Freshness of the data.
  final LinkState link;

  /// Mains presence.
  final MainsState mains;

  /// False when the app cannot reach the backend at all.
  final bool serviceReachable;

  /// Now minus the board's last-seen time.
  final Duration? dataAge;

  /// True only when the data is live.
  bool get isLive => link == LinkState.live;

  @override
  List<Object?> get props => [link, mains, serviceReachable, dataAge];
}

/// Turns what the app knows into a [BoardStatus]. Pure.
final class BoardStatusResolver {
  /// Creates the resolver with tunable limits.
  const BoardStatusResolver({
    this.staleAfter = kStaleAfter,
    this.offlineAfter = kOfflineAfter,
  });

  /// Age beyond which data is no longer live.
  final Duration staleAfter;

  /// Age beyond which the board counts as offline.
  final Duration offlineAfter;

  /// Resolves the status.
  BoardStatus resolve({
    required Board? board,
    required bool liveConnected,
    required DateTime nowUtc,
  }) {
    if (board == null) {
      return BoardStatus(
        link: LinkState.notPaired,
        mains: MainsState.unknown,
        serviceReachable: liveConnected,
        dataAge: null,
      );
    }
    final lastSeen = board.lastSeenUtc;
    final age = lastSeen == null ? null : nowUtc.difference(lastSeen);
    final LinkState link;
    if (age == null) {
      link = LinkState.offline;
    } else if (board.isReachable && liveConnected && age <= staleAfter) {
      link = LinkState.live;
    } else if (age <= offlineAfter) {
      link = LinkState.stale;
    } else {
      link = LinkState.offline;
    }
    final mains = switch (board.mainsPresent) {
      true => MainsState.present,
      false => MainsState.absent,
      null => MainsState.unknown,
    };
    return BoardStatus(
      link: link,
      mains: mains,
      serviceReachable: liveConnected,
      dataAge: age,
    );
  }
}
