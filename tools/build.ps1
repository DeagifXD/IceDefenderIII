param([switch]$SkipTests)
$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot
$godot = Join-Path $projectRoot ".tools/engine/Godot_v4.8-stable_win64_console.exe"
if (-not (Test-Path -LiteralPath $godot)) {
    $godot = (Get-Command godot -ErrorAction Stop).Source
}
function Invoke-IceEngine {
    & $godot --path game @args
    if ($LASTEXITCODE -ne 0) { throw "Godot returned $LASTEXITCODE" }
}
Push-Location $projectRoot
try {
    New-Item -ItemType Directory -Path build -Force | Out-Null
    Invoke-IceEngine --headless --import
    if (-not $SkipTests) {
        Invoke-IceEngine --headless --quit-after 240 --script ../tests/motion.gd
        Invoke-IceEngine --headless --quit-after 240 --script ../tests/cards.gd
        Invoke-IceEngine --headless --quit-after 240 --script ../tests/tactics.gd
        Invoke-IceEngine --headless --script ../tests/airspace.gd
        Invoke-IceEngine --headless --script ../tests/forest.gd
        Invoke-IceEngine --headless --script ../tests/balance.gd
        Invoke-IceEngine --audio-driver Dummy --position "-1800,-1700" --quit-after 350 --script ../tests/workshop.gd
        Invoke-IceEngine --audio-driver Dummy --position "-1800,-1700" --quit-after 400 --script ../tests/expansion.gd
        Invoke-IceEngine --audio-driver Dummy --position "-1800,-1700" --fixed-fps 60 --disable-vsync --quit-after 1500 --script ../tests/forest_preview.gd "--" "--stills"
        Invoke-IceEngine --headless --script ../tests/simulation.gd
        Invoke-IceEngine --headless --script ../tests/campaign.gd
        Invoke-IceEngine --audio-driver Dummy --position "-1800,-1700" --quit-after 450 --script ../tests/input.gd
        Invoke-IceEngine --audio-driver Dummy --position "-1800,-1700" --quit-after 450 --script ../tests/effects.gd
        Invoke-IceEngine --audio-driver Dummy --position "-1800,-1700" --fixed-fps 60 --disable-vsync --quit-after 1000 --script ../tests/tactics_preview.gd "--" "--stills"
    }
    # Test the embedded game before replacing the previous release.
    $stage = New-Item -ItemType Directory -Path .tools/windows-release -Force
    $exe = Join-Path $stage.FullName "IceDefenderIII.exe"
    $license = Join-Path $stage.FullName "Godot-LICENSE.txt"
    $guide = Join-Path $stage.FullName "开始游戏.txt"
    $zip = Join-Path $stage.FullName "IceDefenderIII-Windows.zip"
    Invoke-IceEngine --headless --script ../tools/licenses.gd "--" $license
    Copy-Item -LiteralPath "tools/windows-readme.txt" -Destination $guide -Force
    Invoke-IceEngine --headless --export-release Windows $exe
    if (-not $SkipTests) {
        $audioTest = Join-Path $projectRoot "tests/audio.gd"
        $uiTest = Join-Path $projectRoot "tests/release.gd"
        $audio = & $godot --headless --audio-driver Dummy --main-pack $exe --script $audioTest
        $audio
        if ($LASTEXITCODE -ne 0 -or $audio -notcontains "Audio streams passed") { throw "Packaged audio test failed" }
        $ui = & $godot --audio-driver Dummy --position "-1800,-1700" --disable-vsync --quit-after 450 --main-pack $exe --script $uiTest "--" $stage.FullName
        $ui
        if ($LASTEXITCODE -ne 0 -or $ui -notcontains "Release interface failures 0") { throw "Packaged UI test failed" }
        $endlessTest = Join-Path $projectRoot "tests/endless.gd"
        $endless = & $godot --audio-driver Dummy --position "-1800,-1700" --disable-vsync --quit-after 450 --main-pack $exe --script $endlessTest "--" $stage.FullName
        $endless
        if ($LASTEXITCODE -ne 0 -or $endless -notcontains "Endless rules failures 0") { throw "Packaged endless mode test failed" }
    }
    Compress-Archive -LiteralPath $exe,$license,$guide -DestinationPath $zip -CompressionLevel Optimal -Force
    foreach ($file in @($exe,$license,$guide,$zip)) {
        $dest = Join-Path $projectRoot ("build/" + [System.IO.Path]::GetFileName($file))
        if (Test-Path -LiteralPath $dest) {
            [System.IO.File]::Replace($file,$dest,($file + ".previous"))
        } else {
            [System.IO.File]::Move($file,$dest)
        }
    }
} finally {
    Pop-Location
}
