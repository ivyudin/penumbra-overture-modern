# Prepare a local Win32 run directory from a separate lawful asset copy and a built executable.
# The destination must be below a build directory; this script never uses a Steam installation.
# Example:
#   .\tools\prepare-run.ps1 -AssetDirectory C:\penumbra\game -ExecutablePath C:\penumbra\build\work-vs4\Release\Penumbra.exe -OpenALSoftDll C:\OpenAL-Soft\bin\Win32\soft_oal.dll -RunDirectory C:\penumbra\build\run-work6
param(
    [Parameter(Mandatory = $true)]
    [string]$AssetDirectory,

    [Parameter(Mandatory = $true)]
    [string]$ExecutablePath,

    [Parameter(Mandatory = $true)]
    [string]$OpenALSoftDll,

    [Parameter(Mandatory = $true)]
    [string]$RunDirectory
)

$ErrorActionPreference = 'Stop'

function Resolve-Directory([string]$Path, [string]$Description) {
    $resolved = (Resolve-Path -LiteralPath $Path -ErrorAction Stop).ProviderPath
    if (-not (Test-Path -LiteralPath $resolved -PathType Container)) {
        throw "$Description is not a directory: $Path"
    }
    return $resolved.TrimEnd('\')
}

function Resolve-File([string]$Path, [string]$Description) {
    $resolved = (Resolve-Path -LiteralPath $Path -ErrorAction Stop).ProviderPath
    if (-not (Test-Path -LiteralPath $resolved -PathType Leaf)) {
        throw "$Description is not a file: $Path"
    }
    return $resolved
}

function Test-ChildPath([string]$Path, [string]$Parent) {
    return $Path.StartsWith($Parent.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)
}

$assets = Resolve-Directory $AssetDirectory 'Asset directory'
$executable = Resolve-File $ExecutablePath 'Executable'
$openALSoft = Resolve-File $OpenALSoftDll 'OpenAL Soft DLL'
$run = [IO.Path]::GetFullPath($RunDirectory).TrimEnd('\')

if ($assets -match '(?i)\\steamapps\\') {
    throw 'AssetDirectory must be a separate copy of the game, not a Steam directory.'
}
if ($run -match '(?i)\\steamapps\\') {
    throw 'RunDirectory must not be inside a Steam directory.'
}
if ($run -notmatch '(?i)(^|\\)build\\') {
    throw 'RunDirectory must be below a build directory.'
}
if ($run -ieq $assets -or (Test-ChildPath $run $assets)) {
    throw 'RunDirectory must differ from and not be inside AssetDirectory.'
}

New-Item -ItemType Directory -Path $run -Force | Out-Null
Get-ChildItem -LiteralPath $assets -Force | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $run -Recurse -Force
}
Copy-Item -LiteralPath $executable -Destination (Join-Path $run 'Penumbra.exe') -Force
Copy-Item -LiteralPath $openALSoft -Destination (Join-Path $run 'OpenAL32.dll') -Force

Write-Output "Prepared run directory: $run"
Write-Output 'OpenAL Soft is staged as OpenAL32.dll. Use the 32-bit DLL from bin\Win32.'
