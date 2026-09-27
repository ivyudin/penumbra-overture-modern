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
        throw "$Description does not match the expected DLL."
    }
}

function Assert-Unchanged($Before, [string]$Path, [string]$Description) {
    $after = Get-Fingerprint $Path
    if ($after.Length -ne $Before.Length -or $after.Sha256 -ne $Before.Sha256) {
        throw "$Description changed unexpectedly: $Path"
    }
}

$game = Resolve-Directory $GameDirectory 'Game directory'
if ($game -match '(?i)(^|\\)steamapps(\\|$)') {
    throw 'GameDirectory must not be inside a Steam directory.'
}

$gameExe = Require-File (Join-Path $game 'Penumbra.exe') 'Game executable'
$gameSdl = Join-Path $game 'SDL.dll'
$gameOriginal = Join-Path $game 'SDL.dll.original'
$gameSdl2 = Join-Path $game 'SDL2.dll'
$gameSdlTemporary = Join-Path $game 'SDL.dll.compat-removing'
$gameImage = Require-File (Join-Path $game 'SDL_image.dll') 'Existing SDL_image.dll'
$gameTtf = Require-File (Join-Path $game 'SDL_ttf.dll') 'Existing SDL_ttf.dll'

if (@(Get-Process -Name 'Penumbra' -ErrorAction SilentlyContinue).Count -ne 0) {
    throw 'Penumbra.exe is running. Close it before switching SDL DLLs.'
}
if (Test-Path -LiteralPath $gameSdlTemporary -PathType Leaf) {
    throw "Unsafe SDL state: temporary file exists: $gameSdlTemporary"
}

$imageBefore = Get-Fingerprint $gameImage
$ttfBefore = Get-Fingerprint $gameTtf
$hasSdl = Test-Path -LiteralPath $gameSdl -PathType Leaf
$hasOriginal = Test-Path -LiteralPath $gameOriginal -PathType Leaf
$hasSdl2 = Test-Path -LiteralPath $gameSdl2 -PathType Leaf
if ($hasSdl -and -not $hasOriginal -and -not $hasSdl2) {
    Show-Fingerprint 'Original game SDL.dll' (Get-Fingerprint $gameSdl)
    Show-Fingerprint 'Existing SDL_image.dll' $imageBefore
    Show-Fingerprint 'Existing SDL_ttf.dll' $ttfBefore
    Write-Output 'sdl12-compat is already disabled; no files were changed.'
    exit 0
}
if (-not ($hasSdl -and $hasOriginal -and $hasSdl2)) {
    throw "Unsafe SDL state. Expected SDL.dll, SDL.dll.original, and SDL2.dll; found SDL.dll=$hasSdl, SDL.dll.original=$hasOriginal, SDL2.dll=$hasSdl2."
}

$compat = Resolve-Directory $CompatDirectory 'sdl12-compat directory'
if ($compat -match '(?i)(^|\\)steamapps(\\|$)') {
    throw 'CompatDirectory must not be inside a Steam directory.'
}
$compatSdl = Require-File (Join-Path $compat 'SDL.dll') 'sdl12-compat SDL.dll'
$compatSdl2 = Require-File (Join-Path $compat 'SDL2.dll') 'SDL2 runtime DLL'
$expectedSdl = Get-Fingerprint $compatSdl
$expectedSdl2 = Get-Fingerprint $compatSdl2
$activeSdl = Get-Fingerprint $gameSdl
$activeSdl2 = Get-Fingerprint $gameSdl2
$originalSdl = Get-Fingerprint $gameOriginal
Assert-SameFingerprint $activeSdl $expectedSdl 'Active SDL.dll'
Assert-SameFingerprint $activeSdl2 $expectedSdl2 'Active SDL2.dll'
Show-Fingerprint 'Active compat SDL.dll' $activeSdl
Show-Fingerprint 'Active SDL2.dll' $activeSdl2
Show-Fingerprint 'Saved original SDL.dll' $originalSdl
Show-Fingerprint 'Existing SDL_image.dll' $imageBefore
Show-Fingerprint 'Existing SDL_ttf.dll' $ttfBefore

try {
    Move-Item -LiteralPath $gameSdl -Destination $gameSdlTemporary -ErrorAction Stop
    Move-Item -LiteralPath $gameOriginal -Destination $gameSdl -ErrorAction Stop
    Assert-SameFingerprint (Get-Fingerprint $gameSdl) $originalSdl 'Restored SDL.dll'
    Assert-SameFingerprint (Get-Fingerprint $gameSdlTemporary) $expectedSdl 'Temporary compat SDL.dll'
    Remove-Item -LiteralPath $gameSdlTemporary -Force -ErrorAction Stop
    Remove-Item -LiteralPath $gameSdl2 -Force -ErrorAction Stop
    Assert-Unchanged $imageBefore $gameImage 'SDL_image.dll'
    Assert-Unchanged $ttfBefore $gameTtf 'SDL_ttf.dll'
} catch {
    $failure = $_.Exception.Message
    $rollback = @()
    try {
        if (-not (Test-Path -LiteralPath $gameSdl -PathType Leaf) -and (Test-Path -LiteralPath $gameSdlTemporary -PathType Leaf)) {
            Move-Item -LiteralPath $gameSdlTemporary -Destination $gameSdl -ErrorAction Stop
        }
    } catch { $rollback += $_.Exception.Message }
    $details = if ($rollback.Count -eq 0) { 'The active game SDL.dll was preserved where possible.' } else { "Rollback needs attention: $($rollback -join ' | ')" }
    throw "sdl12-compat was not fully disabled: $failure $details"
}

Show-Fingerprint 'Restored original SDL.dll' (Get-Fingerprint $gameSdl)
Assert-Unchanged $imageBefore $gameImage 'SDL_image.dll'
Assert-Unchanged $ttfBefore $gameTtf 'SDL_ttf.dll'
Write-Output 'sdl12-compat is disabled. SDL2.dll was removed and SDL_image.dll/SDL_ttf.dll were not modified.'
