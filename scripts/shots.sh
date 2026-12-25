#!/bin/bash
# Draws pages into PNGs without opening a window: scripts/shots.sh out-dir "page,width,height,extra" ...
# extra: bare | palette | pick | sheet | open | busy | none, or `again` / `sweep`, which run the real job. Uses your last saved results.
cd "$(dirname "$0")/.." || exit 1
out="$1"; shift; mkdir -p "$out"
for s in "$@"; do
  MACSWEEP_SHOT="$s" ./build/macsweep --headless-render "$out/${s//,/-}.png" --frames "${FRAMES:-24}" || echo "failed: $s"
done
