# Network tests

Run all three on **Episode 1**:

`https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8`

## HLS ladder

| Name | Bandwidth | Path hint |
|---|---|---|
| 240p (low) | **246 kbps** (≤350) | `url_2/..._ld_7` |
| 380p | 461 kbps | `url_4/...` |
| 480p | 836 kbps | `url_6/...` |
| 720p (high) | **2149 kbps** (≥1200) | `url_0/...` |
| 1080p | 6222 kbps | `url_8/...` |

Segments are ~10s.

## Weak profile

- ~600 kbps down
- ~150 ms extra latency
- Charles Throttle, Proxyman, Android Studio Network Profiler, or iOS Network Link Conditioner

Make sure the throttle hits `.m3u8` / `.ts` traffic, not just the Flutter UI.

## Before each run

1. Home ⋮ → **Reset cache & logs**
2. Optional: clear app storage / reinstall so ExoPlayer/AVPlayer cache is empty
3. Start screen recording + proxy
4. Android: `./scripts/capture_android_logs.sh`  
   iOS: filter console for `PlaybackSession|Network|NetworkTest`

## 1) Cold start on weak link

1. Apply weak profile **before** opening EP1
2. Open EP1
3. Capture TTFF from `FIRST_FRAME ... ttff=`, 30s mark from `PLAYHEAD_30S`, stall stats from log / Playback stats
4. Save as `docs/evidence/01_cold_start.*`

## 2) Bandwidth drop

1. Start on a normal network
2. Confirm high ladder fetches (`url_0` / `url_8` or ≥1.2 Mbps)
3. While segments are still downloading, switch to weak
4. Confirm low ladder (`url_2` / ~246 kbps) while playhead advances
5. Save as `docs/evidence/02_bandwidth_drop.*`

## 3) Loss + recovery

1. Start weak on EP1
2. Cut network (airplane) while upcoming segments are uncached
3. Wait for stall / waiting / Retry UI
4. Restore the same weak profile
5. Auto-resume, or tap Retry after auto attempts finish
6. Resume should land near the stall (± ~1 segment)
7. Check `NETWORK_RESTORED` → `RESUME_FRAME` / `FIRST_FRAME`
8. Save as `docs/evidence/03_network_loss_recovery.*`

## Session cleanup smoke

1. Rapidly switch Trailer ↔ EP1 ↔ EP2
2. Select EP3/EP4 → `LOCKED_GATE`, no media open
3. Play a free ep → leave player → open another
4. Prior sessions should log `RETIRED ... media_requests_stopped=true`
