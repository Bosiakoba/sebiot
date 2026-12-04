# Smart Extension Board (`sebiot`)

Companion Flutter app for the four-socket IoT Smart Extension Board (UMaT final-year BSc Computer Science & Engineering project). Built against `../Master Prompt Smart Extension Board App (Flutter).md`.

## Run

### Development flavour (in-memory hardware simulator)
```bash
flutter pub get
flutter run                      # lib/main.dart -> lib/main_dev.dart
flutter run -t lib/main_dev.dart # explicit
```
- Sign in with any email and password `demo1234`, or create a new account directly on the Sign in screen.
- Pair with any 6–12 letters or digits (`UNKNOWN0` simulates an unrecognised code).
- **Simulator panel:** More → Simulator (or Settings → About) to trigger slow/timed-out acks, rejections, board offline, service unreachable, mains outages, buffered events, session expiry, and empty states.

### Production flavour (Firebase Auth + Cloudflare Workers / D1 / Durable Objects)
```bash
flutter run -t lib/main_prod.dart \
  --dart-define=API_BASE_URL=https://<your-worker>.workers.dev/v1 \
  --dart-define=WS_URL=wss://<your-worker>.workers.dev/v1/live \
  --dart-define=FIREBASE_API_KEY=<your-firebase-web-api-key>
```
- Authentication uses **Firebase Authentication** (Sign up, Sign in, Password reset, silent token refresh) stored exclusively in platform secure storage (`flutter_secure_storage`).
- Every API and WebSocket call attaches `Authorization: Bearer <firebase_id_token>` verified by the Cloudflare Worker against Google's JWKS and scoped to `owner_uid`.
- Real-time relay confirmations, telemetry readings, and outage alerts stream over `wss://<host>/v1/live` backed by a per-board Cloudflare Durable Object (`BoardHub`), with automatic exponential-backoff reconnection and 1 s polling fallback for command acknowledgements.

## Architecture & Invariants
- Clean 4-layer architecture (`presentation` → `application` → `domain` ← `data`) enforced by `test/architecture_test.dart` (`AR-01` to `AR-04`).
- Pure Dart domain layer (`lib/domain`) with integer watt-hours (`WattHours`) and integer micro-cedis (`MicroCedis`) — zero floating-point money math.
- Confirmed-only switching state machine (no optimistic relay toggles) and whole-board electrical readings only.

## Verification
```bash
flutter analyze
flutter test
```
