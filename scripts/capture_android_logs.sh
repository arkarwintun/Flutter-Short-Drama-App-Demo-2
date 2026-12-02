#!/usr/bin/env bash
set -euo pipefail

OUT_DIR="${1:-docs/evidence}"
mkdir -p "$OUT_DIR"
STAMP="$(date +%Y%m%d_%H%M%S)"
OUT_FILE="$OUT_DIR/android_logcat_${STAMP}.log"

echo "Capturing logcat to $OUT_FILE"
echo "Filter: PlaybackSession|Network|NetworkTest|ShortDrama|flutter"
echo "Press Ctrl+C to stop."

adb logcat -c
adb logcat -v time \
  | grep --line-buffered -E 'PlaybackSession|NetworkTest|\[Network\]|ShortDrama|flutter' \
  | tee "$OUT_FILE"
