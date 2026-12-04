# Smart Extension Board

Companion app for the four-socket IoT smart extension board (UMaT final-year
project). Built from `../Master Prompt Smart Extension Board App (Flutter).md`.

## Run

```bash
flutter pub get
flutter run                      # dev flavour: lib/main.dart -> main_dev.dart
flutter run -t lib/main_dev.dart # same, explicit
```

The dev flavour runs entirely on an in-memory simulator (`lib/data/fake`).
Every screen shows a **Demo data** tag while it is active.

- Sign in with any email and the password `demo1234`.
- Pair with any 6–12 letters or digits (`UNKNOWN0` is treated as unknown).
- **Simulator panel:** More → Settings and policy → long-press the version
  text. It holds every scenario in master prompt 11.6: slow / timed-out
  acknowledgements, reject next command, board offline, service unreachable,
  start outage / restore mains, buffered events, expire session, reset to empty.

`lib/main_prod.dart` refuses to start: the real data layer (WP 10 — dio
client, token interceptor, WebSocket live channel, drift cache, secure
storage, FCM push) is not built yet. Swapping it in means implementing the
interfaces in `lib/domain/repositories` and returning them from
`prodOverrides()` in `lib/app/bootstrap.dart`; no screen changes.

## Test

```bash
flutter test          # or: bash tool/ci.sh
```

Test names start with the IDs from master prompt section 13 (U-, A-, W-, I-,
AR-). The flows in `test/flows` drive the whole app on the simulator at
360 × 800 dp, including a sweep of every screen at 130 % text in light and
dark (W-07).

## Layout

```
lib/core          Result, Failure, clock, constants, time and number formats, logger
lib/domain        entities, value objects, services, repository interfaces, use cases (pure Dart)
lib/data          fake backend + simulator (real data layer: WP 10, not built)
lib/app           theme tokens, strings, router, bootstrap
lib/features      one folder per screen: application/ (Riverpod) and presentation/
```

## Dependencies

| Package | Purpose |
| --- | --- |
| material_ui | Material widgets (Flutter 3.50 moved Material out of the SDK) |
| flutter_riverpod | State and dependency injection |
| go_router | Navigation and the sign-in redirect |
| equatable, meta | Value equality in the domain |
| intl | Number grouping (en_GB) |
| fl_chart | History bar charts |
| uuid | Command and schedule ids |
| mocktail, fake_async (dev) | Tests |

Inter is bundled under `assets/fonts` (SIL Open Font Licence).

Built with Flutter 3.50.0 / Dart 3.14.0.
