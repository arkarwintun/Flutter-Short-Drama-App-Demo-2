# Short Drama App — notes

Portrait short-drama sample for Android + iOS. Covers catalog, lock/unlock, HLS playback, and session cleanup under flaky networks.

## Scope

| Area | What it covers |
|---|---|
| Weak-network playback | Cold start, bandwidth drop, loss/recovery on a real device with logs/recordings |
| Cross-platform playback | Remote streams on Android & iOS; retire session on switch/exit |
| Viewing + unlock | Catalog, lock gate, autoplay, local purchase, persistence |
| Code hygiene | Runnable URLs, README, tests |

### Behavior

1. One series, one trailer, four episodes
2. Trailer + EP1 + EP2 free; EP3 + EP4 locked
3. Distinct HTTPS URLs per item
4. Episode selector shows selection + lock
5. Autoplay next when unlocked; unlock sheet when locked
6. Locked items never start a media session
7. Unlock is per-episode (buy EP3 → EP4 still locked)
8. Unlocks survive app restart (`shared_preferences`)
9. EP1 is HLS with low ≤350 kbps and high ≥1.2 Mbps
10. Auto-retry capped at 3, plus a manual Retry button
11. Retiring a session stops prior media requests / callbacks

## Status

Done in code:

- App label: Short Drama App
- Home + player UI, lock overlay, unlock sheet
- Series: Midnight Orchard
- Riverpod + feature folders (`catalog` / `entitlement` / `player`)
- `video_player` (ExoPlayer / AVPlayer)
- Bundled catalog JSON, optional remote URL hook
- Playback session start / retire / ignore-after-retire
- Network wait, auto-retry, manual retry
- Playback log file + copy to clipboard
- Cache reset / clear purchases from home menu
- Playback stats (TTFF, stalls, retries, HLS ladder)
- Unit / widget / integration tests

Still on you for a full network package:

1. Charles / Proxyman / similar throttle (~600 kbps down, +150 ms)
2. `./scripts/capture_android_logs.sh` (or Xcode console)
3. Home ⋮ → Reset cache & logs
4. Screen-record EP1 for cold start / bandwidth drop / loss+recovery
5. Copy playback log into `docs/evidence/`
6. Update `docs/evidence/DEVICE_NOTES.md`

Details in [NETWORK_TESTS.md](NETWORK_TESTS.md).

```bash
flutter pub get
flutter analyze
flutter test
flutter test integration_test/app_flow_test.dart -d <deviceId>
flutter run -d <android-or-ios>
```

## App flow

```text
Launch
  └─ Home
       ├─ Play Trailer ──► Player
       ├─ Episode 1 ─────► Player (HLS)
       ├─ Episode list
       │    ├─ Free ─────► start PlaybackSession
       │    └─ Locked ───► lock UI only (no media request)
       │                      └─ Unlock sheet → purchase → play
       └─ ⋮ menu
            ├─ Reset cache & logs
            ├─ Clear media cache
            ├─ Copy playback log
            └─ Clear purchases
```

```text
Select episode
  ├─ Retire previous session (dispose controller)
  ├─ Locked → LOCKED_GATE log, no open()
  └─ Unlocked → new PlaybackSession
        ├─ FIRST_FRAME / TTFF
        ├─ stalls / retries
        ├─ COMPLETED → next episode or unlock sheet
        └─ dispose/switch → RETIRED
```

## Using it

1. Open the app, play trailer or EP1
2. Switch episodes from the bottom chips
3. Hit EP3/EP4 → unlock → watch
4. Force-quit and reopen — owned eps stay unlocked

Reset locks: Home ⋮ → Clear purchases  
Stats: chart icon in player (or long-press title)  
Network prep: Home ⋮ → Reset cache & logs → open EP1  
Logs: Home ⋮ → Copy playback log

## Layout

```text
lib/                              test/ (mirrors lib)
├── main.dart                     ├── robot.dart / mocks.dart / helpers/
├── app/app.dart                  ├── app/app_test.dart
├── core/                         ├── core/utils/...
└── features/                     └── features/
    ├── catalog/                      ├── catalog/ (+ catalog_robot.dart)
    ├── entitlement/                  ├── entitlement/ (+ entitlement_robot.dart)
    └── player/                       └── player/ (+ player_robot.dart)
```

| Concern | Provider / class |
|---|---|
| Series JSON | `seriesCatalogProvider` |
| Purchases | `entitlementControllerProvider` |
| Player + session | `playerControllerProvider(initialId)` |
| Playback log | `EvidenceLog` |

Purchase model is per-episode only (no subscription bundle).

## Tests

`test/` mirrors `lib/` folders. Robot technique only (shopping_customer):

- Facade: `test/robot.dart`
- Feature robots: `test/features/{catalog,entitlement,player}/*_robot.dart`
- Mocks: `test/mocks.dart` (`mocktail`)
- Domain / data / presentation tests live beside the matching lib layer
- Widget + integration flows go through robots (`r.catalog` / `r.entitlement` / `r.player`)

```bash
flutter test
flutter test test/features
flutter test integration_test/app_flow_test.dart -d <deviceId>
```

Integration needs a phone/emulator (no macOS desktop target in this project).

## Media

| Item | Access | Type | Source |
|---|---|---|---|
| Trailer | Free | MP4 | flutter.github.io butterfly |
| EP1 | Free | HLS | mux x36xhzz |
| EP2 | Free | MP4 | w3 sintel trailer |
| EP3 | Locked | MP4 | w3 bunny trailer |
| EP4 | Locked | HLS | unified-streaming tears-of-steel |

EP1 low ~246 kbps, high ~2.15 Mbps.
