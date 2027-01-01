#!/bin/bash
# Films one page of the demo on the Mac, after gl_run_mac.sh has built it: pictures in the runner's save folder, gl_show
#     bash tools/mac/gl_show_mac.sh winter|meadow|vesper|vesper_moods|vesper_troupe|herd|holo|shine [seconds] [stills, such as 1,4.5] [from]
D=/tmp/gmx_gmgltf/bin/game.ios; RT=$(ls -d /Users/Shared/GameMakerStudio2/Cache/runtimes/runtime-* | sort -V | tail -1); L=/tmp/gmx_gmgltf/show.log
S="$HOME/Library/Application Support/com.yoyogames.macyoyorunner/gl_show"; rm -rf "$S"; rm -f "$L"
open -n -a "$RT/mac/YoYo Runner.app" --stdout "$L" --stderr "$L" --env GMGLTF_SHOW=${1:-winter} --env GMGLTF_SECONDS=$2 --env GMGLTF_STILLS=$3 --env GMGLTF_FROM=$4 --args -game "$D"
sleep 4; for i in $(seq 1500); do pgrep -f "game $D" >/dev/null || break; grep -q "ERROR in action" "$L" && break; sleep 1; done
grep -A9 "ERROR in action" "$L" | head -12; pkill -f "game $D"; echo "film done"
