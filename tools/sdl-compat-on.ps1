[CmdletBinding()]
param(
    [string]$GameDirectory = 'C:\penumbra\game',
    [string]$CompatDirectory = 'C:\penumbra\deps\sdl12-compat\win32'
)

$ErrorActionPreference = 'Stop'

function Resolve-Directory([string]$Path, [string]$Description) {
    if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
        throw "$Description not found: $Path"
    }
    return (Resolve-Path -LiteralPath $Path -ErrorAction Stop).ProviderPath.TrimEnd('\')
}

function Require-File([string]$Path, [string]$Description) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "$Description not found: $Path"
    }
    return (Resolve-Path -LiteralPath $Path -ErrorAction Stop).ProviderPath
}

function Get-Fingerprint([string]$Path) {
    $item = Get-Item -LiteralPath $Path -ErrorAction Stop
    return [pscustomobject]@{
        Path = $item.FullName
        Length = $item.Length
        Sha256 = (Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256 -ErrorAction Stop).Hash.ToLowerInvariant()
    }
}

function Show-Fingerprint([string]$Label, $Fingerprint) {
    Write-Output "$($Label): $($Fingerprint.Path)"
    Write-Output "  Size: $($Fingerprint.Length) bytes"
    Write-Output "  SHA-256: $($Fingerprint.Sha256)"
}

function Assert-SameFingerprint($Actual, $Expected, [string]$Description) {
    if ($Actual.Length -ne $Expected.Length -or $Actual.Sha256 -ne $Expected.Sha256) {
        throw "$Description does not match the external verified DLL."
    }
}

function Assert-Unchanged($Before, [string]$Path, [string]$Description) {
    $after = Get-Fingerprint $Path
    if ($after.Length -ne $Before.Length -or $after.Sha256 -ne $Before.Sha256) {
        throw "$Description changed unexpectedly: $Path"
    }
}

function Remove-KnownCopy([string]$Path, $Expected, [string]$Description) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        return
    }
    $actual = Get-Fingerprint $Path
    Assert-SameFingerprint $actual $Expected $Description
    Remove-Item -LiteralPath $Path -Force -ErrorAction Stop
}

$game = Resolve-Directory $GameDirectory 'Game directory'
$compat = Resolve-Directory $CompatDirectory 'sdl12-compat directory'
if ($game -match '(?i)(^|\\)steamapps(\\|$)' -or $compat -match '(?i)(^|\\)steamapps(\\|$)') {
    throw 'GameDirectory and CompatDirectory must not be inside a Steam directory.'
}

$gameExe = Require-File (Join-Path $game 'Penumbra.exe') 'Game executable'
$gameSdl = Join-Path $game 'SDL.dll'
$gameOriginal = Join-Path $game 'SDL.dll.original'
$gameSdl2 = Join-Path $game 'SDL2.dll'
$gameImage = Require-File (Join-Path $game 'SDL_image.dll') 'Existing SDL_image.dll'
$gameTtf = Require-File (Join-Path $game 'SDL_ttf.dll') 'Existing SDL_ttf.dll'
$compatSdl = Require-File (Join-Path $compat 'SDL.dll') 'sdl12-compat SDL.dll'
$compatSdl2 = Require-File (Join-Path $compat 'SDL2.dll') 'SDL2 runtime DLL'

if (@(Get-Process -Name 'Penumbra' -ErrorAction SilentlyContinue).Count -ne 0) {
    throw 'Penumbra.exe is running. Close it before switching SDL DLLs.'
}

$expectedSdl = Get-Fingerprint $compatSdl
$expectedSdl2 = Get-Fingerprint $compatSdl2
$imageBefore = Get-Fingerprint $gameImage
$ttfBefore = Get-Fingerprint $gameTtf
Show-Fingerprint 'External sdl12-compat SDL.dll' $expectedSdl
Show-Fingerprint 'External SDL2.dll' $expectedSdl2
Show-Fingerprint 'Existing SDL_image.dll' $imageBefore
Show-Fingerprint 'Existing SDL_ttf.dll' $ttfBefore

$hasSdl = Test-Path -LiteralPath $gameSdl -PathType Leaf
$hasOriginal = Test-Path -LiteralPath $gameOriginal -PathType Leaf
$hasSdl2 = Test-Path -LiteralPath $gameSdl2 -PathType Leaf
if ($hasSdl -and $hasOriginal -and $hasSdl2) {
    Assert-SameFingerprint (Get-Fingerprint $gameSdl) $expectedSdl 'Active SDL.dll'
    Assert-SameFingerprint (Get-Fingerprint $gameSdl2) $expectedSdl2 'Active SDL2.dll'
    Assert-Unchanged $imageBefore $gameImage 'SDL_image.dll'
    Assert-Unchanged $ttfBefore $gameTtf 'SDL_ttf.dll'
    Write-Output 'sdl12-compat is already enabled; no files were changed.'
    exit 0
}
if (-not $hasSdl -or $hasOriginal -or $hasSdl2) {
    throw "Unsafe SDL state. Expected SDL.dll only; found SDL.dll=$hasSdl, SDL.dll.original=$hasOriginal, SDL2.dll=$hasSdl2."
}

$originalBefore = Get-Fingerprint $gameSdl
Show-Fingerprint 'Original game SDL.dll' $originalBefore
try {
    Move-Item -LiteralPath $gameSdl -Destination $gameOriginal -ErrorAction Stop
    Copy-Item -LiteralPath $compatSdl -Destination $gameSdl -ErrorAction Stop
    Copy-Item -LiteralPath $compatSdl2 -Destination $gameSdl2 -ErrorAction Stop
    Assert-SameFingerprint (Get-Fingerprint $gameSdl) $expectedSdl 'Copied SDL.dll'
    Assert-SameFingerprint (Get-Fingerprint $gameSdl2) $expectedSdl2 'Copied SDL2.dll'
    Assert-Unchanged $imageBefore $gameImage 'SDL_image.dll'
    Assert-Unchanged $ttfBefore $gameTtf 'SDL_ttf.dll'
} catch {
    $failure = $_.Exception.Message
    $rollback = @()
    try { Remove-KnownCopy $gameSdl2 $expectedSdl2 'Rollback SDL2.dll' } catch { $rollback += $_.Exception.Message }
    try { Remove-KnownCopy $gameSdl $expectedSdl 'Rollback SDL.dll' } catch { $rollback += $_.Exception.Message }
    try {
        if (-not (Test-Path -LiteralPath $gameSdl -PathType Leaf) -and (Test-Path -LiteralPath $gameOriginal -PathType Leaf)) {
            Move-Item -LiteralPath $gameOriginal -Destination $gameSdl -ErrorAction Stop
        }
    } catch { $rollback += $_.Exception.Message }
    $details = if ($rollback.Count -eq 0) { 'Rollback restored the original SDL.dll.' } else { "Rollback needs attention: $($rollback -join ' | ')" }
    throw "sdl12-compat was not enabled: $failure $details"
}

Show-Fingerprint 'Active compat SDL.dll' (Get-Fingerprint $gameSdl)
Show-Fingerprint 'Active SDL2.dll' (Get-Fingerprint $gameSdl2)
Show-Fingerprint 'Preserved SDL.dll.original' (Get-Fingerprint $gameOriginal)
Write-Output 'sdl12-compat is enabled. SDL_image.dll and SDL_ttf.dll were not modified.'
