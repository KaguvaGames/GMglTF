#!/bin/bash
# Builds the demo with its self-test for the iOS SIMULATOR and runs it there. Never touches a real device: it makes a simulator of its own,
# "gmgltf_sim", and removes it again.     bash tools/mac/gl_run_ios_sim.sh [work folder] [BUILD_ONLY]
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; N=GMglTF; B=com.kaguva.gmgltf; W="${1:-/tmp/gmgltf_ios}"; OUT="$W/out"; NAME=gmgltf_sim
APP="$W/$N.app"
if [ "${2:-}" != RUN_ONLY ]; then
    RT=$(ls -d /Users/Shared/GameMakerStudio2/Cache/runtimes/runtime-* | sort -V | tail -1)
    UF=$(dirname "$(ls -t "$HOME/Library/Application Support/GameMakerStudio2"/*/licence.plist | head -1)")
    rm -rf "${W:?}"; mkdir -p "$W/proj" "$OUT"; cp -R "$ROOT/source/GMglTF_gml/." "$W/proj/"
    mkdir -p "$W/proj/datafiles"; printf skip=winter > "$W/proj/datafiles/gmgltf_run_autotest.txt"
    perl -0pi -e 's/"IncludedFiles":\[/"IncludedFiles":[\n    {"\$GMIncludedFile":"","%Name":"gmgltf_run_autotest.txt","CopyToMask":-1,"filePath":"datafiles","name":"gmgltf_run_autotest.txt","resourceType":"GMIncludedFile","resourceVersion":"2.0",},/' "$W/proj/$N.yyp"
    (cd "$W" && "$RT/bin/igor/osx/arm64/Igor" -j=4 "--project=$W/proj/$N.yyp" --config=Default "--rp=$RT" "--uf=$UF" "--cache=$W/cache" "--temp=$W/temp" \
        "--of=$W/bin/game.ios" "--tf=$W/bin/$N.ipa" -r=VM -- ios Package > "$OUT/igor.log" 2>&1)
    X="$W/bin/$N"; [ -d "$X/$N.xcodeproj" ] || { echo "NO XCODE PROJECT"; grep -i error "$OUT/igor.log" | head -20; exit 1; }
    # Igor leaves Fw/ empty when it runs on the Mac itself: put the extension's library there
    unzip -q -o "$ROOT/source/GMglTF_gml/extensions/GMglTF/iOSSourceFromMac/GMglTF.zip" -d "$X/Fw"
    (cd "$X" && xcodebuild -jobs 4 -project "$N.xcodeproj" -scheme "$N" -configuration Release -sdk iphonesimulator -destination "generic/platform=iOS Simulator" \
        -derivedDataPath "$W/dd" CODE_SIGNING_ALLOWED=NO IPHONEOS_DEPLOYMENT_TARGET=15.0 build > "$OUT/xcodebuild.log" 2>&1)
    grep -q "BUILD SUCCEEDED" "$OUT/xcodebuild.log" || { echo "XCODEBUILD FAILED"; grep -E "error:" "$OUT/xcodebuild.log" | sort -u | head; exit 1; }
    cp -R "$W/dd/Build/Products/Release-iphonesimulator/$N.app" "$W/"; rm -rf "${W:?}/dd" "$W/cache" "$W/temp" "$W/bin" "$W/proj"
    # GameMaker 2024.14 doesn't use UIKit scenes, and iOS 27 stops apps linked with its SDK that don't: for this test, say SDK 18
    lipo -info "$APP/$N" | grep -q x86_64 && lipo -thin arm64 "$APP/$N" -output "$APP/$N.t" && mv "$APP/$N.t" "$APP/$N"
    vtool -set-build-version 7 15.0 18.0 -replace -output "$APP/$N.t" "$APP/$N" 2>/dev/null && mv "$APP/$N.t" "$APP/$N"
    chmod +x "$APP/$N"; codesign -f -s - --deep "$APP" 2>/dev/null; echo "build ok"
fi
[ "${2:-}" = BUILD_ONLY ] && exit 0
RTI=$(xcrun simctl list runtimes | grep -E "^iOS " | grep -v unavailable | grep -E "SimRuntime\.iOS-[0-9-]+$" | tail -1 | sed -E 's/.* - (com\.apple\.[^ ]+).*/\1/')
TYPE=$(xcrun simctl list devicetypes | grep -E "^iPhone 17 \(" | head -1 | sed -E 's/.*\((com\.apple\.[^)]+)\).*/\1/')
[ -n "$TYPE" ] || TYPE=$(xcrun simctl list devicetypes | grep -E "^iPhone 1[5-9] \(" | tail -1 | sed -E 's/.*\((com\.apple\.[^)]+)\).*/\1/')
U=$(xcrun simctl create "$NAME" "$TYPE" "$RTI"); trap 'xcrun simctl shutdown "$U" 2>/dev/null; xcrun simctl delete "$U" 2>/dev/null' EXIT
xcrun simctl boot "$U"; xcrun simctl bootstatus "$U" -b > /dev/null 2>&1
xcrun simctl install "$U" "$APP" || { echo "INSTALL FAILED"; exit 1; }
xcrun simctl launch --console-pty "$U" "$B" > "$OUT/console.log" 2>&1 &
L=$!; LOG=""
for i in $(seq 1 900); do
    sleep 2; D=$(xcrun simctl get_app_container "$U" "$B" data 2>/dev/null)
    [ -n "$D" ] && LOG=$(find "$D" -name gmgltf_autotest_log.txt 2>/dev/null | head -1)
    [ -n "$LOG" ] && grep -q "RESULT=" "$LOG" && break
done
xcrun simctl terminate "$U" "$B" 2>/dev/null; kill $L 2>/dev/null
if [ -n "$LOG" ]; then cp "$(dirname "$LOG")"/gmgltf_autotest_* "$OUT/"; cat "$LOG"; else echo "NO LOG"; tail -30 "$OUT/console.log"; fi
