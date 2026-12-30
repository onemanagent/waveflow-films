#!/usr/bin/env bash
# Draws frames [from, to) of a job into <out>. Usage: draw.sh <job.json as text> <part> <from> <to> <logo.svg> <out.mp4> [token file]
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
job="$1" part="$2" from="$3" to="$4" logo="$(realpath "$5")" out="$(realpath -m "$6")" token="${7:-}"
v() { jq -r ".$1" <<<"$job"; }
run="$(mktemp -d)"; cp "$logo" "$run/logo.svg"; cd "$run"
export PATH="$here/bundle:$PATH" LD_LIBRARY_PATH="$here/bundle/lib" VK_DRIVER_FILES="$here/bundle/lvp.json" BLOODSHOT_TRACE=cpu BLOODSHOT_SPP="$(v spp)"
"$here/bundle/waveflow3d" -o "$out" --size "$(v size)" --scale 1 --from "f$from" --to "f$to" \
  --set "template=$(v template)" --set "material=$(v material)" --set "color=$(v color)" --set "back=$(v back)" --set "amount=$(v amount)" >log 2>&1 &
pid=$!
last=-1
while kill -0 "$pid" 2>/dev/null; do
  sleep 5
  n=$(grep -oE 'frame [0-9]+/' log | tail -1 | grep -oE '[0-9]+' || echo 0)
  if [ "$n" != "$last" ]; then last=$n; bash "$here/scripts/tell.sh" "$(v callback)" "$token" "{\"part\":$part,\"done\":$n,\"total\":$((to - from))}" || { kill "$pid"; echo "the film was deleted, so the drawing stops"; exit 1; }; fi
done
wait "$pid" || { tail -20 log; exit 1; }
tail -2 log
