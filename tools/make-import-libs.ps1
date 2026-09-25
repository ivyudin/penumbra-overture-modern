# Создаёт локальные Win32 import-библиотеки из DLL личной копии игры: dumpbin /exports → .def → lib /def /machine:x86.
# Запускать в Developer PowerShell для Visual Studio с доступными dumpbin.exe и lib.exe:
#   .\tools\make-import-libs.ps1 -DllDirectory C:\penumbra\build\run-work -OutputDirectory C:\penumbra\build\deps-libs
# Заголовки, SDLmain/AngelScript и права на распространение DLL этот скрипт не предоставляет.
param(
    [Parameter(Mandatory = $true)]
    [string]$DllDirectory,

    [Parameter(Mandatory = $true)]
    [string]$OutputDirectory
)

$ErrorActionPreference = 'Stop'
$source = (Resolve-Path -LiteralPath $DllDirectory -ErrorAction Stop).ProviderPath
if (-not (Test-Path -LiteralPath $source -PathType Container)) {
    throw "Папка DLL не найдена: $DllDirectory"
}
$output = [IO.Path]::GetFullPath($OutputDirectory)
if ($source.TrimEnd('\') -ieq $output.TrimEnd('\')) {
    throw 'Папка результата должна отличаться от папки с DLL.'
}

$dumpbin = (Get-Command dumpbin.exe -CommandType Application -ErrorAction Stop).Source
$lib = (Get-Command lib.exe -CommandType Application -ErrorAction Stop).Source
New-Item -ItemType Directory -Path $output -Force | Out-Null

$dlls = @(Get-ChildItem -LiteralPath $source -Filter '*.dll' -File | Sort-Object Name)
if ($dlls.Count -eq 0) {
    Write-Warning "В папке $source нет DLL."
}
$ok = 0
foreach ($dll in $dlls) {
    $defPath = Join-Path $output ($dll.BaseName + '.def')
    $libPath = Join-Path $output ($dll.BaseName + '.lib')
    try {
        if ((Test-Path -LiteralPath $defPath) -or (Test-Path -LiteralPath $libPath)) {
            throw "Результат уже существует ($($dll.BaseName)); не перезаписываю файлы."
        }

        $dumpLines = @(& $dumpbin /exports $dll.FullName 2>&1)
        if ($LASTEXITCODE -ne 0) {
            throw "dumpbin /exports завершился с кодом $LASTEXITCODE`: $($dumpLines -join ' ')"
        }

        $entries = New-Object System.Collections.Generic.List[string]
        $seenOrdinals = New-Object 'System.Collections.Generic.HashSet[int]'
        $seenNames = New-Object 'System.Collections.Generic.HashSet[string]'
        $ordinalOnly = 0
        $possibleData = 0
        foreach ($line in $dumpLines) {
            $row = [regex]::Match([string]$line, '^\s*(\d+)\s+([0-9a-fA-F]+)\s+([0-9a-fA-F]{8})(?:\s+(.+?))?\s*$')
            if (-not $row.Success) { continue }
            $ordinal = [int]$row.Groups[1].Value
            $tail = $row.Groups[4].Value.Trim()
            if (-not $seenOrdinals.Add($ordinal)) {
                throw "Повторный ordinal $ordinal в выводе dumpbin."
            }

            if ($tail -eq '' -or $tail -match '^\[NONAME\]') {
                # Имена в DLL нет: даём локальное имя для линковки, но импортируем по ordinal.
                $name = "Ordinal_$ordinal"
                $entry = "$name @$ordinal NONAME"
                $ordinalOnly++
            } else {
                $name = ($tail -split '\s+', 2)[0]
                if ($name -notmatch '^[^\s=]+$') {
                    throw "Не удалось разобрать имя экспорта для ordinal $ordinal`: $tail"
                }
                $entry = "$name @$ordinal"
                if ($tail -match '\[DATA\]' -or $tail -match '^\S+\s+DATA(?:\s|$)') {
                    $entry += ' DATA'
                } elseif ($name -match '^\?\?_7|^\?\?_R[0-4]|^\?[^?].*@@3') {
                    # dumpbin /exports не помечает данные во всех DLL; MSVC mangling помогает распознать их.
                    $entry += ' DATA'
                    $possibleData++
                }
            }
            if (-not $seenNames.Add($name)) {
                throw "Повторное имя экспорта $name в $($dll.Name)."
            }
            $entries.Add($entry)
        }
        if ($entries.Count -eq 0) {
            throw 'dumpbin не нашёл экспортов (или формат вывода не распознан).'
        }

        $defLines = @("LIBRARY `"$($dll.Name)`"", 'EXPORTS') + $entries.ToArray()
        Set-Content -LiteralPath $defPath -Value $defLines -Encoding Ascii
        $libLines = @(& $lib "/def:$defPath" '/machine:x86' "/out:$libPath" 2>&1)
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $libPath)) {
            throw "lib /def не создал .lib (код $LASTEXITCODE): $($libLines -join ' ')"
        }
        Write-Output "OK $($dll.Name): $($entries.Count) экспортов; без имени: $ordinalOnly; предполагаемые DATA: $possibleData; $libPath"
        $ok++
    } catch {
        Write-Warning "НЕ УДАЛОСЬ $($dll.Name): $_"
    }
}
Write-Output "Итого: $ok из $($dlls.Count) DLL; результаты в $output."
if ($ok -ne $dlls.Count) { exit 1 }
