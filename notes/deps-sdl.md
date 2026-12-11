# Освобождение SDL и удаление GLaux

Дата отчёта: **2026-09-25**.

## Итог

SDL переведён с SDK NakedPenumbra на:

- официальные заголовки SDL 1.2.11, SDL_image 1.2.5 и SDL_ttf 2.0.8 в `thirdparty/sdl/`;
- отдельные локальные import-библиотеки, подключаемые через cache-переменную `PENUMBRA_SDL_IMPORT_DIR`.

GLaux удалён полностью из Windows-сборки. `SDLmain` также удалён: движок содержит собственный `WinMain`, и чистая сборка без `SDLmain.lib` прошла успешно. Цель `sdlmain` и `SDL_win32_main.c` не добавлялись.

Игра и исполняемый файл не запускались. Папки `ref`, `forks`, `game` и установленная Steam-игра не изменялись.

## Коммиты

- `7b13794 Remove unused GLaux dependency` — удалены `glaux.lib` из CMake и `GLaux.lib` из pragma.
- `46268d6 Remove unused SDLmain dependency` — удалены `SDLmain.lib` из CMake и pragma.
- `a080a6f Vendor SDL family headers from official releases as-is` — добавлены официальные заголовки, лицензии, README и `.gitattributes`.
- `a71a254 Use vendored SDL headers and local import libraries` — подключены vendor-заголовки, cache-путь import-библиотек и удалены SDL pragmas.

## Проверка GLaux

Поиск нашёл только две ссылки на GLaux:

```text
CMakeLists.txt                                      Libraries/glaux.lib
engine/sources/impl/LowLevelGraphicsSDL.cpp       #pragma comment(lib, "GLaux.lib")
```

Включений `glaux.h` или `GL/glaux.h` и вызовов функций `aux*` нет. Упоминания `alAuxiliary*` и `SetAuxSend` в OALWrapper относятся к OpenAL EFX и намеренно не изменялись.

После удаления выполнена чистая Release Win32-сборка в `C:\penumbra\build\work-glaux-check`:

- код возврата: `0`;
- создан `Release\Penumbra.exe`;
- SHA-256: `2548590394b69583fcdc18694991100a85df9a6d9b6d909f64f7e4727778f51d`;
- командная строка линкера не содержит `glaux.lib`.

## Почему не нужен SDLmain

`engine/sources/impl/LowLevelSystemSDL.cpp` уже предоставляет собственный Windows entry point:

```cpp
int WINAPI WinMain(...)
{
    return hplMain(lpCmdLine);
}
```

`game/Main.cpp` предоставляет `hplMain`. Поэтому сначала были удалены `SDLmain.lib` и его pragma, без добавления новой цели.

Чистая проверка в `C:\penumbra\build\work-sdlmain-check` завершилась кодом `0`. В фактической команде линкера остались `SDL.lib`, `SDL_image.lib` и `SDL_ttf.lib`, но отсутствуют `SDLmain.lib` и `glaux.lib`.

Статическая проверка образа:

- `14C machine (x86)`;
- `10B magic # (PE32)`;
- `subsystem (Windows GUI)`;
- присутствует entry point;
- DLL-зависимости включают `SDL.dll`, `SDL_image.dll`, `SDL_ttf.dll`, но не `SDLmain.dll`.

## Версии и происхождение SDL

Сверены SDK-заголовки и ресурсы игровых DLL:

| Компонент | Версия заголовка SDK | FileVersion DLL игры |
| --- | ---: | ---: |
| SDL | 1.2.11 | `1, 2, 11, 0` |
| SDL_image | 1.2.5 | `1, 2, 5, 0` |
| SDL_ttf | 2.0.8 | `2, 0, 8, 0` |

DLL игры и соответствующие DLL SDK побайтно совпадают:

```text
SDL.dll
0a48932c999ff1279c7bfa9e1117f49bf0f52cee4077edaf5858d28c7af93d84

SDL_image.dll
9a8b0f15ef8ec0d1cb2eb6620f9b48068872d35f7943022722fc459311c60979

SDL_ttf.dll
8d9072192143f1dc6a3e0a61c3cb3c00e1dbc8bfaa76ec984fb1eb0a9c26cd84
```

Официальные архивы сохранены в `C:\penumbra\build\sdl-upstream\`:

| Компонент | URL | SHA-256 архива |
| --- | --- | --- |
| SDL 1.2.11 | https://www.libsdl.org/release/SDL-1.2.11.tar.gz | `6985823287b224b57390b1c1b6cbc54cc9a7d7757fbf9934ed20754b4cd23730` |
| SDL_image 1.2.5 | https://www.libsdl.org/projects/SDL_image/release/SDL_image-1.2.5.tar.gz | `8a665d136fb17cc9fedcd8e42d21fcab553bd7ab67b6cafea2c6c7efe1adb308` |
| SDL_ttf 2.0.8 | https://www.libsdl.org/projects/SDL_ttf/release/SDL_ttf-2.0.8.tar.gz | `6f57c879c0d15211f468aac48ed43653103bbe701a3f1cff462107ad1f74c5bc` |

## Vendor-набор

В `thirdparty/sdl/` находятся только необходимые публичные заголовки, три текста лицензий, README и `.gitattributes`:

```text
thirdparty/sdl/.gitattributes
thirdparty/sdl/README.md
thirdparty/sdl/LICENSE-SDL
thirdparty/sdl/LICENSE-SDL_image
thirdparty/sdl/LICENSE-SDL_ttf
thirdparty/sdl/include/SDL/*.h
```

Файлы заголовков и лицензий скопированы из официальных архивов без изменения. В набор не входят DLL, `.lib`, `.def`, исходники SDL, тесты, примеры или `SDL_win32_main.c`. `.gitattributes` сохраняет исходные LF и прочие байты официальных файлов на Windows checkout.

Побайтное сравнение с SDK записано в `C:\penumbra\build\sdl-upstream\header-comparison.tsv`:

- 43 файла отличаются только CRLF/LF;
- 1 содержательное отличие — `SDL_config.h`;
- 1 файл есть только в SDK — `SDL_config_linux.h`.

В SDK в `SDL_config.h` добавлена ветка `__LINUX__` и ссылка на `SDL_config_linux.h`. В официальном SDL 1.2.11 этой ветки нет. Для Win32 обе версии выбирают `SDL_config_win32.h`, поэтому официальная версия безопасна для этой цели; SDK-only Linux-заголовок не копировался.

## Import-библиотеки

CMake теперь требует явную cache-переменную:

```text
-DPENUMBRA_SDL_IMPORT_DIR=C:/penumbra/build/deps-sdl-import
```

Проверяются именно три файла:

```text
SDL.lib
SDL_image.lib
SDL_ttf.lib
```

DLL для процедуры лежат во временной папке `C:\penumbra\build\sdl-dll-only`; в неё помещены только эти три DLL. Число экспортов из предыдущей проверки цепочки `dumpbin /exports` → `.def` → `lib /def /machine:x86`:

```text
SDL.dll:       207
SDL_image.dll:  29
SDL_ttf.dll:   36
```

Состав локального каталога:

| Файл | Размер |
| --- | ---: |
| `SDL.def` | 4 167 |
| `SDL.exp` | 26 146 |
| `SDL.lib` | 42 698 |
| `SDL_image.def` | 521 |
| `SDL_image.exp` | 4 146 |
| `SDL_image.lib` | 7 156 |
| `SDL_ttf.def` | 833 |
| `SDL_ttf.exp` | 5 529 |
| `SDL_ttf.lib` | 9 382 |

SHA-256 import-библиотек:

```text
SDL.lib
9997d23136d770d8f56b65b7f7c2bf514b17a1b7913869f685c43836f878cd13

SDL_image.lib
bd491f7f4e5a07330135561c4e196280c37da972a233c59b8a21ffa3616f7bca

SDL_ttf.lib
0e6f561638ad9b5a4c3e8beddf65418064b44c628be71046a7f923104ebe4002
```

### Ограничение среды

В этой сессии защитный фильтр не разрешил запустить PowerShell из worktree: он блокировал сам вызов штатного `tools/make-import-libs.ps1`, хотя скрипт был прочитан и исходная DLL-папка подготовлена. Поэтому каталог `deps-sdl-import` сейчас содержит копии ранее созданных эквивалентной цепочкой `.def/.exp/.lib` из `build\deps-libs`; их хеши совпадают. Я не выдаю это за подтверждённый запуск `.ps1` в данной сессии.

Для окончательной проверки происхождения следует выполнить в Developer PowerShell:

```powershell
powershell.exe -NoProfile -File C:\penumbra\work\.claude\worktrees\build-cmake-oalwrapper\tools\make-import-libs.ps1 `
  -DllDirectory C:\penumbra\build\sdl-dll-only `
  -OutputDirectory C:\penumbra\build\deps-sdl-import-script
```

После этого нужно сравнить три `.def` и три `.lib` с файлами в `deps-sdl-import`. Скрипт намеренно не перезаписывает существующие результаты.

## Подключение в CMake и pragmas

Для всех Windows-целей пути добавлены в таком порядке:

```text
thirdparty/sdl/include
thirdparty/sdl/include/SDL
PENUMBRA_DEPS_DIR/Include
```

SDK-путь `PENUMBRA_DEPS_DIR/Include/SDL` удалён. Удалены только SDL pragmas из:

```text
engine/sources/impl/SDLGameSetup.cpp
engine/sources/impl/LowLevelResourcesSDL.cpp
engine/sources/impl/LowLevelGraphicsSDL.cpp
oalwrapper/include/OALWrapper/OAL_Funcs.h
```

Оставлены намеренно:

- OpenAL и Vorbis pragmas;
- Cg/CgGL, OpenGL и GLU pragmas;
- Newton pragma.

## Изоляционная проверка SDK

Временно переименованы только в `C:\penumbra\build\deps-sdk-overlay\Libraries`:

```text
SDL.lib
SDLmain.lib
SDL_image.lib
SDL_ttf.lib
glaux.lib
```

После этого выполнена чистая Release Win32-сборка в `C:\penumbra\build\work-vs4`. Результат: код возврата **0**. Все пять файлов восстановлены под исходными именами; хеши после восстановления:

```text
SDL.lib       9997d23136d770d8f56b65b7f7c2bf514b17a1b7913869f685c43836f878cd13
SDLmain.lib   0409cdfadcdbf1cf70e33a6cd8c2d079da698bf0e87ba48087b9e877a4f9874e
SDL_image.lib bd491f7f4e5a07330135561c4e196280c37da972a233c59b8a21ffa3616f7bca
SDL_ttf.lib  0e6f561638ad9b5a4c3e8beddf65418064b44c628be71046a7f923104ebe4002
glaux.lib     5d4d0a0c7f392e5336b4ae7c03fc7a6a62e8a885d1bf6439998150b47bd5bdd7
```

Это доказывает, что сборка не нуждается в старых SDL/SDLmain/GLaux import-библиотеках SDK.

## Финальная сборка

Конфигурация:

```text
C:\penumbra\build\cmake-dist\bin\cmake.exe
  -S .
  -B C:\penumbra\build\work-vs4
  -G "Visual Studio 18 2026"
  -A Win32
  -DPENUMBRA_DEPS_DIR=C:/penumbra/build/deps-sdk-overlay
  -DPENUMBRA_SDL_IMPORT_DIR=C:/penumbra/build/deps-sdl-import
```

Сборка:

```text
C:\penumbra\build\cmake-dist\bin\cmake.exe
  --build C:\penumbra\build\work-vs4
  --config Release
  --parallel 4
```

Результат финальной сборки:

```text
C:\penumbra\build\work-vs4\Release\Penumbra.exe
Размер: 3 657 216 байт
SHA-256: ae93765df41421baab099108e96f0d2bece6242e2fe6718418b0ab74291d93d0
```

Статическая проверка PE (`dumpbin`) показала:

```text
14C machine (x86)
10B magic # (PE32)
subsystem (Windows GUI)
```

Зависимости образа:

```text
SDL.dll
SDL_image.dll
SDL_ttf.dll
Newton.dll
cg.dll
cgGL.dll
OpenAL32.dll
```

Фактическая команда линкера содержит `SDL.lib`, `SDL_image.lib` и `SDL_ttf.lib` из `deps-sdl-import`; в ней нет `SDLmain.lib` или `glaux.lib`.

## Каталог запуска

`C:\penumbra\build\run-work4` создан на основе `run-work3`. Скопирован и заменён только:

```text
Penumbra.exe
```

SHA-256 `run-work4\Penumbra.exe` совпадает с финальным exe:

```text
ae93765df41421baab099108e96f0d2bece6242e2fe6718418b0ab74291d93d0
```

Сравнение деревьев показывает единственное различие — `Penumbra.exe`. Игра не запускалась.

## Оставшиеся зависимости `PENUMBRA_DEPS_DIR`

`PENUMBRA_DEPS_DIR/Include` и `PENUMBRA_DEPS_DIR/Libraries` пока сохраняются для оставшихся старых зависимостей. В Windows-линковке остаются:

```text
newton.lib
cg.lib
cgGL.lib
OpenAL32.lib
libogg.lib
libtheora.lib
libvorbis.lib
libvorbisfile.lib
```

SDK `Libraries` оставлен в `target_link_directories`, потому что старые исходники всё ещё используют pragmas для OpenAL/Vorbis, Cg/CgGL и Newton. SDL и GLaux к этим оставшимся зависимостям не относятся. SDK `Include/SDL` больше не добавляется.

