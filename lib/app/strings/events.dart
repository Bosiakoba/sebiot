/// Power events log strings.
abstract final class EventStrings {
  static const title = 'Power events';
  static const outage = 'Mains outage';
  static const outageOngoing = 'Mains outage (ongoing)';
  static const syncedLater = 'Synced later';
  static const syncedLaterTooltip =
      'The board stored this event while it was offline.';
  static String finished(String off, String restored, String duration) =>
      'Off $off · Restored $restored · $duration';
  static String ongoing(String off, String duration) =>
      'Off since $off · $duration so far';
  static const emptyTitle = 'No outages recorded';
  static const emptyBody =
      'When mains power is lost or restored, it appears here.';
  static const today = 'Today';
  static const yesterday = 'Yesterday';
  static const episodeDetailTitle = 'Outage details';
  static const startedAt = 'Mains lost';
  static const restoredAt = 'Mains restored';
  static const durationLabel = 'Duration';
  static const stillOngoing = 'Still ongoing';
  static const syncSource = 'Delivery';
  static const liveAlert = 'Live alert';
  static const bufferedDelivery = 'Buffered on board · synced later';
  static const checkPolicy = 'View restoration policy';
  static String recordedSummary(int total, int buffered) =>
      buffered > 0 ? '$total recorded · $buffered synced later' : '$total recorded';
}
