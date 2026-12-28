# HTML5 zip from the command line (Igor), from a COPY of the project (never builds in the repo folder).
#   powershell -File tools/web/build_html5.ps1 -Project <path\to\Game.yyp> -Out <work folder> [-Config Default]
#     [-UserFolder "$env:APPDATA\GameMakerStudio2\<you>"] [-Runtime 2024.14.4.268] [-Extra <folder to copy too>]
# Result: <Out>\out\game.zip (deleted first: a failed build never leaves an old zip looking new), log: <Out>\build.log.
# "-- HTML5 zip" with BOTH /of and /tf: without /tf the package step fails.
param(
    [Parameter(Mandatory = $true)][string]$Project,
    [Parameter(Mandatory = $true)][string]$Out,
    [string]$Config = "Default",
    [string]$UserFolder = "",
    [string]$Runtime = "2024.14.4.268",
    [string]$Extra = ""
)
$rp = "C:\ProgramData\GameMakerStudio2\Cache\runtimes\runtime-$Runtime"
$igor = Join-Path $rp "bin\igor\windows\x64\Igor.exe"
if ($UserFolder -eq "") {
    # the IDE's user folder (licence, build settings): the only <name>_<id> folder there
    $UserFolder = (Get-ChildItem "$env:APPDATA\GameMakerStudio2" -Directory | Where-Object { $_.Name -match "_\d+$" } | Select-Object -First 1).FullName
}
$projDir = Split-Path $Project -Parent
$projName = Split-Path $Project -Leaf
$zip = Join-Path $Out "out\game.zip"
if (Test-Path $zip) { Remove-Item -Force $zip }
foreach ($d in "proj", "cache", "temp") { $p = Join-Path $Out $d; if (Test-Path $p) { Remove-Item -Recurse -Force $p } }
New-Item -ItemType Directory -Force (Join-Path $Out "proj"), (Join-Path $Out "out") | Out-Null
$copy = Join-Path $Out ("proj\" + (Split-Path $projDir -Leaf))
robocopy $projDir $copy /E /NFL /NDL /NJH /NJS /NP /XD .git .gmcache | Out-Null
if ($Extra -ne "") { robocopy $Extra (Join-Path $Out ("proj\" + (Split-Path $Extra -Leaf))) /E /NFL /NDL /NJH /NJS /NP | Out-Null }
& $igor -j=8 "/uf=$UserFolder" "/rp=$rp" ("/project=" + (Join-Path $copy $projName)) ("/cache=" + (Join-Path $Out "cache")) ("/temp=" + (Join-Path $Out "temp")) ("/of=" + $zip) ("/tf=" + $zip) "/runtime=VM" "/config=$Config" -- HTML5 zip *> (Join-Path $Out "build.log")
Write-Output ("exit " + $LASTEXITCODE + ", zip: " + (Test-Path $zip))
