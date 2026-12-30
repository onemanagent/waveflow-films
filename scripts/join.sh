#!/usr/bin/env bash
# Joins the parts without drawing or encoding again, and checks the result. Usage: join.sh <folder with part-N.mp4> <out.mp4>
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
export LD_LIBRARY_PATH="$here/bundle/lib"
dir="$(realpath "$1")"
for f in $(ls "$dir"/part-*.mp4 | sort -V); do echo "file '$f'"; done > "$dir/list.txt"
"$here/bundle/ffmpeg" -v error -y -f concat -safe 0 -i "$dir/list.txt" -c copy -movflags +faststart "$2"
frames=$("$here/bundle/ffmpeg" -i "$2" -map 0:v -f null - 2>&1 | grep -oE 'frame= *[0-9]+' | tail -1 | grep -oE '[0-9]+')
"$here/bundle/ffmpeg" -v error -y -ss 4.5 -i "$2" -frames:v 1 -vf "scale='min(640,iw)':-2" -q:v 4 "${2%.mp4}.jpg"
[ "$frames" = 120 ] || { echo "expected 120 frames, got $frames"; exit 1; }
