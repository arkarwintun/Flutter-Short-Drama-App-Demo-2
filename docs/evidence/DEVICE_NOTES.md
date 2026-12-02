# Device / network notes

## Devices

### Android
- Model: 24115RA8EC (physical) — earlier UI check
- OS: Android 16 (API 36)
- Build: debug (`com.orchard.orchard`)
- Basic playback capture: `android_basic_playback.png`
- Capture device: Android emulator Medium Phone, `sdk gphone16k arm64`, Android 17 (API 37)
- Evidence: Episode 1 remote HLS, `FIRST_FRAME` ttff about 1.4s, Big Buck Bunny frame visible, EP 1 selected

### iOS
- Model / Simulator: iPhone 17 Pro
- OS: iOS 26.0 Simulator
- Basic playback capture: `ios_basic_playback.png`
- Evidence: Episode 1 remote HLS, `FIRST_FRAME` ttff about 0.6s, Big Buck Bunny frame visible, EP 1 selected

### Network runs (physical)
- Model: Xiaomi M2010J19SG
- OS: Android 12 (API 31)
- Serial: 28953e61220 (adb)
- Build on device: debug `com.orchard.orchard`
- Network tool: Reqable VPN (`NetBare`) to the Mac at `192.168.111.153:9000`. Desktop rule name Test, host `*`, mode 3G.
- Weak profile used: Reqable 3G preset. Downlink up to 330 kbps, uplink up to 780 kbps, latency 400 ms, packet loss 0%. This is the preset that was enabled. It is not a custom 600 kbps / 150 ms rule.
- How verified: player log shows `ConnectivityResult.vpn` together with wifi while Episode 1 plays. The phone status bar shows the VPN icon in `01_cold_start.mp4`.

## Test 1 — Cold start
- When: 2026-12-02 23:47–23:48 local (UTC+7)
- Home ⋮ → Reset cache & logs, then Episode 1 (`deletedFiles=3`)
- Session: `dc4f17c1-9712-4a40-952d-faa019879551`
- TTFF: 2.780s (`FIRST_FRAME` at 23:47:37)
- 30s playhead: position `0:00:30.035`, `stallCount=0`, `totalStall=0`, elapsed from first frame `30.224s` (`PLAYHEAD_30S` at 23:48:07)
- Files: `01_cold_start.mp4` (120s, 720x1280) + `01_cold_start.log`

## Test 2 — Bandwidth drop
- When: 2026-12-03 01:21–01:24 local (UTC+7)
- Tool for this run: gnirehtet USB reverse tether through the Mac, with a switchable cap in front of the relay. Reqable Enhanced Mode was unavailable, so the Reqable 3G rule never reached the player. The cap used here is 45000 bytes/s toward the phone (about 360 kbps). Measured delivery while limited was about 40.9 KB/s.
- Home ⋮ → Reset cache & logs, then Episode 1 (`deletedFiles=3`)
- Session: `8a17e190-630c-4840-88a0-20783892c9ab`
- Open link: `TRACK` 1280x720 bitrate 2149280 (720p) at 01:22:01, position 0:00:00. Then 1920x1080 bitrate 6221600 (1080p) at 01:22:22, position 0:00:20.462.
- Cap applied at 01:22:02, while that session was still playing.
- Playhead was then moved past the buffer filled on the open link. At 01:22:52 the player selected 320x184 bitrate 246440 (184p) at position 0:03:40.696.
- Playback continued on that low rendition. Screen frames at 01:23 and 01:24 show later scenes, with the VPN icon still up. No stall was logged after the switch.
- Recording: the phone encoder returned err=-12, so `02_bandwidth_drop.mp4` is the screen captured about twice a second and assembled into a 128s clip. The matching player log is `02_bandwidth_drop.log`.

## Test 3 — Loss / recovery
- When: 2026-12-03 00:04–00:06 local (UTC+7)
- Airplane at 00:05:08 while Episode 1 was playing. Wifi dropped. The VPN interface stayed up, so connectivity stayed `online=true` with `vpn` only.
- Buffer ran out at playhead `0:00:38.353`. Three auto retries failed with ExoPlayer source errors. The Retry button appeared.
- Wifi + VPN restored at 00:06:03. Retry tapped at 00:06:15.
- `RESUME_FRAME` at 00:06:17, `resumeLatency=2.434s` from the tap, position `0:00:38.353` (same frame as the stall).
- One stall logged at that position right after the seek.
- Files: `03_network_loss_recovery.mp4` + `03_network_loss_recovery.log`
