#!/bin/bash
# Compiles the extension to WebAssembly on the Mac (emsdk 4.0.15) and makes GMglTF.js here. From the laptop, Git Bash.
set -e
cd "$(dirname "$0")/../.."
tar cf - --exclude=out --exclude='_dl' source/GMglTF_gml/extensions/GMglTF/source | ssh macmini 'rm -rf /tmp/gmgltf_wasm && mkdir -p /tmp/gmgltf_wasm && cd /tmp/gmgltf_wasm && tar xf -'
ssh macmini 'cat > /tmp/gmgltf_wasm/build.sh; bash ~/tools/heavy.sh bash /tmp/gmgltf_wasm/build.sh </dev/null' <<'R'
set -e
source ~/tools/emsdk/emsdk_env.sh >/dev/null 2>&1
cd /tmp/gmgltf_wasm; S=$PWD/source/GMglTF_gml/extensions/GMglTF/source
INC="-I$S/third_party/cgltf -I$S/third_party/ufbx -I$S -I$S/src -I$S/src/native -I$S/code_gen"
F="-Os -DNDEBUG -msimd128 -fvisibility=hidden -ffunction-sections -fdata-sections"
emcc $F -w $INC -c $S/third_party/ufbx/ufbx.c -o ufbx.o
for f in $S/src/core/*.cpp $S/src/native/*.cpp $S/code_gen/native/*.cpp $S/code_gen/core/*.cpp; do em++ -std=c++17 $F -Wall -Wextra $INC -c $f -o $(basename $f).o; done
EXPORTS=$(grep -o '__EXT_NATIVE__[A-Za-z0-9_]*' $S/code_gen/native/GMglTFInternal_exports.h | sort -u | sed 's/^/,_/' | tr -d '\n')
em++ $F *.o -o GMglTF.wasm -sSTANDALONE_WASM --no-entry -sALLOW_MEMORY_GROWTH=1 -sINITIAL_MEMORY=16MB -sSTACK_SIZE=1MB \
  -sEXPORTED_FUNCTIONS=_malloc,_free,_gmgltf_fetched$EXPORTS -sERROR_ON_UNDEFINED_SYMBOLS=0 -sFILESYSTEM=0 -Wl,--gc-sections
ls -la GMglTF.wasm
R
mkdir -p _work/web
scp -q macmini:/tmp/gmgltf_wasm/GMglTF.wasm _work/web/
python tools/web/make_web.py _work/web/GMglTF.wasm
