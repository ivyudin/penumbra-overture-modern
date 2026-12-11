# Сборка рабочего дерева Penumbra: Overture

Дата: 25 сентября 2026 года. Исходное дерево: `C:\penumbra\work`; изменения сохранены в его отдельном worktree `C:\penumbra\work\.claude\worktrees\build-cmake-oalwrapper`, ветка `worktree-build-cmake-oalwrapper`. Каталоги `ref`, `forks`, `game` и папка игры Steam не изменялись. Программы и пакеты не устанавливались; физика Newton не заменялась и не переписывалась.

## OALWrapper и OpenAL

Официальный репозиторий Frictional Games `https://github.com/FrictionalGames/OALWrapper` клонирован в `C:\penumbra\ref\OALWrapper` (ревизия `668ad1f2ae88241d244a171388e929991a97de30`, лицензия zlib-style). Это действие выполнено по прямому указанию задачи; после клонирования `ref` не редактировался. Заголовки API `include/OALWrapper/*.h` официального репозитория побайтово совпадают с заголовками копии NakedPenumbra. При одинаковом API выбран официальный вариант: его исходники и история внесены в `work/oalwrapper` через `git subtree`.

Движок фактически обращается к `OAL_Init`, `OAL_Close`, `OAL_Update`, `OAL_SetRollOffFactor`, `OAL_SetDistanceModel`, `OAL_SetupLogging`; `OAL_Sample_Load/Play/Unload`, `OAL_Stream_Load/Play/Unload`; `OAL_Source_Stop/SetPaused/SetPitch/SetLoop/SetAttributes/SetPriority/SetVolume/IsPlaying/GetElapsedTime/GetPriority/GetTotalTime/IsBufferUnderrun`; `OAL_Listener_SetAttributes/SetMasterVolume`, `OAL_Effect_Reverb_Create`, `OAL_EffectSlot_AttachEffect/SetAutoAdjust/SetGain`, а также к API реверберации и фильтров, типам `cOAL_*` и перечислениям `OAL_FREE`, `eOAL_DistanceModel_None`, `eOALFilterType_LowPass`, `eOAL_LogOutput_File`, `eOAL_LogVerbose_High`. Токены `OAL_SetLoggingEnabled`, `OAL_UpdateEffectSlots`, `OAL_Source_SetMinMaxDistance`, `OAL_Source_SetPositionRelative` встречены в комментариях, а не как активные вызовы. Сравнение заголовков подтверждает соответствие используемого API обеим версиям.

Четыре заголовка OpenAL `al.h`, `alc.h`, `alext.h`, `efx.h` из официального `include/AL` побайтово совпадают с `SDK/Include/AL` NakedPenumbra: технически их можно заменить без изменения заголовочного API. Другие зависимости по-прежнему требуют каталог `SDK/Include`. Исходный `oalwrapper/CMakeLists.txt` не импортирован: он рассчитан на Linux/SDL2; из него взяты список из 23 исходных `.cpp` и полезная логика, но конфигурация написана заново под Windows/Win32.

## Изменения и коммиты

| Коммит | Содержание |
|---|---|
| `fc2b352` | Импорт официального OALWrapper с историей без его CMakeLists.txt |
| `ca3a732` | А1: `GraphicsDrawer.h`, `const` компаратора |
| `ce1fc63` | А2: `GraphicsDrawer.cpp`, `const` определения |
| `2ca7fd6` | А3: `Renderer2D.h`, `const` двух компараторов |
| `d745703` | А4: `Renderer2D.cpp`, `const` двух определений и локальные вершины вместо адресов временных объектов |
| `b6ccc89` | А5: `GuiSet.h`, `const` компаратора |
| `eadadde` | А6: `GuiSet.cpp`, `const` определения |
| `268cc36` | А7: `game/StdAfx.h`, явный `#include <functional>` |
| `41cc690` | Собственная корневая конфигурация `CMakeLists.txt` |
| `750b59a` | А8: явный `NULL` вместо `false` для результата типа `iSoundChannel*`; правка переклассифицирована из Б в А после ошибки MSVC 19.51 |
| `862bcc7` | А9: пробелы между строковыми литералами и макросами версии после ошибок C3680/C3688 MSVC 19.51 |

Каждая А-правка сделана в своём отдельном коммите и только в указанном файле. Перед А4 проверено `engine/sources/impl/LowLevelGraphicsSDL.cpp`: `AddVertexToBatch(const cVertex*)` сразу копирует все компоненты вершины в `mpVertexArray` и не хранит адрес, поэтому локальные `tmp1`–`tmp5` безопасны. Дополнительные совместимые правки А8 и А9 описаны в отдельном разделе `notes/naked-diff.md`.

## Конфигурация

Команда:

```text
cmake -S C:/penumbra/work/.claude/worktrees/build-cmake-oalwrapper -B C:/penumbra/build/work-vs -G "Visual Studio 18 2026" -A Win32 -DPENUMBRA_DEPS_DIR=C:/penumbra/forks/NakedPenumbra/Engine/SDK
```

Сконфигурировано успешно: CMake 4.3.1-msvc1, MSVC 19.51.36257.0, MSBuild 18.10.1, Windows SDK 10.0.26100.0. `PENUMBRA_DEPS_DIR` — обязательная cache-переменная без значения по умолчанию; проверяется наличие `Include` и `Libraries`. Проверочные конфигурации для x64 и без переменной завершились предусмотренными понятными `FATAL_ERROR`; x64 отвергается, так как Newton 1.x здесь доступен только в 32-битной DLL.

Цели: статические `hpl1`, `oalwrapper` и `WIN32`-приложение `PenumbraOverture` с выходным именем `Penumbra.exe`. Наборы исходников соответствуют Windows-проектам NakedPenumbra: 231 файл движка, 23 файла OALWrapper, 59 файлов игры. `engine/sources/impl/platform/posix.cpp` оставлен в репозитории, но исключён из Win32-цели. `SDLMain.m`, тесты и инструменты в цель не входят. Проверка количеств останавливает конфигурацию при изменении наборов файлов.

C++14 закреплён явно. Для Release генерируются `WIN32`, `NDEBUG`, `_WINDOWS`, `_CRT_SECURE_NO_WARNINGS` (а также `_MBCS` для MultiByte); `DEBUG` не задан. Сгенерированный проект подтверждает `stdcpp14`, `MultiThreadedDLL` (`/MD`), `CharacterSet=MultiByte`, `SubSystem=Windows`, `ConformanceMode=true` (`/permissive-`). Указаны `/W3`, `/sdl-`, `/Gy-`, `/Oi-`, `/GL-`; предкомпилированные заголовки отключены. В `CMakeLists.txt` нет абсолютных путей к SDK или рабочему дереву: SDK передаётся через cache-переменную.

Для линковки перечислены статические `hpl1`, `oalwrapper`; из SDK — `SDL.lib`, `SDLmain.lib`, `SDL_image.lib`, `SDL_ttf.lib`, `newton.lib`, `angelscript.lib`, `cg.lib`, `cgGL.lib`, `glaux.lib`, `OpenAL32.lib`, `libogg.lib`, `libtheora.lib`, `libvorbis.lib`, `libvorbisfile.lib`; системные — `opengl32`, `glu32`, `wsock32`, `comctl32` и стандартные библиотеки Windows, добавляемые MSVC. Каталог `SDK/Libraries` также доступен старым `#pragma comment(lib, ...)`. `fltk.lib` **не добавлена** и фактическая линковка подтвердила, что она для этой конфигурации не нужна.

## Результат Release-сборки

Команда:

```text
cmake --build C:/penumbra/build/work-vs --config Release --parallel 4
```

Журналы:

- `C:\penumbra\build\work-build.log` — первоначальная частичная сборка, остановленная на Б1;
- `C:\penumbra\build\work-build-20260925.log` — сборка после А8, остановленная на ошибках строковых макросов А9;
- `C:\penumbra\build\work-build-20260925-2.log` — итоговая успешная сборка после А9.

Первый запуск остановился на:

```text
engine/sources/sound/SoundHandler.cpp(289,11): error C2440:
return: невозможно преобразовать "bool" в "hpl::iSoundChannel *"
```

После разрешённой пользователем правки А8 `oalwrapper.lib` и `hpl1.lib` были собраны, но компиляция игры остановилась на исходной записи в `game/Init.cpp`:

```text
game/Init.cpp(456,33): error C3680
game/Init.cpp(456,63): error C3680
game/Init.cpp(456,6): error C3688
```

Причиной было отсутствие пробелов в конструкции вроде `"Initializing "PRODUCT_NAME`. А9 добавила только пробелы между литералами и макросами; текст сообщения не изменился.

Итоговый журнал `work-build-20260925-2.log` завершился с кодом 0. Собраны все три требуемых артефакта:

```text
C:\penumbra\build\work-vs\Release\oalwrapper.lib
C:\penumbra\build\work-vs\Release\hpl1.lib
C:\penumbra\build\work-vs\Release\Penumbra.exe
```

В итоговом журнале нет ошибок и строк `warning C...`. Есть одно информационное сообщение линкера: объект `angelscript.lib(as_scriptengine.obj)` собран с `/GL`, поэтому линкер автоматически перезапустил линковку с `/LTCG` и предложил добавить `/LTCG` для ускорения. Это не ошибка; настройки сборки менять не стали.

В первоначальной частичной сборке обнаружены 13 самостоятельных предупреждений: `C4018` — 5, `C4244` — 8. Строки контекста одного шаблонного `C4244` в `Vector3.h` не считаются отдельными предупреждениями. В промежуточном журнале после А8 также были два предупреждения `C4018` в `game/MainMenu.cpp:1174` и `game/MainMenu.cpp:1186`; после А9 итоговая пересборка завершилась без строк предупреждений. Суммарно по всем реально скомпилированным исходникам за последовательность запусков зафиксировано 15 независимых предупреждений: `C4018` — 7 и `C4244` — 8. Они не блокируют сборку и не исправлялись, поскольку такие изменения могли бы затронуть поведение.

## Папка для запуска и проверка DLL

Создана папка:

```text
C:\penumbra\build\run-work
```

Она сделана копированием `C:\penumbra\game`; исходная папка `game` не изменялась. В копии исходный exe переименован:

```text
C:\penumbra\build\run-work\Penumbra.exe
→ C:\penumbra\build\run-work\Penumbra_steam.exe
```

Затем в папку скопирован новый файл:

```text
C:\penumbra\build\work-vs\Release\Penumbra.exe
→ C:\penumbra\build\run-work\Penumbra.exe
```

Размеры файлов: новый `Penumbra.exe` — 3 616 768 байт, сохранённый исходный exe — 3 104 768 байт. Дополнительные DLL в `run-work` не копировались.

Проверка выполнена командой `dumpbin /DEPENDENTS` для `C:\penumbra\build\run-work\Penumbra.exe`. Полный исходный результат сохранён в `C:\penumbra\build\penumbra-dependents.txt`. Прямые зависимости нового exe:

```text
SDL.dll
SDL_image.dll
SDL_ttf.dll
Newton.dll
cg.dll
cgGL.dll
OpenAL32.dll
libvorbisfile.dll
OPENGL32.dll
GLU32.dll
KERNEL32.dll
USER32.dll
SHELL32.dll
MSVCP140.dll
VCRUNTIME140.dll
api-ms-win-crt-math-l1-1-0.dll
api-ms-win-crt-string-l1-1-0.dll
api-ms-win-crt-stdio-l1-1-0.dll
api-ms-win-crt-utility-l1-1-0.dll
api-ms-win-crt-time-l1-1-0.dll
api-ms-win-crt-convert-l1-1-0.dll
api-ms-win-crt-runtime-l1-1-0.dll
api-ms-win-crt-filesystem-l1-1-0.dll
api-ms-win-crt-heap-l1-1-0.dll
api-ms-win-crt-locale-l1-1-0.dll
```

Это список прямых импортов `Penumbra.exe`; зависимости самих DLL (например, `SDL.dll` или `Newton.dll`) этим вызовом не раскрываются. Игра после сборки не запускалась, поэтому проверены компиляция, линковка, состав папки и импорты, но не фактический запуск.

## Итог

Release Win32-сборка завершена успешно. `fltk.lib` не потребовалась. `run-work` подготовлена, исходный exe сохранён под именем `Penumbra_steam.exe`, новый exe установлен как `Penumbra.exe`, а фактический список прямых DLL импортов сохранён отдельным файлом. В рабочем worktree удалены временные копии инструментов, использованные для анализа; они в Git не добавлялись.
