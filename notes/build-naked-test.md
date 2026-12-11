# Пробная сборка NakedPenumbra

Дата проверки: 20.09.2026

## Цель и границы эксперимента

Проверена сборка копии `NakedPenumbra` с исходными игровыми ассетами из `C:\penumbra\game`. Каталог `C:\penumbra\forks\NakedPenumbra` не изменялся: исходники были скопированы в `C:\penumbra\build\naked-test` без каталога `.git`.

Игра не запускалась. Проверена только сборка и подготовлена папка, которую можно отдельно запустить вручную.

## Среда и команда сборки

- Visual Studio Community 2026;
- MSBuild: `18.10.1-1.26427.6+3cd27c13e`;
- MSVC toolset: `14.51.36231` (v145);
- Windows SDK: `10.0.26100.0`;
- конфигурация: только `Release|x86` (внутри проектов это `Release|Win32`);
- MSBuild найден через `vswhere.exe`;
- полный диагностический лог: `C:\penumbra\build\naked-test-build.log`.

Итоговая команда:

```text
MSBuild.exe NakedPenumbra.sln /t:Rebuild /p:Configuration=Release /p:Platform=x86 /m:1 /v:diag /nologo
```

Сборка выполнялась последовательно (`/m:1`). Это важно для данного solution: при параллельной сборке линкер иногда начинал собирать `PenumbraOverture` до появления библиотек `HPL1.lib` и `OALWrapper.lib`. Это не изменение исходников и не изменение игровой логики.

## Результат

Полный повторный `Rebuild` завершился успешно:

- ошибок: **0**;
- предупреждений по итоговой сводке MSBuild: **46**;
- создан исполняемый файл:
  `C:\penumbra\build\naked-test\Engine\Binaries\Win32\Release\PenumbraOverture.exe`;
- также созданы статические библиотеки `HPL1.lib` и `OALWrapper.lib` в том же каталоге `Release`.

SHA-256 собранного файла `PenumbraOverture.exe`:

```text
6d5771cabbcc451b0f6ce1b9f2b54186d47482d39eabab31be8a3f0335a092d8
```

### Что произошло при первых попытках

1. Первый вызов из Git Bash неправильно обработал аргументы MSBuild как пути Windows. MSBuild получил искажённые параметры и завершился с `MSB1008`. Повторный вызов с `MSYS_NO_PATHCONV=1` устранил только эту проблему.
2. При обычной многопоточной сборке (`/m`) solution столкнулся с гонкой порядка проектов и завершился с `LNK1181` для `HPL1.lib`. Повторный вызов с `/m:1` устранил гонку.
3. После этого выполнен полный `Rebuild`, а не только инкрементальная сборка. Именно его результат приведён выше.

## Правки

**Правок исходников и project-файлов: 0.**

Не менялись игровая логика, физика Newton Game Dynamics, рендер, параметры игры, исходные `#include`, конструкции C++ или пути в коде. Для успешной сборки потребовалась только последовательная командная сборка (`/m:1`) и корректная передача параметров из Git Bash (`MSYS_NO_PATHCONV=1`).

## Предупреждения

В финальной сводке MSBuild указано 46 предупреждений и 0 ошибок. Основные типы:

- `C4018` — сравнение знаковых и беззнаковых величин;
- `C4244` — возможная потеря данных при преобразовании типов, в том числе при преобразованиях числовых типов Ogg/Vorbis и `double` в `float`;
- `MSB8028` — несколько проектов используют общий промежуточный каталог `..\..\Intermediate\Win32\Release\`;
- `LNK4099` — в объектных файлах библиотеки AngelScript указаны отсутствующие PDB-файлы; линкер продолжил работу без отладочной информации.

Повторяющиеся строки в диагностическом логе не считаются отдельными уникальными предупреждениями; авторитетное число — итог MSBuild: 46.

## Подготовленная папка запуска

Подготовлен каталог:

```text
C:\penumbra\build\run-naked
```

В него полностью скопировано содержимое `C:\penumbra\game`. Исполняемые файлы расположены так:

| Файл | Что это | SHA-256 |
|---|---|---|
| `Penumbra_steam.exe` | исходный Steam EXE, сохранённый под новым именем | `95acb863441a17e701af2cd1b1ef301c55c1ac620269a167275580eb6954a448` |
| `Penumbra.exe` | собранный `PenumbraOverture.exe` | `6d5771cabbcc451b0f6ce1b9f2b54186d47482d39eabab31be8a3f0335a092d8` |

Собранный `Penumbra.exe` побайтно совпадает с финальным EXE из каталога сборки. Он намеренно не совпадает с оригинальным Steam EXE, который сохранён отдельно.

### DLL

Сравнение выполнено по SHA-256. Полный манифест с хешами находится в `C:\penumbra\build\run-naked-dll-compare.txt`.

Следующие DLL уже были в Steam-копии и побайтно совпали с DLL из SDK; они оставлены без замены:

- `Newton.dll` — совпадает;
- `SDL.dll` — совпадает;
- `SDL_image.dll` — совпадает;
- `SDL_ttf.dll` — совпадает;
- `alut.dll` — совпадает;
- `cg.dll` — совпадает;
- `cgGL.dll` — совпадает;
- `jpeg.dll` — совпадает;
- `libogg.dll` — совпадает;
- `libpng13.dll` — совпадает;
- `libtheora.dll` — совпадает;
- `libvorbis.dll` — совпадает;
- `libvorbisfile.dll` — совпадает;
- `zlib1.dll` — совпадает.

В Steam-копии отсутствовала только:

- `fltkdll.dll` — добавлена из SDK; SHA-256 добавленного файла:
  `effcbd9ad560cccbc6f3e5a335d09a5d01874f7d787ecb5e210995cbb3d6eac8`.

Таким образом, из DLL поверх исходной Steam-копии добавлена только `fltkdll.dll`; совпавшие DLL не перезаписывались. Исходные ассеты игры в `C:\penumbra\game` не изменялись.

## Пути настроек, логов и сохранений

Код получает пользовательский каталог Windows через `SHGetFolderPath` с `CSIDL_PERSONAL | CSIDL_FLAG_CREATE`. Для Windows используются следующие пути (`%USERPROFILE%\Documents` — фактический каталог документов текущего пользователя):

- настройки игры:
  `%USERPROFILE%\Documents\Penumbra Overture\Episode1\settings.cfg`;
- основной лог HPL:
  `%USERPROFILE%\Documents\Penumbra Overture\Episode1\hpl.log`;
- лог обновлений:
  `%USERPROFILE%\Documents\Penumbra Overture\Episode1\hpl_update.log`;
- корень сохранений:
  `%USERPROFILE%\Documents\Penumbra Overture\Episode1\save\`;
- автоматические сохранения:
  `%USERPROFILE%\Documents\Penumbra Overture\Episode1\save\auto\`;
- точечные/checkpoint-сохранения:
  `%USERPROFILE%\Documents\Penumbra Overture\Episode1\save\spot\`;
- избранные сохранения:
  `%USERPROFILE%\Documents\Penumbra Overture\Episode1\save\favorite\`.

Файл конфигурации игры `config/game.cfg` не является пользовательским сохранением: это относительный путь от рабочей папки игры, то есть ожидаемый файл находится в:

```text
C:\penumbra\build\run-naked\config\game.cfg
```

В OALWrapper предусмотрен отдельный лог `OAL.log`; если OAL-логирование включено, его путь:

```text
%USERPROFILE%\Documents\OAL.log
```

## Ограничения результата

Игра намеренно не запускалась, поэтому этим экспериментом не проверены фактическая совместимость с драйвером OpenGL, звук, графика, загрузка уровней, Newton во время игры и чтение/запись сохранений. Для ручной проверки следует запускать `C:\penumbra\build\run-naked\Penumbra.exe`, а не оригинальный Steam-файл.
