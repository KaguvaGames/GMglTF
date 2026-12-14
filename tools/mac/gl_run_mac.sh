#!/bin/bash
# Builds the GMglTF demo for macOS with Igor (VM) and runs its autotest in the logged-in desktop session.
#     bash tools/mac/gl_run_mac.sh [work folder]
# Builds libGMglTF.dylib first (CMake preset macos-release; cmake/ninja on PATH or in ~/tools/bin).
# Igor then makes and signs the .app, which fails over SSH (the keychain is locked), but the game data
# (assets/game.ios + the extension and included files) is done by then and the runner only needs that.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="${1:-/tmp/gmx_gmgltf}"
export PATH="$HOME/tools/bin:$PATH"
RT=$(ls -d /Users/Shared/GameMakerStudio2/Cache/runtimes/runtime-* | sort -V | tail -1)
IGOR="$RT/bin/igor/osx/arm64/Igor"
UF=$(dirname "$(ls -t "$HOME/Library/Application Support/GameMakerStudio2"/*/licence.plist | head -1)")
YYP="$ROOT/source/GMglTF_gml/GMglTF.yyp"
EXT="$ROOT/source/GMglTF_gml/extensions/GMglTF/source"
BIN="$WORK/bin"; OUT="$WORK/out"
mkdir -p "$WORK" "$OUT"; rm -rf "$BIN" "$WORK/cache" "$WORK/temp"; rm -f "$OUT"/*; mkdir -p "$BIN"

echo "== dylib"
(cd "$EXT" && cmake --preset macos-release > "$OUT/cmake.log" 2>&1 && cmake --build --preset macos-release >> "$OUT/cmake.log" 2>&1) \
    || { echo "DYLIB BUILD FAILED"; tail -30 "$OUT/cmake.log"; exit 1; }
grep -E "warning|error" "$OUT/cmake.log" | head -20
lipo -info "$EXT/../libGMglTF.dylib"

echo "== igor ($(basename "$RT"))"
(cd "$WORK" && "$IGOR" -j=8 "--project=$YYP" --config=Default "--rp=$RT" "--uf=$UF" "--cache=$WORK/cache" "--temp=$WORK/temp" \
    "--of=$BIN/game.ios" "--tf=$BIN/game.zip" -r=VM -- mac PackageZip > "$OUT/igor.log" 2>&1)
DATA="$BIN/assets/game.ios"
if [ ! -f "$DATA" ]; then echo "COMPILE FAILED"; grep -E "Error|error" "$OUT/igor.log" | head -20; tail -15 "$OUT/igor.log"; exit 1; fi
echo "build ok"
# the runner looks for the extension and the included files beside its data file (Igor puts them in bin/, lower-case)
cp "$BIN/assets/game.ios" "$BIN/game.ios"; DATA="$BIN/game.ios"
ls "$BIN" | grep -E "dylib|models" | tr '\n' ' '; echo

echo "== run"
SAVE="$HOME/Library/Application Support/com.yoyogames.macyoyorunner"
rm -f "$SAVE"/gmgltf_autotest_*
open -n -a "$RT/mac/YoYo Runner.app" --stdout "$OUT/runner.log" --stderr "$OUT/runner.log" --args -game "$DATA" -autotest
sleep 3
SECS=0
while pgrep -f "game $DATA" > /dev/null && [ $SECS -lt 300 ]; do sleep 1; SECS=$((SECS + 1)); done
if pgrep -f "game $DATA" > /dev/null; then pkill -f "game $DATA"; echo "TIMED OUT"; fi
cp "$SAVE"/gmgltf_autotest_* "$OUT"/ 2>/dev/null
if [ -f "$OUT/gmgltf_autotest_log.txt" ]; then cat "$OUT/gmgltf_autotest_log.txt"; else echo "NO gmgltf_autotest_log.txt (is someone logged in at the Mac?)"; fi
echo "output: $OUT"
