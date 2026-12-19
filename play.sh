#!/usr/bin/env bash
# muse-minecraft player — launch Minecraft 1.8.9 offline (musethebot)
# on a virtual display and record it.
#
#   bash play.sh                      # record 2 minutes
#   RECORD_SECONDS=600 bash play.sh   # record 10 minutes
#   RECORD=0 bash play.sh             # no recording, just play
set -euo pipefail

cd "$(dirname "$0")"
DISPLAY_NUM="${DISPLAY_NUM:-99}"
export DISPLAY=":${DISPLAY_NUM}"
RECORD="${RECORD:-1}"
RECORD_SECONDS="${RECORD_SECONDS:-120}"
RECORD_FPS="${RECORD_FPS:-12}"
POLYMC_APPIMAGE="$PWD/polymc/PolyMC-Linux-x86_64-8.1.AppImage"

if [ ! -f "$POLYMC_APPIMAGE" ]; then
  echo "PolyMC not found — run: bash install.sh" >&2
  exit 1
fi

# Start virtual display if needed
if [ ! -e "/tmp/.X11-unix/X${DISPLAY_NUM}" ]; then
  echo "==> Starting Xvfb on :${DISPLAY_NUM} (1280x720)"
  Xvfb ":${DISPLAY_NUM}" -screen 0 1280x720x24 >/tmp/xvfb-muse-minecraft.log 2>&1 &
  sleep 2
fi
# Window manager if available (helps PolyMC/Minecraft windows behave)
command -v kwin_x11 >/dev/null 2>&1 && (kwin_x11 >/tmp/kwin-muse-minecraft.log 2>&1 &) || true

echo "==> Launching Minecraft 1.8.9 via PolyMC (offline: musethebot)"
# --appimage-extract-and-run: Codespaces has no FUSE
"$POLYMC_APPIMAGE" --appimage-extract-and-run --launch "1.8.9" \
  >/tmp/polymc-muse-minecraft.log 2>&1 &
POLYMC_PID=$!

echo "    Waiting for the Minecraft window (first launch downloads 1.8.9)..."
for _ in $(seq 1 60); do
  if xdotool search --name "Minecraft" >/dev/null 2>&1; then break; fi
  sleep 2
done
xdotool search --name "Minecraft" windowactivate 2>/dev/null || true

if [ "$RECORD" = "1" ]; then
  mkdir -p recordings
  OUT="recordings/episode-$(date +%Y%m%d-%H%M%S).mp4"
  echo "==> Recording ${RECORD_SECONDS}s at ${RECORD_FPS} fps -> ${OUT}"
  ffmpeg -y -f x11grab -video_size 1280x720 -framerate "$RECORD_FPS" \
    -i ":${DISPLAY_NUM}" -t "$RECORD_SECONDS" \
    -c:v libx264 -preset veryfast -crf 28 "$OUT" 2>/tmp/ffmpeg-muse-minecraft.log
  echo "✅ Recorded: ${OUT} ($(du -h "$OUT" | cut -f1))"
else
  echo "==> Playing (no recording). Ctrl+C to stop."
  wait "$POLYMC_PID"
fi
