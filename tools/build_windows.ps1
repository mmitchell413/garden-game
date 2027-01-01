# Build a Windows x64 playtest and boot it with a disposable player profile.
[CmdletBinding()]
param(
    [string]$GodotPath = $env:GODOT,
    [string]$TemplateArchive = "$HOME\Downloads\Godot_v4.8-stable_export_templates.tpz"
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$output = Join-Path $root 'build\windows'
$cache = Join-Path $root '.godot\windows-build'
$version = '4.8.stable'
$templateFolder = "Godot\export_templates\$version"
$archiveHash = 'B8469C093E25FAB3B78C8E3E12474CD962550116BA363EAC7BB83ADC9C730C78'
$originalAppData = $env:APPDATA
$originalLocalAppData = $env:LOCALAPPDATA

if (-not $GodotPath -or -not (Test-Path -LiteralPath $GodotPath -PathType Leaf)) {
    $GodotPath = (Get-Command godot.exe -ErrorAction SilentlyContinue).Source
    if (-not $GodotPath) {
        $GodotPath = "$HOME\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
    }
}
if (-not (Test-Path -LiteralPath $GodotPath -PathType Leaf)) {
    throw 'Supply -GodotPath with the path to your Godot 4.8 stable console executable.'
}
$GodotPath = (Resolve-Path -LiteralPath $GodotPath).Path
$editorVersion = (Get-Item -LiteralPath $GodotPath).VersionInfo.ProductVersion
if (-not $editorVersion -or $editorVersion -notlike '4.8.*') {
    $editorVersion = & $GodotPath --version
}
if ("$editorVersion" -notlike '4.8.stable*' -and "$editorVersion" -notlike '4.8.0*') {
    throw "Expected Godot 4.8 stable, found $editorVersion"
}

function Test-WindowsTemplates([string]$Folder) {
    foreach ($flavor in 'debug', 'release') {
        if (-not (Test-Path -LiteralPath (Join-Path $Folder "windows_${flavor}_x86_64.exe") -PathType Leaf)) {
            return $false
        }
    }
    return $true
}

New-Item -ItemType Directory -Force -Path $cache, $output | Out-Null
try {
    # Keep editor caches writable even in a workspace with restricted profile access.
    $env:LOCALAPPDATA = Join-Path $cache 'local'
    New-Item -ItemType Directory -Path $env:LOCALAPPDATA -Force | Out-Null
    if (-not (Test-WindowsTemplates (Join-Path $env:APPDATA $templateFolder))) {
        # Leave the editor's global installation alone. Only the Windows x64 files are needed.
        $env:APPDATA = $cache
        $templates = Join-Path $cache $templateFolder
        if (-not (Test-WindowsTemplates $templates)) {
            if (-not (Test-Path -LiteralPath $TemplateArchive -PathType Leaf)) {
                throw 'Download the standard export templates from https://godotengine.org/download/archive/4.8-stable/ and supply -TemplateArchive.'
            }
            if ((Get-FileHash -LiteralPath $TemplateArchive -Algorithm SHA256).Hash -ne $archiveHash) {
                throw 'Expected the standard Godot 4.8 stable template archive. Check the download and version.'
            }
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            New-Item -ItemType Directory -Force -Path $templates | Out-Null
            $zip = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $TemplateArchive).Path)
            try {
                foreach ($flavor in 'debug', 'release') {
                    foreach ($suffix in '_console.exe', '.exe') {
                        $name = "windows_${flavor}_x86_64$suffix"
                        $entry = $zip.GetEntry("templates/$name")
                        [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, (Join-Path $templates $name), $true)
                    }
                }
            } finally {
                $zip.Dispose()
            }
        }
    }
    $exe = Join-Path $output 'Gnomegrown.exe'
    foreach ($step in 'import', 'export') {
        $log = Join-Path $cache "$step.log"
        [string[]]$arguments = if ($step -eq 'import') { '--import' } else { @('--export-release', 'Windows', $exe) }
        Write-Output "Windows build step $step. Log at $log"
        & $GodotPath --headless --path $root --log-file $log @arguments | Out-Null
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $log) -or
            (Select-String -LiteralPath $log -CaseSensitive -Pattern 'ERROR:|Failed to load|Error exporting')) {
            throw "Godot $step failed. See $log"
        }
    }

    $env:APPDATA = Join-Path $cache ("smoke-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $env:APPDATA | Out-Null
    $smokeLog = Join-Path $env:APPDATA 'startup.log'
    $process = Start-Process -FilePath $exe -WorkingDirectory $output -WindowStyle Hidden -PassThru -ArgumentList @(
        '--headless', '--log-file', ('"' + $smokeLog + '"'), '--quit-after', '15', '--', '--solo'
    )
    if (-not $process.WaitForExit(180000)) {
        $process.Kill()
        throw "Startup timed out. See $smokeLog"
    }
    if ($process.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $smokeLog) -or
        (Select-String -LiteralPath $smokeLog -Pattern 'ERROR:|Failed to load')) {
        throw "The exported game did not start cleanly. See $smokeLog"
    }
    $notices = @('Fredoka-OFL.txt', 'Courgette-OFL.txt')
    foreach ($notice in $notices) {
        Copy-Item -LiteralPath (Join-Path $root "assets\fonts\$notice") -Destination $output -Force
    }
    $buildVersion = (Get-Item -LiteralPath $exe).VersionInfo.ProductVersion -replace '^([0-9]+\.[0-9]+\.[0-9]+)\.0$', '$1'
    if (-not $buildVersion) { throw 'The Windows executable has no product version.' }
    $package = Join-Path $root "build\Gnomegrown-$buildVersion-Windows.zip"
    # Publish the archive only once all files have been written and the game has booted.
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $temporary = Join-Path $cache ("package-" + [guid]::NewGuid().ToString('N') + '.zip')
    $zip = [IO.Compression.ZipFile]::Open($temporary, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($name in (@('Gnomegrown.exe') + $notices)) {
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, (Join-Path $output $name), $name,
                [IO.Compression.CompressionLevel]::Fastest) | Out-Null
        }
    } finally {
        $zip.Dispose()
    }
    Move-Item -LiteralPath $temporary -Destination $package -Force
    Write-Output "Windows playtest passed startup. Package is at $package"
} finally {
    $env:APPDATA = $originalAppData
    $env:LOCALAPPDATA = $originalLocalAppData
}
