# Builds libGMglTF.so for every Android ABI (CMake presets android-<abi>-release) into AndroidSource/libs/<abi>/.
# Usage: mm_android.ps1 -Root <repo folder> -Ndk <NDK folder (r27 or newer)>
param([string]$Root = (Resolve-Path "$PSScriptRoot\..\..").Path, [Parameter(Mandatory)][string]$Ndk, [string]$Tools = 'C:\SDKs\tools')
$ErrorActionPreference = 'Continue'
$env:PATH = "$Tools\cmake-4.5.1-windows-x86_64\bin;$Tools\ninja;$env:PATH"
$env:ANDROID_NDK_HOME = $Ndk
$src = "$Root\source\GMglTF_gml\extensions\GMglTF\source"
Set-Location $src
foreach ($abi in 'arm64-v8a', 'armeabi-v7a', 'x86_64') {
    "== $abi"
    cmake --preset "android-$abi-release" 2>&1 | Select-String -Pattern 'Error|error|Build files' | Select-Object -First 10
    cmake --build --preset "android-$abi-release" 2>&1 | Select-String -Pattern 'error|warning:|FAILED|Copying' | Select-Object -First 20
}
Get-ChildItem "$src\..\AndroidSource\libs" -Recurse -Filter *.so | ForEach-Object { "$($_.Directory.Name)/$($_.Name) $($_.Length)" }
# 16 KB page alignment check (every LOAD segment's alignment must be 2**14)
$readelf = Get-ChildItem "$Ndk\toolchains\llvm\prebuilt\windows-x86_64\bin\llvm-readelf.exe" -ErrorAction SilentlyContinue
if ($readelf) {
    Get-ChildItem "$src\..\AndroidSource\libs" -Recurse -Filter *.so | ForEach-Object {
        $al = & $readelf.FullName -lW $_.FullName | Select-String '^\s+LOAD' | ForEach-Object { ($_.Line -split '\s+')[-1] } | Select-Object -Unique
        "$($_.Directory.Name): LOAD align $($al -join ',')"
    }
}
