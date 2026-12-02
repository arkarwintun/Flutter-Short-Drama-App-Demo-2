# Short Drama App

Flutter short-drama player for Android and iOS (portrait only).

One series (`Midnight Orchard`): trailer + 4 episodes. Trailer / EP1 / EP2 are free; EP3 / EP4 start locked and unlock per episode via local prefs.

## Stack

- Flutter + Riverpod
- `video_player` (ExoPlayer on Android, AVPlayer on iOS)
- Feature folders under `lib/features/` — `catalog`, `entitlement`, `player`

Playback lifecycle lives in `PlaybackSession` (`lib/features/player/data/playback_session.dart`). Switching episodes or leaving the player retires the previous controller so it stops requesting media.

## Run

```bash
flutter pub get
flutter run -d android
flutter run -d ios
```

## Catalog

Bundled at `assets/catalog/series.json`.

| Item | Access | URL |
|---|---|---|
| Trailer | Free | https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4 |
| Episode 1 (HLS) | Free | https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8 |
| Episode 2 | Free | https://media.w3.org/2010/05/sintel/trailer.mp4 |
| Episode 3 | Locked | https://media.w3.org/2010/05/bunny/trailer.mp4 |
| Episode 4 | Locked | https://demo.unified-streaming.com/k8s/features/stable/video/tears-of-steel/tears-of-steel.ism/.m3u8 |

Episode 1’s HLS ladder includes ~246 kbps and ~2.15 Mbps variants (used for weak-network checks). The playlist is about 10 minutes 35 seconds (634 seconds), longer than the roughly 2 minutes in the brief. This Mux URL stays, because the ladder matches and the file is durable. Do not change it after the network recordings.

## Debug menu (home ⋮)

- **Reset cache & logs** — wipe temp cache + playback log before a network run
- **Clear media cache**
- **Copy playback log** — paste into `docs/evidence/`
- **Clear purchases** — put EP3/EP4 back to locked

In the player, open playback stats from the chart icon (or long-press the title).

## Quick unlock check

1. Home ⋮ → Clear purchases
2. Open EP3 → should stay locked (no media fetch; look for `LOCKED_GATE` in the log)
3. Finish EP2 → autoplay hits EP3 → unlock sheet
4. Unlock EP3 only → EP4 still locked
5. Kill app / reopen → EP3 still owned
6. Spam switch Trailer / EP1 / EP2, then pick EP4 → earlier sessions should log `RETIRED`

## Network scenarios

See [docs/NETWORK_TESTS.md](docs/NETWORK_TESTS.md). Checklist: [docs/CHECKLIST.md](docs/CHECKLIST.md).

Android log helper:

```bash
./scripts/capture_android_logs.sh
```

Drop recordings and logs under [docs/evidence/](docs/evidence/). Fill in [docs/evidence/DEVICE_NOTES.md](docs/evidence/DEVICE_NOTES.md).

More detail on structure and flow: [docs/PROJECT_GUIDE.md](docs/PROJECT_GUIDE.md).

## Tests

`test/` mirrors `lib/`. Robot technique only (shopping_customer style).

```text
lib/app                → test/app
lib/core               → test/core
lib/features/catalog   → test/features/catalog
lib/features/entitlement → test/features/entitlement
lib/features/player    → test/features/player
```

```bash
flutter test
flutter test integration_test/app_flow_test.dart -d <deviceId>
```

| Layer | Path |
|---|---|
| Robots | `test/robot.dart`, `test/features/*/\*_robot.dart` |
| Domain / data / presentation | under matching `test/features/...` |
| Integration | `integration_test/app_flow_test.dart` |
