[CmdletBinding()]
param(
    [string]$Preset = "mingw64-release",
    [ValidateSet("Debug", "Release")]
    [string]$Config = "Release"
)

$ErrorActionPreference = "Stop"
$RootDir = Split-Path -Parent $PSScriptRoot
$BinDir = Join-Path $RootDir "build\$Preset"

Push-Location $RootDir
try {
    & .\Build.ps1 fetch -Preset $Preset -Config $Config
    & cmake --preset $Preset -DESPLORA_HID_BUILD_SMOKE=ON
    if ($LASTEXITCODE -ne 0) { throw "CMake configure failed" }

    $buildPreset = if ($Preset -in @("msvc-x64", "msvc2026-x64")) { "$Preset-$($Config.ToLowerInvariant())" } else { $Preset }
    & cmake --build --preset $buildPreset --target esplora_hid_smoke --parallel
    if ($LASTEXITCODE -ne 0) { throw "Build failed" }

    $exe = Get-ChildItem -Path $BinDir -Filter "esplora_hid_smoke.exe" -Recurse | Select-Object -First 1
    if (-not $exe) { throw "esplora_hid_smoke.exe not found in $BinDir" }

    $env:PATH = "$(Join-Path $RootDir 'dist\msvc-latest-x86_64');$(Join-Path $RootDir 'dist\mingw64');$env:PATH"
    Write-Host "[INFO] Running smoke (press Esplora switch1 / DOWN when LED is green)..."
    & $exe.FullName
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
