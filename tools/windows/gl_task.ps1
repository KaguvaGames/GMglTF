# Runs gl_run.ps1 as a one-time scheduled task in the logged-in desktop session (a game started straight from SSH
# runs in session 0 and has no window) and prints its transcript.
param([string]$Root = (Resolve-Path "$PSScriptRoot\..\..").Path, [string]$Work = 'C:\gmx\gmgltf\work', [string]$Task = 'gmx_gmgltf', [switch]$Bench)
New-Item -ItemType Directory -Force $Work | Out-Null
$log = "$Work\task.log"; $done = "$Work\task.done"; $cmd = "$Work\task.cmd"; $wrap = "$Work\task_wrap.ps1"
Remove-Item $log, $done -ErrorAction SilentlyContinue
Set-Content -Path $wrap -Encoding ascii -Value "Start-Transcript -Path `"$log`" -Force | Out-Null`r`n& '$PSScriptRoot\gl_run.ps1' -Root '$Root' -Work '$Work'$(if ($Bench) { ' -Bench' })`r`nStop-Transcript | Out-Null`r`nSet-Content -Path `"$done`" -Value done"
Set-Content -Path $cmd -Encoding ascii -Value "@echo off`r`npowershell -NoProfile -ExecutionPolicy Bypass -File `"$wrap`""
schtasks /Create /TN $Task /TR "`"$cmd`"" /SC ONCE /ST 00:00 /RU $env:USERNAME /IT /F | Out-Null
schtasks /Run /TN $Task | Out-Null
$t0 = Get-Date
while (-not (Test-Path $done) -and ((Get-Date) - $t0).TotalSeconds -lt 900) { Start-Sleep -Seconds 2 }
schtasks /Delete /TN $Task /F | Out-Null
if (Test-Path $log) { Get-Content $log } else { 'TIMEOUT: no output (is anyone logged on?)' }
