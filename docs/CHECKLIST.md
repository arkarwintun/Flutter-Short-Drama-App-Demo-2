# Checklist

## Product

- [x] One series, trailer + 4 episodes
- [x] Trailer / EP1 / EP2 free; EP3 / EP4 locked by default
- [x] Distinct remote HTTPS media URLs
- [x] Episode selector shows selection + lock
- [x] Autoplay next when unlocked; unlock sheet when locked
- [x] Locked episodes skip media requests (`LOCKED_GATE`)
- [x] Per-episode purchase (buying 3 leaves 4 locked)
- [x] Access persists across restarts
- [x] HLS Episode 1 with low ≤350 kbps and high ≥1.2 Mbps
- [x] Auto-retry (3) + manual Retry
- [x] Session retire on switch/exit (`RETIRED`)

## Device evidence

Drop files under `docs/evidence/`:

- [x] Android playback screenshot / short clip
- [x] iOS playback screenshot / short clip
- [x] Network test 1 — cold start (recording + log)
- [x] Network test 2 — bandwidth drop (recording + proxy/log)
- [x] Network test 3 — loss/recovery (recording + log)
- [x] Device / OS / network tool notes filled in

## Capturing logs

1. Home ⋮ → **Reset cache & logs**
2. Run the scenario on Episode 1
3. Home ⋮ → **Copy playback log**
4. Paste into `docs/evidence/<scenario>.log`

Playback stats: chart icon in the player (or long-press the title).
