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
