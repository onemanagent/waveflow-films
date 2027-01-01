#!/usr/bin/env bash
# Draws frames [from, to) of a job into <out>. Usage: draw.sh <job.json as text> <part> <from> <to> <logo.svg> <out.mp4> [token file]
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
job="$1" part="$2" from="$3" to="$4" logo="$(realpath "$5")" out="$(realpath -m "$6")" token="${7:-}"
v() { jq -r ".$1" <<<"$job"; }
run="$(mktemp -d)"; trap 'rm -rf "$run"' EXIT; cp "$logo" "$run/logo.svg"; cd "$run"; mkdir frames guides
# One run draws every frame of the part, with the color and surface guides that the cleaning needs.
PATH="$here/bundle:$PATH" LD_LIBRARY_PATH="$here/bundle/lib" VK_DRIVER_FILES="$here/bundle/lvp.json" \
  BLOODSHOT_TRACE=cpu BLOODSHOT_SPP="$(v spp)" BLOODSHOT_AOV_DIR="$run/guides" BLOODSHOT_AOV=albedo,normal \
  "$here/bundle/waveflow3d" --stills frames --at "$(seq -s, -f 'f%g' "$from" $((to - 1)))" --size "$(v size)" --scale 1 \
  --set "template=$(v template)" --set "material=$(v material)" --set "color=$(v color)" --set "back=$(v back)" --set "amount=$(v amount)" >log 2>&1 &
pid=$!
last=-1
while kill -0 "$pid" 2>/dev/null; do
  sleep 5
  n=$(find frames -name 'f*.png' | wc -l)
  if [ "$n" != "$last" ]; then last=$n; bash "$here/scripts/tell.sh" "$(v callback)" "$token" "{\"part\":$part,\"done\":$n,\"total\":$((to - from))}" || { kill "$pid"; echo "the film was deleted, so the drawing stops"; exit 1; }; fi
done
wait "$pid" || { tail -20 log; exit 1; }
# Every part is encoded the same way, so join.sh can put them together without encoding again.
python3 "$here/scripts/clean.py" frames guides "$here/bundle" "$from" "$to" |
  LD_LIBRARY_PATH="$here/bundle/lib" "$here/bundle/ffmpeg" -v error -y -f rawvideo -pix_fmt rgb24 -s "$(v size)" -r 24 -i - \
    -vf scale=out_range=tv:out_color_matrix=bt709 -c:v libx264 -pix_fmt yuv420p -crf 18 -preset medium \
    -color_primaries bt709 -color_trc bt709 -colorspace bt709 -video_track_timescale 12288 "$out"
echo "part $part: $((to - from)) frames in ${SECONDS}s"
