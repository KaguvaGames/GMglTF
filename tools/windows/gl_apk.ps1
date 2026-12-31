param([switch]$Autotest, [switch]$ArmOnly, [switch]$Speed, [string]$Out = "D:\gmgltf_build\android")
# Builds the GMglTF demo APK on this laptop, from a COPY of the project (never the repo folder).
#   powershell -ExecutionPolicy Bypass -File tools\windows\gl_apk.ps1
# Output: <Out>\gmgltf-<demo or autotest>-debugkey-<yyyyMMdd-HHmm>-<commit>.apk, a release build signed with Android's
# debug key (install it with: adb install -r <apk>).
# -Speed: the self-test in a build that is not debuggable. Only such a build gives true times: in a debuggable one a call
# into the extension took four times as long. Read its result with adb logcat. -ArmOnly: without x86_64, builds faster.
# Toolchain (same as PO_1's tools/build_android.ps1): D:\Android\jdk17, D:\Android\sdk, and D:\Android\gm_user, a
# copy of GameMaker's user folder (licence + local_settings.json with the jdk / sdk / ndk paths), so the IDE's own
# settings stay untouched. Runtime 2024.14.4.268.
# Igor's release build stops at Gradle without a keystore ("path may not be null"): the script then removes the empty
# release signing from the generated Gradle project, signs with the debug key and runs assembleRelease itself.
$ErrorActionPreference = "Continue"  # PowerShell 5 turns a native tool's stderr into errors: failures are checked below
$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$project = "$repo\source\GMglTF_gml"
$rt = "C:\ProgramData\GameMakerStudio2\Cache\runtimes\runtime-2024.14.4.268"
$igor = "$rt\bin\igor\windows\x64\Igor.exe"
$env:JAVA_HOME = "D:\Android\jdk17"; $env:ANDROID_HOME = "D:\Android\sdk"; $env:ANDROID_SDK_ROOT = "D:\Android\sdk"
$env:GRADLE_OPTS = "-XX:NotNow"  # Igor's own Gradle run can only fail without a keystore: this way it fails at once

$stamp = Get-Date -Format "yyyyMMdd-HHmm"
$commit = (git -C $repo rev-parse --short HEAD 2>$null)
if (-not $commit) { $commit = "nocommit" } else { $commit = $commit.Trim() }
if (git -C $repo status --porcelain 2>$null) { $commit += "-dirty" }
$src = "$Out\src_$stamp"
New-Item -ItemType Directory -Force $src | Out-Null
robocopy $project $src /E /NFL /NDL /NJH /NJS /NP | Out-Null
# the native libraries first: tools\windows\gl_android.ps1 (on a machine with an NDK)
foreach ($l in 'arm64-v8a', 'x86_64') {
    if (-not (Test-Path "$src\extensions\GMglTF\AndroidSource\libs\$l\libGMglTF.so")) { throw "Missing libGMglTF.so for $l" }
}
# phones (arm64) and emulators (x86_64)
$opt = "$src\options\android\options_android.yy"
if (-not $ArmOnly) { [IO.File]::WriteAllText($opt, [IO.File]::ReadAllText($opt).Replace('"option_android_arch_x86_64":false', '"option_android_arch_x86_64":true')) }
$kind = 'demo'
if ($Autotest) {
    # the demo runs its self-test by itself when this file is inside (see obj_gl_app)
    $kind = 'autotest'
    New-Item -ItemType Directory -Force "$src\datafiles" | Out-Null
    [IO.File]::WriteAllText("$src\datafiles\gmgltf_run_autotest.txt", "1")
    $yyp = "$src\GMglTF.yyp"
    $inc = '{"$GMIncludedFile":"","%Name":"gmgltf_run_autotest.txt","CopyToMask":-1,"filePath":"datafiles","name":"gmgltf_run_autotest.txt","resourceType":"GMIncludedFile","resourceVersion":"2.0",},'
    [IO.File]::WriteAllText($yyp, [IO.File]::ReadAllText($yyp).Replace('"IncludedFiles":[', '"IncludedFiles":[' + "`n    " + $inc))
}
$pkg = "com.kaguva.gmgltf"

$log = "$Out\igor_$stamp.log"
Start-Process -WindowStyle Hidden "$env:ANDROID_HOME\platform-tools\adb.exe" "start-server"; Start-Sleep 3
Push-Location $src   # Igor writes output\<Project> under the folder it starts from: keep it in the copy
& $igor -j=2 "--project=$src\GMglTF.yyp" "--user=D:\Android\gm_user" "--runtimePath=$rt" "--cache=$src\_cache" "--temp=$src\_temp" "--config=Default" "--tf=$src\GMglTF.apk" -- Android Package *> $log
Pop-Location
$proj = "$src\_cache\android\Default"
$gradle = "$proj\$pkg\build.gradle"
if (-not (Test-Path $gradle)) { throw "Igor made no Gradle project: see $log" }
$g = [IO.File]::ReadAllText($gradle)
$g = [regex]::Replace($g, "(?s)\tsigningConfigs \{.*?\n    \}\r?\n", "", 1)
$g = $g.Replace("signingConfig signingConfigs.release", "")
$g = $g.Replace("getIsDefault().set(true)", "getIsDefault().set(true)`n`t`t`tsigningConfig signingConfigs.debug$(if ($Autotest -and -not $Speed) { "`n`t`t`tdebuggable true" })")
[IO.File]::WriteAllText($gradle, $g)
Remove-Item "$proj\$pkg\build\outputs\apk\release\*.apk" -ErrorAction SilentlyContinue
# its own list of daemons: a "gradle --stop" somewhere else doesn't end this build
$env:GRADLE_OPTS = "-Dorg.gradle.daemon=false -Dorg.gradle.daemon.registry.base=$src\_daemons"
& cmd /c "`"$proj\gradle\gradlew.bat`" --no-daemon -p `"$proj`" assembleRelease" *>> $log
$apk = Get-ChildItem "$proj\$pkg\build\outputs\apk\release\*.apk" -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
if (-not $apk) { throw "No APK: see $log" }
$final = "$Out\gmgltf-$kind-debugkey-$stamp-$commit.apk"
Copy-Item $apk $final
"APK: $final ($([math]::Round((Get-Item $final).Length/1MB, 1)) MB)"
"Log: $log"
