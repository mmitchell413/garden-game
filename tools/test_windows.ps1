# Exercise the real Windows close request, including a second visit to the same garden.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$output = Join-Path $root 'build\windows'
$exe = Join-Path $output 'Gnomegrown.exe'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) {
    throw 'Run tools\build_windows.ps1 or extract the Windows package into build\windows first.'
}
$profile = Join-Path $root ('.godot\windows-build\graphics-' + [guid]::NewGuid().ToString('N'))
$originalAppData = $env:APPDATA
$originalLocalAppData = $env:LOCALAPPDATA
try {
    $env:APPDATA = $profile
    $env:LOCALAPPDATA = Join-Path $profile 'local'
    New-Item -ItemType Directory -Path $env:LOCALAPPDATA -Force | Out-Null
    $slot = Join-Path $profile 'Godot\app_userdata\Garden Game\garden.save'
    Write-Output "Test profile and logs at $profile"
    foreach ($visit in 'first', 'return') {
        $stdout = Join-Path $profile "$visit.out"
        $stderr = Join-Path $profile "$visit.err"
        $arguments = @('--audio-driver', 'Dummy', '--print-fps', '--', '--free-mouse', '--solo')
        $game = Start-Process -FilePath $exe -WindowStyle Hidden -WorkingDirectory $output -PassThru `
            -ArgumentList $arguments -RedirectStandardOutput $stdout -RedirectStandardError $stderr
        try {
            $closed = $false
            $timer = [Diagnostics.Stopwatch]::StartNew()
            while (-not $game.WaitForExit(1000)) {
                if ($timer.Elapsed.TotalSeconds -gt 180) { throw "Timed out during $visit visit. See $profile" }
                if (-not $closed -and @(Select-String -LiteralPath $stdout -Pattern 'Project FPS:').Count -ge 8) {
                    $game.Refresh()
                    $closed = $game.CloseMainWindow()
                }
            }
            if (-not $closed -or $game.ExitCode -ne 0 -or (Select-String -LiteralPath $stderr,$stdout -Pattern 'ERROR:|Failed to load')) {
                throw "Game failed during $visit visit. See $profile"
            }
        } finally {
            if (-not $game.HasExited) { $game.Kill() }
            $game.Dispose()
        }
        if (-not (Test-Path -LiteralPath $slot) -or (Get-Item -LiteralPath $slot).Length -lt 8) {
            throw "No garden was saved during $visit visit. See $profile"
        }
        if ($visit -eq 'first') {
            $firstSave = (Get-FileHash -LiteralPath $slot).Hash
        } elseif (-not (Test-Path -LiteralPath "$slot.old") -or (Get-FileHash -LiteralPath "$slot.old").Hash -ne $firstSave) {
            throw "The first save was not preserved as the backup. See $profile"
        }
    }
    Write-Output 'The Windows game rendered, saved, reopened and closed twice. The backup matches the first save.'
} finally {
    $env:APPDATA = $originalAppData
    $env:LOCALAPPDATA = $originalLocalAppData
}
