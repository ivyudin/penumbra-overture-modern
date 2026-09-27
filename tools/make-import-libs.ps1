# Build local Win32 import libraries from DLLs in the player's copy: dumpbin /exports -> .def -> lib /def /machine:x86.
# Run in a Developer PowerShell for Visual Studio with dumpbin.exe and lib.exe available:
#   .\tools\make-import-libs.ps1 -DllDirectory C:\penumbra\game -OutputDirectory C:\penumbra\build\deps-libs
# Pass OutputDirectory to CMake as -DPENUMBRA_IMPORT_LIBS_DIR=C:\penumbra\build\deps-libs.
# This script does not provide headers, SDLmain/AngelScript, or redistribution rights for DLLs.
param(
    [Parameter(Mandatory = $true)]
    [string]$DllDirectory,

    [Parameter(Mandatory = $true)]
    [string]$OutputDirectory
)

$ErrorActionPreference = 'Stop'
$source = (Resolve-Path -LiteralPath $DllDirectory -ErrorAction Stop).ProviderPath
if (-not (Test-Path -LiteralPath $source -PathType Container)) {
    throw "DLL directory not found: $DllDirectory"
}
$output = [IO.Path]::GetFullPath($OutputDirectory)
if ($source.TrimEnd('\') -ieq $output.TrimEnd('\')) {
    throw 'Output directory must differ from the DLL directory.'
}

$dumpbin = (Get-Command dumpbin.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$lib = (Get-Command lib.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
New-Item -ItemType Directory -Path $output -Force | Out-Null

$dlls = @(Get-ChildItem -LiteralPath $source -Filter '*.dll' -File | Sort-Object Name)
if ($dlls.Count -eq 0) {
    Write-Warning "No DLLs in $source."
}
$ok = 0
foreach ($dll in $dlls) {
    $defPath = Join-Path $output ($dll.BaseName + '.def')
    $libPath = Join-Path $output ($dll.BaseName + '.lib')
    try {
        if ((Test-Path -LiteralPath $defPath) -or (Test-Path -LiteralPath $libPath)) {
            throw "Output already exists ($($dll.BaseName)); not overwriting files."
        }

        $dumpLines = @(& $dumpbin /exports $dll.FullName 2>&1)
        if ($LASTEXITCODE -ne 0) {
            throw "dumpbin /exports exited with code $LASTEXITCODE`: $($dumpLines -join ' ')"
        }

        $entries = New-Object System.Collections.Generic.List[string]
        $seenOrdinals = New-Object 'System.Collections.Generic.HashSet[int]'
        $seenNames = New-Object 'System.Collections.Generic.HashSet[string]'
        $ordinalOnly = New-Object System.Collections.Generic.List[int]
        $possibleData = 0
        foreach ($line in $dumpLines) {
            $row = [regex]::Match([string]$line, '^\s*(\d+)\s+([0-9a-fA-F]+)\s+([0-9a-fA-F]{8})(?:\s+(.+?))?\s*$')
            if (-not $row.Success) { continue }
            $ordinal = [int]$row.Groups[1].Value
            $tail = $row.Groups[4].Value.Trim()
            if (-not $seenOrdinals.Add($ordinal)) {
                throw "Duplicate ordinal $ordinal in dumpbin output."
            }

            if ($tail -eq '' -or $tail -match '^\[NONAME\]') {
                $ordinalOnly.Add($ordinal)
                continue
            }

            $name = ($tail -split '\s+', 2)[0]
            if ($name -notmatch '^[^\s=]+$') {
                throw "Cannot parse export name for ordinal $ordinal`: $tail"
            }
            $entry = $name
            if ($tail -match '\[DATA\]' -or $tail -match '^\S+\s+DATA(?:\s|$)') {
                $entry += ' DATA'
            } elseif ($name -match '^\?\?_7|^\?\?_R[0-4]|^\?[^?].*@@3') {
                # dumpbin /exports does not mark data in every DLL; MSVC mangling helps detect it.
                $entry += ' DATA'
                $possibleData++
            }
            if (-not $seenNames.Add($name)) {
                throw "Duplicate export name $name in $($dll.Name)."
            }
            $entries.Add($entry)
        }
        if ($ordinalOnly.Count -ne 0) {
            throw "DLL has ordinal-only exports ($($ordinalOnly -join ', ')); no import library was generated because they cannot be imported by name."
        }
        if ($entries.Count -eq 0) {
            throw 'dumpbin found no exports (or the output format was not recognized).'
        }

        $defLines = @("LIBRARY `"$($dll.Name)`"", 'EXPORTS') + $entries.ToArray()
        Set-Content -LiteralPath $defPath -Value $defLines -Encoding Ascii
        $libLines = @(& $lib "/def:$defPath" '/machine:x86' "/out:$libPath" 2>&1)
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $libPath)) {
            throw "lib /def did not create .lib (code $LASTEXITCODE): $($libLines -join ' ')"
        }
        Write-Output "OK $($dll.Name): $($entries.Count) exports; ordinal-only: $($ordinalOnly.Count); possible DATA: $possibleData; $libPath"
        $ok++
    } catch {
        Write-Warning "FAILED $($dll.Name): $_"
    }
}
Write-Output "Total: $ok of $($dlls.Count) DLLs; output in $output."
if ($ok -ne $dlls.Count) { exit 1 }
