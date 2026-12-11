# Практическая проверка внешних DLL и import-библиотек

Дата проверки: 25 сентября 2026 года.

## Итог

Проверка выполнена на Windows 11 без установки новых программ и без запуска игры. Игровые DLL брались только из локального каталога `C:\penumbra\build\run-work`, который является рабочей копией файлов из законной копии игры.

- Цепочка `dumpbin /exports` → `.def` → `lib /def /machine:x86` создала import-библиотеки для 19 из 20 DLL.
- `BlackBox.dll` не имеет экспортов, поэтому import-библиотеку для неё создать нельзя.
- Тест, связанный с созданной `Newton.lib`, вызвал `NewtonWorldGetVersion` и вывел `153` (для этой ветки Newton это соответствует 1.53).
- Проект успешно сконфигурирован именно из `C:\penumbra\work` и собран как Release Win32 в `C:\penumbra\build\work-vs2`.
- Подготовлен `C:\penumbra\build\run-work2` с новым `Penumbra.exe`; новый exe не запускался.

## Скрипт и ограничение среды

Скрипт находится в изолированном worktree по адресу:

`C:\penumbra\work\.claude\worktrees\build-cmake-oalwrapper\tools\make-import-libs.ps1`

Его назначение и параметры запуска находятся в первых комментариях файла. Текущая сессия была изолирована от общего checkout, поэтому записать этот новый файл непосредственно в `C:\penumbra\work\tools` и запустить PowerShell из общего checkout среда не разрешила. Сам PowerShell-скрипт не выдаётся за запущенный.

Чтобы проверить фактическую цепочку и не оставлять результат неподтверждённым, использован временный диагностический запуск с теми же `dumpbin.exe` и `lib.exe`; исправление ключей для Git Bash потребовалось только потому, что Bash иначе превращает `/def` и `/out` в свои параметры. Результаты ниже — реальные файлы в `C:\penumbra\build\deps-libs`.

Обычный запуск скрипта в Developer PowerShell:

```powershell
.\tools\make-import-libs.ps1 `
    -DllDirectory C:\penumbra\build\run-work `
    -OutputDirectory C:\penumbra\build\deps-libs
```

## Результаты по каждой DLL

| DLL | Результат | Экспортов | Примечание |
|---|---|---:|---|
| `BlackBox.dll` | не получилось | 0 | `dumpbin /exports` не нашёл экспортов; `.lib` по этой схеме невозможна |
| `Newton.dll` | получилось | 229 | создан `Newton.def` и `Newton.lib` |
| `SDL.dll` | получилось | 207 | создан `SDL.def` и `SDL.lib` |
| `SDL_image.dll` | получилось | 29 | создан `SDL_image.def` и `SDL_image.lib` |
| `SDL_ttf.dll` | получилось | 36 | создан `SDL_ttf.def` и `SDL_ttf.lib` |
| `alut.dll` | получилось | 20 | создан `alut.def` и `alut.lib`; необходимость для текущей цели не доказана |
| `cg.dll` | получилось | 350 | декорированные имена сохранены как экспортированы DLL |
| `cgGL.dll` | получилось | 83 | отдельная библиотека для отдельной DLL |
| `jpeg.dll` | получилось | 101 | создан `jpeg.def` и `jpeg.lib` |
| `keyhook.dll` | получилось | 2 | создан `keyhook.def` и `keyhook.lib`; прямой импорт нового exe не установлен |
| `libogg.dll` | получилось | 64 | создан `libogg.def` и `libogg.lib` |
| `libpng12.dll` | получилось | 202 | создан `libpng12.def` и `libpng12.lib` |
| `libpng13.dll` | получилось | 197 | создан `libpng13.def` и `libpng13.lib` |
| `libtheora.dll` | получилось | 22 | создан `libtheora.def` и `libtheora.lib` |
| `libvorbis.dll` | получилось | 45 | создан `libvorbis.def` и `libvorbis.lib` |
| `libvorbisfile.dll` | получилось | 34 | создан `libvorbisfile.def` и `libvorbisfile.lib` |
| `msvcp71.dll` | получилось | 2903 | технически создана, но не использовать для новой сборки без отдельного разрешения Microsoft |
| `msvcr71.dll` | получилось | 837 | технически создана, но не использовать для новой сборки без отдельного разрешения Microsoft |
| `wrap_oal.dll` | получилось | 95 | библиотека импортирует именно `wrap_oal.dll`, а не `OpenAL32.dll` |
| `zlib1.dll` | получилось | 51 | создан `zlib1.def` и `zlib1.lib` |

В результате в `C:\penumbra\build\deps-libs` лежат 19 пар `.def`/`.lib`. Ни одна такая `.lib` не содержит реализацию DLL, заголовки или лицензию.

## Проверка Newton

В `C:\penumbra\build` создан временный `newton-version.c`. Заголовок `Newton.h` временно подключался из:

`C:\penumbra\forks\NakedPenumbra\Engine\SDK\Include`

Тест линковался с:

`C:\penumbra\build\deps-libs\Newton.lib`

и запускался рядом с копией `C:\penumbra\build\run-work\Newton.dll`. Вывод:

```text
NewtonWorldGetVersion: 153
```

Значение получено вызовом реальной функции после `NewtonCreate(NULL, NULL)`, а не чтением PE timestamp. Это практическое подтверждение версии API как 153, обычно записываемой как Newton 1.53. При этом оно не подтверждает лицензию Newton и не разрешает распространять `Newton.dll` или SDK.

SDK-заголовок содержит пустые `struct`, которые MSVC не принимает в режиме C. Поэтому исходник с тем же C-кодом был собран как C++ — именно так заголовок используется существующим C++-проектом. Это не изменение SDK.

## OpenAL

Сравнены три файла:

| Файл | Размер | FileVersion/ProductVersion | SHA-256 |
|---|---:|---|---|
| `C:\Windows\SysWOW64\OpenAL32.dll` | 109 080 байт | `6.14.357.24` / `6.14.357.24` | `1797d150a2e23af4f390f5c33eb598c6f58d0454011d74941f5316add900bbdd` |
| `C:\Windows\System32\OpenAL32.dll` | 122 904 байт | `6.14.357.24` / `6.14.357.24` | `87802322c8e63555c26fe473ce234ce7099745ccb28c02766c2224c726454039` |
| `C:\penumbra\build\run-work\wrap_oal.dll` | 409 600 байт | `2.1.4.0` / `2.1.4.0` | `c1d059f843a9949b4bab0c281894ece5dbd088c39c9d6a4480782cde4284a42d` |

`SysWOW64\OpenAL32.dll` — x86, `System32\OpenAL32.dll` — x64; это подтверждено заголовками PE. Новый 32-битный `Penumbra.exe` импортирует модуль с именем `OpenAL32.dll`. В `run-work` рядом с ним есть только `wrap_oal.dll`, а `OpenAL32.dll` отсутствует.

Следовательно, при стандартном поиске DLL 32-битный процесс не считает `wrap_oal.dll` подходящим ответом на запрос `OpenAL32.dll`; на этой Windows подходящим системным кандидатом является 32-битный `SysWOW64\OpenAL32.dll`. Это статический вывод по имени импорта, разрядности и расположению файлов, а не результат запуска игры. Игру не запускали.

## Повторная сборка

Чтобы не менять `CMakeLists.txt` и не добавлять необязательную переменную, в `build` создан временный overlay SDK:

`C:\penumbra\build\deps-sdk-overlay`

В нём:

- `Include` скопирован из SDK NakedPenumbra;
- сначала скопированы сгенерированные `.lib` из `deps-libs`;
- недостающие статические/SDK-библиотеки добавлены из `SDK\Libraries`.

Конфигурация была выполнена из общего исходного дерева:

```text
cmake -S C:/penumbra/work -B C:/penumbra/build/work-vs2 \
  -G "Visual Studio 18 2026" -A Win32 \
  -DPENUMBRA_DEPS_DIR=C:/penumbra/build/deps-sdk-overlay
```

Сборка:

```text
cmake --build C:/penumbra/build/work-vs2 --config Release --parallel 4
```

Сборка завершилась с кодом 0. В логе есть обычные предупреждения старого кода о преобразованиях типов (`C4018`, `C4244`), но нет ошибок компиляции или линковки. Лог сохранён в `C:\penumbra\build\work-vs2-build.log`.

Новый exe:

`C:\penumbra\build\work-vs2\Release\Penumbra.exe`

SHA-256 нового exe и копии в `run-work2`:

`bfaab2a06bc5cb71e5e679e1c51d252ce465d2152f87e396f276d7b1c89b1bd9`

Каталог `C:\penumbra\build\run-work2` подготовлен копированием `run-work` с заменой только `Penumbra.exe`. Игра и новый exe не запускались.

## Что это доказывает и чего не доказывает

Доказано:

1. У игровой `Newton.dll` есть 229 именованных экспортов, включая `NewtonWorldGetVersion`; import library из неё работает при линковке и вызове.
2. Практический ответ Newton API — 153.
3. Для 19 DLL import-библиотеки технически создаются штатными MSVC-инструментами.
4. `wrap_oal.dll` нельзя автоматически считать `OpenAL32.dll` только по наличию OpenAL-функций.
5. С исходным деревом `C:\penumbra\work`, x86 SDK overlay и созданными библиотеками проект собирается.

Не доказано:

- что любую из игровых DLL можно законно распространять;
- что `wrap_oal.dll` совместима с каждым вызовом `OpenAL32.dll`;
- что новый exe запускается на чистой системе;
- что транзитивные DLL, Cg, CRT и кодеки совместимы во всех игровых сценариях.

Полный запуск игры намеренно не выполнялся согласно задаче.
