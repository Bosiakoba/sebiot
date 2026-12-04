/// Named constants. Several are open decisions (master prompt section 16);
/// keep each in this one place so it can be tuned.
library;

/// How long the app waits for the board to acknowledge a command.
const kCommandTimeout = Duration(seconds: 10);

/// Data older than this is no longer "live".
const kStaleAfter = Duration(seconds: 30);

/// Data older than this means the board is offline.
const kOfflineAfter = Duration(minutes: 2);

/// How often board status is recomputed without new events.
const kStatusRecomputeEvery = Duration(seconds: 5);

/// How often an age label refreshes its text.
const kAgeLabelRefreshEvery = Duration(seconds: 15);

/// How often an ongoing outage's duration refreshes.
const kOngoingDurationRefreshEvery = Duration(minutes: 1);

/// Countdown timers tick once a second from the local clock.
const kCountdownTick = Duration(seconds: 1);

/// Africa/Accra is UTC+0 with no daylight saving.
const kDisplayOffset = Duration.zero;

const kMaxSchedulesPerSocket = 8;
const kSocketNameMinLength = 1;
const kSocketNameMaxLength = 24;
const kTariffNameMinLength = 1;
const kTariffNameMaxLength = 40;
const kMaxTariffBlocks = 6;
const kEventsShown = 100;
const kEventsCached = 500;
const kPairingCodeMinLength = 6;
const kPairingCodeMaxLength = 12;

/// Decimal places accepted when parsing money rates (micro-cedis).
const kRateDecimals = 6;

/// Decimal places accepted when parsing kWh limits (watt-hours).
const kKwhDecimals = 3;

/// Rate units: 1 GH₵ = 1,000,000 micro-cedis.
const kMicroCedisPerCedi = 1000000;

/// Default tariff name in the editor.
const kDefaultTariffName = 'Residential';

/// HTTP timeouts (master prompt 11.4).
const kHttpConnectTimeout = Duration(seconds: 10);
const kHttpReceiveTimeout = Duration(seconds: 15);

/// GET retry backoff delays on transient network errors (POST never retries).
const kGetRetryDelays = [Duration(milliseconds: 500), Duration(seconds: 1)];

/// Polling cadence for command results when the WebSocket is disconnected.
const kCommandPollInterval = Duration(seconds: 1);

/// Exponential backoff sequence (in seconds) for WebSocket reconnection (11.3).
const kLiveBackoffSeconds = [1, 2, 4, 8, 16, 30];

/// Random jitter fraction (+/- 20%) applied to WebSocket reconnect delays.
const kLiveJitterFraction = 0.2;

/// Connection duration required before resetting WebSocket backoff to 1 s.
const kLiveStableResetAfter = Duration(seconds: 10);
