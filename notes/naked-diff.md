# Отличия NakedPenumbra от оригинальных исходников

Дата проверки: 20 сентября 2026 года.

## 1. Объект и методика

Сравнивались:

- оригинальный движок: `C:\penumbra\ref\HPL1Engine`;
- оригинальная игра: `C:\penumbra\ref\PenumbraOverture`;
- форк: `C:\penumbra\forks\NakedPenumbra`.

Форк использует не отдельный каталог только для игры, а новое дерево:

```text
Engine/Sources/HPL1/HPL/...
Engine/Sources/PenumbraOverture/PenumbraOverture/...
```

Поэтому сначала выполнялось сопоставление файлов с учётом структурных преобразований. При сравнении текста не учитывались отличия, которые сами по себе не меняют содержание программы:

- абсолютные и относительные пути;
- регистр каталогов и имён файлов;
- CRLF против LF;
- пробелы и пустые строки;
- изменение include-пути, вызванное только переименованием каталога.

После такой нормализации в коде движка найдено 8 изменённых файлов и 1 удалённый POSIX-файл. В исходниках игры найдено 4 текстово отличающихся файла; во всех 123 исходных парах пропусков нет.

Категории:

- **А — совместимость с современным компилятором.** Правка нужна для корректного разбора или компиляции старого кода. Ожидаемая ошибка MSVC ниже является статическим прогнозом: сборка в рамках этой работы не выполнялась.
- **Б — косметика или переименование.** Текст меняется, но доказанного изменения поведения нет.
- **В — изменение поведения.** Меняется наблюдаемое поведение программы либо набор поддерживаемых платформ.
- **Г — не удалось уверенно определить.** В найденном наборе отличий таких случаев нет.

Подсчёт ниже ведётся по файлам, а не по отдельным строкам. Когда в одном файле несколько связанных правок, файл считается один раз.

## 2. Таблица переименований и перемещений

### 2.1. Движок

| Оригинал | NakedPenumbra | Что произошло |
|---|---|---|
| `HPL1Engine/include/...` | `Engine/Sources/HPL1/HPL/...` | Заголовки перенесены в единое дерево исходников HPL. |
| `HPL1Engine/sources/...` | `Engine/Sources/HPL1/HPL/...` | Исходники перенесены под проект `HPL1`. |
| `sources/impl` | `HPL/Implementation` | Переименование каталога; заодно изменён регистр и расширен смысл имени. |
| `sources/impl/platform` | `HPL/Implementation/Platform` | Переименование платформенного подкаталога. |
| `sources/tinyXML` | `HPL/Implementation/TinyXML` | Переименование каталога с изменением регистра. |
| `hpl.h` | `HPL.h` | Переименование заголовка с изменением регистра. |
| `GameTypes.cpp`, `GameTypes.h` | `EngineTypes.cpp`, `EngineTypes.h` | Переименование, чтобы не путать типы движка с типами игры. |
| `ai` | `AI` | Изменение регистра. |
| `gui` | `GUI` | Изменение регистра. |
| `graphics` | `Graphics` | Изменение регистра. |
| `game` | `Game` | Изменение регистра. |
| `haptic` | `Haptic` | Изменение регистра. |
| `input` | `Input` | Изменение регистра. |
| `math` | `Math` | Изменение регистра. |
| `physics` | `Physics` | Изменение регистра. |
| `resources` | `Resources` | Изменение регистра. |
| `scene` | `Scene` | Изменение регистра. |
| `sound` | `Sound` | Изменение регистра. |
| `system` | `System` | Изменение регистра. |
| `sources/impl/platform/posix.cpp` | отсутствует | POSIX-реализация удалена из форка. Это единственное найденное удаление исходного файла движка. |

Путь `OALWrapper` в NakedPenumbra вынесен в отдельный проект `Engine/Sources/OALWrapper`; изменения include вида `impl/...` → `implementation/...` и аналогичные изменения регистра не считаются самостоятельными содержательными правками.

### 2.2. Игра

| Оригинал | NakedPenumbra | Что произошло |
|---|---|---|
| `PenumbraOverture/<file>` | `Engine/Sources/PenumbraOverture/PenumbraOverture/<file>` | Все 123 исходных `.cpp/.h` помещены в каталог проекта. |
| `Penumbra.sln`, `Penumbra.vcproj` | `PenumbraOverture.sln`, `PenumbraOverture.vcxproj` | Старые файлы проекта заменены проектами нового формата. |
| `#include "impl/..."` | `#include "implementation/..."` | Изменение include-пути из-за переименования каталога движка. |
| `GameEntity.cpp` | тот же файл в новом каталоге | Заголовок собственного класса перенесён ниже остальных include. |

Файл `SDLMain.m` из оригинального списка не был включён в Windows-проект NakedPenumbra; это файл Objective-C для старого macOS-пути, а не обнаруженная правка игрового C++-кода.

## 3. Реальные отличия движка HPL1

Пути ниже приведены относительно соответствующего оригинала и NakedPenumbra.

### А1. Компаратор буферов: `const` в объявлении

- Оригинал: `include/graphics/GraphicsDrawer.h:57`.
- Naked: `Engine/Sources/HPL1/HPL/Graphics/GraphicsDrawer.h`.

```cpp
// Было
bool operator()(const cGfxBufferObject& aObjectA,const cGfxBufferObject& aObjectB);

// Стало
bool operator()(const cGfxBufferObject& aObjectA,const cGfxBufferObject& aObjectB) const;
```

**Категория: А.** `cGfxBufferCompare` используется как компаратор `std::multiset`. Современная стандартная библиотека может вызывать его через `const`-экземпляр. Ожидаемая диагностика MSVC — ошибка вызова неконстантного `operator()` у const-компаратора (формулировка зависит от версии STL, обычно сообщение о потере `const`-квалификаторов). Уверенность: **высокая**.

### А2. Компаратор буферов: определение `const`

- Оригинал: `sources/graphics/GraphicsDrawer.cpp:77`.
- Naked: `Engine/Sources/HPL1/HPL/Graphics/GraphicsDrawer.cpp`.

```cpp
// Было
bool cGfxBufferCompare::operator()(const cGfxBufferObject& aObjectA,const cGfxBufferObject& aObjectB)

// Стало
bool cGfxBufferCompare::operator()(const cGfxBufferObject& aObjectA,const cGfxBufferObject& aObjectB) const
```

**Категория: А.** Объявление и определение должны совпадать; это парная часть предыдущей правки. Ожидаемая причина ошибки та же — вызов компаратора из const-контекста STL. Уверенность: **высокая**.

### А3. Компараторы 2D-рендера: `const` в заголовке

- Оригинал: `include/graphics/Renderer2D.h:51, 58`.
- Naked: `Engine/Sources/HPL1/HPL/Graphics/Renderer2D.h`.

```cpp
// Было
bool operator()(const cRenderObject2D &aObjectA,const cRenderObject2D &aObjectB);

// Стало
bool operator()(const cRenderObject2D &aObjectA,const cRenderObject2D &aObjectB) const;
```

Аналогично изменён `cRenderTransObjectCompare`.

**Категория: А.** Оба класса используются как компараторы контейнеров. Без квалификатора `const` современный MSVC/STL может не принять вызов через const-компаратор. Уверенность: **высокая**.

### А4. Компараторы 2D-рендера и адрес временных объектов

- Оригинал: `sources/graphics/Renderer2D.cpp:90, 118, 898–923`.
- Naked: `Engine/Sources/HPL1/HPL/Graphics/Renderer2D.cpp`.

Изменены определения обоих компараторов:

```cpp
// Было
bool cRenderObject2DCompare::operator()(const cRenderObject2D &aObjectA,const cRenderObject2D &aObjectB)
bool cRenderTransObjectCompare::operator()(const cRenderObject2D &aObjectA,const cRenderObject2D &aObjectB)

// Стало
bool cRenderObject2DCompare::operator()(const cRenderObject2D &aObjectA,const cRenderObject2D &aObjectB) const
bool cRenderTransObjectCompare::operator()(const cRenderObject2D &aObjectA,const cRenderObject2D &aObjectB) const
```

Кроме того, вызовы, ранее передававшие адрес временного объекта, заменены локальными объектами:

```cpp
// Было
mpLowLevelGraphics->AddVertexToBatch(&cVertex(vPointPos[0],ShadowColor));
mpLowLevelGraphics->AddVertexToBatch(&cVertex(vPointPos[1],ShadowColor));

// Стало
cVertex tmp1(vPointPos[0], ShadowColor);
mpLowLevelGraphics->AddVertexToBatch(&tmp1);

cVertex tmp2(vPointPos[1], ShadowColor);
mpLowLevelGraphics->AddVertexToBatch(&tmp2);
```

То же сделано для `vEndPos[0]`, `vEndPos[1]` и `vExtraPos` (`tmp3`, `tmp4`, `tmp5`).

**Категория: А.** В старом синтаксисе берётся адрес rvalue/временного объекта. Ожидаемая диагностика MSVC — `C2102: '&' requires l-value` либо эквивалентная диагностика для взятия адреса временного выражения. Уверенность в причине компиляции: **высокая**. Замена на локальные объекты должна сохранять поведение, если `AddVertexToBatch` копирует вершину во время вызова; без сборки и запуска это предположение не проверялось.

### А5. Компаратор GUI: объявление `const`

- Оригинал: `include/gui/GuiSet.h:76`.
- Naked: `Engine/Sources/HPL1/HPL/GUI/GuiSet.h`.

```cpp
// Было
bool operator()(const cGuiRenderObject& aObjectA, const cGuiRenderObject& aObjectB);

// Стало
bool operator()(const cGuiRenderObject& aObjectA, const cGuiRenderObject& aObjectB) const;
```

**Категория: А.** Компаратор является параметром `std::multiset`; причина и ожидаемая диагностика те же, что у компараторов выше. Уверенность: **высокая**.

### А6. Компаратор GUI: определение `const`

- Оригинал: `sources/gui/GuiSet.cpp:66`.
- Naked: `Engine/Sources/HPL1/HPL/GUI/GuiSet.cpp`.

```cpp
// Было
bool cGuiRenderObjectCompare::operator()(
    const cGuiRenderObject& aObjectA,
    const cGuiRenderObject& aObjectB)

// Стало
bool cGuiRenderObjectCompare::operator()(
    const cGuiRenderObject& aObjectA,
    const cGuiRenderObject& aObjectB) const
```

**Категория: А.** Это парная правка к объявлению в заголовке. Уверенность: **высокая**.

### В1. Дублирование логов в стандартный вывод

- Оригинал: `sources/impl/LowLevelSystemSDL.cpp:54, 109`.
- Naked: `Engine/Sources/HPL1/HPL/Implementation/LowLevelSystemSDL.cpp:110, 112`.

Добавлено:

```cpp
#include <iostream>
```

и в `cLogWriter::Write`:

```cpp
std::cout << asMessage << std::endl;
```

Запись в файл при этом сохранилась.

**Категория: В.** Теперь каждое сообщение дополнительно появляется в `stdout`. Это меняет наблюдаемое поведение процесса и его вывод в консоль/лог запуска, хотя игровой алгоритм не изменяет.

В том же исходнике есть условный код FLTK:

```cpp
#ifndef WIN32
#include "FL/fl_ask.H"
#endif
```

На Windows он отключён; подробности приведены в `sdk-inventory.md`.

### Б1. `false` заменён на `NULL` для указателя

- Оригинал: `sources/sound/SoundHandler.cpp:282, 289`.
- Naked: `Engine/Sources/HPL1/HPL/Sound/SoundHandler.cpp`.

Функция имеет тип возврата `iSoundChannel*`:

```cpp
// Было
return false;

// Стало
return NULL;
```

**Категория: Б.** В старом C++ `false` неявно превращается в нулевой указатель. Результат тот же; `NULL` только яснее сообщает намерение вернуть указатель.

### В2. Удаление POSIX-платформенного файла

- Оригинал: `sources/impl/platform/posix.cpp`.
- Naked: соответствующего файла нет; Windows-файл находится в `HPL/Implementation/Platform/win32.cpp`.

**Категория: В.** Для целевой Windows-сборки это не меняет поведение Windows-игры. Но общий движок больше не содержит найденную реализацию POSIX-платформы: для POSIX-сборки меняется поддерживаемый набор платформ и сборка может стать невозможной. Это классификация по эффекту удаления, а не утверждение, что POSIX-сборка входила в цель NakedPenumbra.

## 4. Реальные отличия исходников игры

Все 123 пары игровых `.cpp/.h` сопоставлены; отсутствующих пар нет.

### Б3. Перестановка собственного заголовка

- Оригинал: `PenumbraOverture/GameEntity.cpp`.
- Naked: `Engine/Sources/PenumbraOverture/PenumbraOverture/GameEntity.cpp`.

```cpp
// Было — собственный заголовок первым
#include "gameentity.h"

#include "init.h"
#include "player.h"
...

// Стало — собственный заголовок после остальных заголовков
#include "init.h"
#include "player.h"
...
#include "gameentity.h"
```

**Категория: Б.** Это организационная перестановка include. Она может влиять на обнаружение проблем самодостаточности заголовков, но в найденном диффе нет самостоятельного изменения игрового алгоритма.

### В3. Заголовки окна, стартовая запись лога и название продукта

- Оригинал: `PenumbraOverture/Init.cpp:241, 456, 652`.
- Naked: `Engine/Sources/PenumbraOverture/PenumbraOverture/Init.cpp:241, 455, 652`.

Изменения:

```cpp
// Было
SetWindowCaption("Penumbra Loading...");

// Стало
SetWindowCaption("Penumbra Overture Loading...");
```

```cpp
// Было
Log("Initializing "PRODUCT_NAME"\n  Version\t"PRODUCT_VERSION"\n  Date\t"PRODUCT_DATE"\n");

// Стало
Log("Initializing \"Penumbra Overture\"");
//Log("Initializing "PRODUCT_NAME"\n  Version\t"PRODUCT_VERSION"\n  Date\t"PRODUCT_DATE"\n");
```

```cpp
// Было
SetWindowCaption("Penumbra");

// Стало
SetWindowCaption("Naked Penumbra");
```

Также изменены только пути include:

```cpp
#include "impl/cgprogram.h"       -> #include "implementation/cgprogram.h"
#include "impl/sdlgamesetup.h"    -> #include "implementation/sdlgamesetup.h"
```

**Категория: В.** Название окна и содержимое стартовой записи лога видимы пользователю или внешним средствам запуска; это наблюдаемое поведение. Include-перестановки внутри того же файла в счёт отдельных изменений не добавляются.

### В4. Громкость/параметр запуска музыки главного меню

- Оригинал: `PenumbraOverture/MainMenu.cpp:2516`.
- Naked: `Engine/Sources/PenumbraOverture/PenumbraOverture/MainMenu.cpp:2516`.

```cpp
// Было
mpInit->mpGame->GetSound()->GetMusicHandler()->Play(
    "music_theme.ogg",1,5.0f,false);

// Стало
mpInit->mpGame->GetSound()->GetMusicHandler()->Play(
    "music_theme.ogg",1,100.0f,false);
```

**Категория: В.** Третий числовой параметр передаётся обработчику музыки и меняет аудиоповедение главного меню (переход/уровень громкости согласно интерфейсу `MusicHandler::Play`).

### А7. Явное подключение `<functional>`

- Оригинал: `PenumbraOverture/StdAfx.h`.
- Naked: `Engine/Sources/PenumbraOverture/PenumbraOverture/StdAfx.h:22`.

```cpp
// Было
#include <hpl.h>

// Стало
#include <functional>
#include <hpl.h>
```

В проекте действительно используются типы из этого заголовка, например:

```cpp
typedef std::multiset<cTempFileAndData,
    std::greater<cTempFileAndData> > tTempFileAndDataSet;

typedef std::multimap<int, cGameTrigger*,
    std::greater<int> > tGameTriggerMap;
```

**Категория: А.** Старый проект полагался на транзитивное подключение `<functional>` из других заголовков. Современный MSVC может сообщить, что `greater` не является членом `std` (`C2039`) или выдать связанные синтаксические ошибки. Фактическая диагностика не получалась, потому что сборка запрещена условиями задачи. Уверенность: **средняя/высокая**.

## 5. Дополнительные правки категории А, найденные при сборке

Эти правки не входили в первоначально разрешённые А1–А7 и были выявлены фактической сборкой новым MSVC. Они удовлетворяют дополнительному правилу: меняется только языковая конструкция, наблюдаемое поведение не меняется, а игровая логика, физика, параметры рендера, звука и ввода не затрагиваются.

### А8. Явный нулевой указатель вместо `false`

- Файл: `engine/sources/sound/SoundHandler.cpp:289`.
- Ошибка MSVC 19.51: `C2440: return: невозможно преобразовать "bool" в "hpl::iSoundChannel *"`.

```cpp
// Было
return false;

// Стало
return NULL;
```

Функция `cSoundHandler::PlayStream` возвращает `iSoundChannel*`. В старом коде `false` должен был обозначать нулевой указатель, но MSVC 19.51 отвергает это неявное преобразование. Явный `NULL` сохраняет тот же нулевой результат и не меняет поведение. Поэтому правка Б1 переклассифицирована из Б в А для современной сборки.

### А9. Разделение строковых литералов и макросов версии

- Файл: `game/Init.cpp:456`.
- Ошибки MSVC 19.51: `C3680` для объединения литералов с несовпадающими суффиксами `PRODUCT_NAME`, `PRODUCT_VERSION`, `PRODUCT_DATE`; `C3688` для недопустимого литерального суффикса `PRODUCT_NAME`.

```cpp
// Было
Log("Initializing "PRODUCT_NAME"\\n  Version\\t"PRODUCT_VERSION"\\n  Date\\t"PRODUCT_DATE"\\n");

// Стало
Log("Initializing " PRODUCT_NAME "\\n  Version\\t" PRODUCT_VERSION "\\n  Date\\t" PRODUCT_DATE "\\n");
```

Без пробелов MSVC разбирает прилегающие к строковым литералам идентификаторы как пользовательские суффиксы, вместо отдельных макросов, расширяющихся в соседние строковые литералы. Пробелы позволяют корректно выполнить макроподстановку и конкатенацию строк; содержимое сообщения лога остаётся тем же.

## 6. Итог по категориям

| Категория | Число изменений | Состав |
|---|---:|---|
| **А** — современный компилятор | **9** | `GraphicsDrawer.h`, `GraphicsDrawer.cpp`, `Renderer2D.h`, `Renderer2D.cpp`, `GuiSet.h`, `GuiSet.cpp`, игровая `StdAfx.h`, `SoundHandler.cpp` (А8), `Init.cpp` (А9) |
| **Б** — косметика/переименование | **1** | игровая `GameEntity.cpp` |
| **В** — поведение/поддерживаемая платформа | **4** | `LowLevelSystemSDL.cpp`, удалённый `posix.cpp`, игровая `Init.cpp`, игровая `MainMenu.cpp` |
| **Г** — неизвестно | **0** | Не обнаружено. |
| **Итого категориальных записей** | **14** | 13 уникальных файлов/объектов исходного сравнения; `Init.cpp` учтён и в В3, и в дополнительной правке А9. |

А8 совпадает с исходным отличием Б1, но переклассифицирована в А после фактической ошибки MSVC 19.51: `bool` не преобразуется неявно в `iSoundChannel*`. А9 не была исходным отличием NakedPenumbra; это дополнительная минимальная правка, найденная при сборке, в том же `Init.cpp`, который уже учтён в В3. Поэтому число категориальных записей на одну больше числа уникальных объектов.

Эти числа не включают массовые изменения регистра каталогов, перемещение файлов и include-пути, если в строке не было другого содержательного изменения.

## 7. Обзор Visual Studio-проектов

Проверены:

- `Engine/Sources/NakedPenumbra.sln`;
- `Engine/Sources/HPL1/HPL1.vcxproj`;
- `Engine/Sources/OALWrapper/OALWrapper.vcxproj`;
- `Engine/Sources/PenumbraOverture/PenumbraOverture.vcxproj`.

### 7.1. Solution и целевая архитектура

Solution имеет Visual Studio Version 18 и содержит проекты `HPL1`, `OALWrapper` и `PenumbraOverture`. На уровне solution объявлены только:

```text
Debug|x86
Release|x86
```

Они сопоставлены проектным конфигурациям `Debug|Win32` и `Release|Win32`. Таким образом, единственный реально выбранный solution путь — 32-битный x86/Win32.

Это важно: Newton Game Dynamics 1.x в используемом SDK представлен 32-битной DLL. Переход на x64 нельзя считать автоматически возможным и нельзя решать заменой физического движка.

### 7.2. Release|Win32

У всех трёх проектов в Release|Win32 обнаружены:

- `PlatformToolset` = `v145`;
- `CharacterSet` = `MultiByte`;
- `ConformanceMode` = `true`;
- `WarningLevel` = `Level3`;
- `SDLCheck` = `false`;
- `PrecompiledHeader` = `NotUsing`;
- `WholeProgramOptimization` = `false`;
- `FunctionLevelLinking` = `false`;
- `IntrinsicFunctions` = `false`.

Основные defines:

```text
WIN32;NDEBUG;_WINDOWS;_USRDLL;HPL_EXPORTS;_CRT_SECURE_NO_WARNINGS
```

У `PenumbraOverture.vcxproj` в Release|Win32 вместо `NDEBUG` записан `DEBUG`:

```text
WIN32;DEBUG;_WINDOWS;_USRDLL;HPL_EXPORTS;_CRT_SECURE_NO_WARNINGS
```

Это подозрительная особенность старого проекта: название конфигурации Release не гарантирует оптимизированное/неотладочное поведение.

Пути include Release|Win32:

```text
HPL1:
  ..\OALWrapper\OALWrapper
  ..\..\SDK\Include
  .\HPL

OALWrapper:
  OALWrapper\Include
  ..\..\SDK\Include

PenumbraOverture:
  ..\OALWrapper\OALWrapper
  ..\..\SDK\Include
  ..\HPL1\HPL
```

`PenumbraOverture` в Release|Win32 линкует:

```text
HPL1.lib
OALWrapper.lib
fltk.lib
wsock32.lib
comctl32.lib
```

Каталоги библиотек:

```text
..\..\Binaries\Win32\Release
..\..\SDK\Libraries
```

`HPL1` и `OALWrapper` тоже упоминают `fltk.lib`, `wsock32.lib` и `comctl32.lib`, но в Release являются статическими библиотеками; финальная линковка исполняемого файла происходит у `PenumbraOverture`.

### 7.3. Debug и x64

В старых конфигурациях есть несколько препятствий к воспроизводимой сборке:

- Debug|Win32 у `HPL1` и `OALWrapper` имеет `ConfigurationType=Application`, тогда как Release у них — `StaticLibrary`;
- Debug-конфигурации используют `v140`, Unicode и абсолютные пути вида `C:\Projects\Renumbra\...`;
- x64-конфигурации записаны в `.vcxproj`, но не представлены в основной solution;
- x64 также содержит устаревшие абсолютные пути;
- Release|x64 для `PenumbraOverture` ошибочно объявлен как `StaticLibrary`, хотя игровой проект должен быть приложением;
- наличие x64-записей не означает наличие совместимого x64 Newton 1.x.

### 7.4. Стандарт C++ и runtime

В трёх `.vcxproj` не найдены явные теги:

```xml
<LanguageStandard>...</LanguageStandard>
<RuntimeLibrary>...</RuntimeLibrary>
```

Следовательно:

- стандарт C++ зависит от defaults выбранного toolset или свойств среды;
- режим CRT `/MD` или `/MT` явно не закреплён;
- утверждать, что проект сознательно выбран под `/MD` или `/MT`, нельзя;
- это отдельный риск воспроизводимости, не доказанное отличие исходного игрового алгоритма.

## 8. Ограничения проверки

Release Win32-сборка, линковка, подготовка `run-work` и проверка прямых импортов `dumpbin /DEPENDENTS` выполнены. Игра, динамическое профилирование и установка зависимостей не выполнялись. Поэтому:

- А8 и А9 подтверждены фактическими ошибками MSVC 19.51 и успешной повторной сборкой; остальные компиляторные предупреждения не исправлялись;
- безопасность локальных `cVertex` в А4 подтверждена чтением `AddVertexToBatch`, которая сразу копирует поля, но фактический запуск игры не выполнялся;
- изменения категорий В классифицированы по сравнению исходников и вызовов, без утверждения о желательности изменения игрового поведения;
- категории относятся к содержательному сравнению исходников, а не к юридической оценке лицензий SDK.
