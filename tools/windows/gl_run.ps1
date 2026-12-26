# Builds the GMglTF demo with Igor and runs its autotest (GMGLTF_AUTOTEST=1), or with -Bench its speed benchmark.
# Must run in the desktop session
# (see mm_task.ps1). Usage: gl_run.ps1 -Root <repo folder> -Work <scratch folder>
param([string]$Root = (Resolve-Path "$PSScriptRoot\..\..").Path, [string]$Work = 'C:\gmx\gmgltf\work', [switch]$Bench)
$ErrorActionPreference = 'Continue'
$proj = "$Root\source\GMglTF_gml\GMglTF.yyp"
$out = "$Work\out"
New-Item -ItemType Directory -Force $Work, $out | Out-Null
Get-ChildItem $out -File | Remove-Item -Force
$rtRoot = 'C:\ProgramData\GameMakerStudio2\Cache\runtimes'
$rt = (Get-ChildItem $rtRoot -Directory -Filter 'runtime-*' | Sort-Object { [version]($_.Name -replace 'runtime-', '') } -Descending | Select-Object -First 1).FullName
$igor = Join-Path $rt 'bin\igor\windows\x64\Igor.exe'
$runner = Join-Path $rt 'windows\x64\Runner.exe'
$uf = Get-ChildItem "$env:APPDATA\GameMakerStudio2" -Directory | Where-Object { Test-Path (Join-Path $_.FullName 'licence.plist') } | Select-Object -First 1
"runtime: $rt"
# a stale Igor cache runs old GML: always start clean
Remove-Item -Recurse -Force "$Work\cache", "$Work\temp", "$Work\game.zip" -ErrorAction SilentlyContinue
$bin = "$Work\bin"
Remove-Item -Recurse -Force $bin -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $bin | Out-Null
Push-Location $Work
& $igor -j=8 "--project=$proj" "--rp=$rt" "--uf=$($uf.FullName)" "--cache=$Work\cache" "--temp=$Work\temp" "--of=$bin\game.win" "--tf=$Work\game.zip" -r=VM -- windows PackageZip *> "$out\igor.log"
Pop-Location
if (-not (Test-Path "$Work\game.zip")) {
    'COMPILE FAILED'
    Select-String -Path "$out\igor.log" -Pattern 'error|Error' | ForEach-Object { $_.Line } | Select-Object -Unique -First 40
    Get-Content "$out\igor.log" -Tail 25
    exit 1
}
'build ok'
Expand-Archive "$Work\game.zip" -DestinationPath $bin -Force
Get-ChildItem $bin -Filter *.dll | ForEach-Object { "  bin: $($_.Name) $($_.Length)" }
$save = Join-Path $env:LOCALAPPDATA 'GMglTF'
Get-ChildItem $save -Filter 'gmgltf_autotest_*' -ErrorAction SilentlyContinue | Remove-Item -Force
if ($Bench) { $env:GMGLTF_BENCH = '1' } else { $env:GMGLTF_AUTOTEST = '1' }
$p = Start-Process -FilePath $runner -ArgumentList "-game `"$bin\data.win`" -debugoutput `"$out\runner.log`"" -WorkingDirectory $bin -PassThru
if (-not $p.WaitForExit(300000)) { $p.Kill(); 'TIMEOUT' }
"exit code: $($p.ExitCode)"
Get-ChildItem $save -Filter 'gmgltf_autotest_*' -ErrorAction SilentlyContinue | Copy-Item -Destination $out
if (Test-Path "$out\gmgltf_autotest_log.txt") { Get-Content "$out\gmgltf_autotest_log.txt" } else { 'NO gmgltf_autotest_log.txt' }
Select-String -Path "$out\runner.log" -Pattern 'ERROR|exception|Exception|not found|failed to load' | ForEach-Object { $_.Line } | Select-Object -First 30
