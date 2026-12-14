#!/bin/bash
# Serves an unpacked HTML5 export from this machine and runs the autotest in a headless Edge on the Windows PC (ssh
# windowspc, both ports through the same tunnel): bash tools/web/serve_run.sh <site folder> <output folder>
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; PORT=$((20000 + RANDOM % 10000)); DP=$((PORT + 10000))
python "$ROOT/../GameNetworkingSockets/tools/html5_check/serve.py" "$1" $PORT > /dev/null 2>&1 &
SERVER=$!; mkdir -p "$2"
ssh -o BatchMode=yes -L $DP:127.0.0.1:$DP -R $PORT:127.0.0.1:$PORT windowspc "\"C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe\" --headless=new --remote-debugging-port=$DP --user-data-dir=C:\\gmx\\gmgltf_web\\edge_$PORT --no-first-run --use-angle=swiftshader --enable-unsafe-swiftshader --mute-audio --window-size=1280,720 about:blank & ping -n 900 127.0.0.1 >nul" > "$2/edge.log" 2>&1 </dev/null &
TUNNEL=$!
EDGE_PORT=$DP node "$ROOT/tools/web/gl_cdp.mjs" "http://127.0.0.1:$PORT/index.html?autotest=1" "$2" "${PLAN:-$ROOT/tools/web/plan_autotest.json}"
kill $SERVER $TUNNEL 2>/dev/null
grep -vE "GMGLTF PASS" "$2/console.txt" | cut -c1-400
echo "passed lines: $(grep -c 'GMGLTF PASS' "$2/console.txt")"
