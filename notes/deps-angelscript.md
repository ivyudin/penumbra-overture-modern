# Замена AngelScript на сборку из официального исходника

Дата отчёта: **2026-09-25**.

## Что сделано

Статическая библиотека AngelScript больше не берётся готовым файлом из SDK NakedPenumbra. В репозиторий добавлен минимальный набор исходников AngelScript 2.7.1b, а CMake теперь собирает из него собственную цель `angelscript` и подключает её к движку и игре.

Работа выполнялась из изолированного Git worktree:

```text
C:\penumbra\work\.claude\worktrees\build-cmake-oalwrapper
```

Папки `ref`, `forks` и установленная Steam-игра не изменялись.

## Источник и проверка версии

Официальный архив:

```text
https://www.angelcode.com/angelscript/sdk/files/angelscript_2.7.1b.zip
```

SHA-256 архива:

```text
fe3c8afdfcb3d5f352db6ded75c2f9ee8b2f8e72ed14e02466a1d992fe80d20f
```

Версия подтверждена в официальном `angelscript.h`:

```cpp
#define ANGELSCRIPT_VERSION        20701
#define ANGELSCRIPT_VERSION_MAJOR  2
#define ANGELSCRIPT_VERSION_MINOR  7
#define ANGELSCRIPT_VERSION_BUILD  1
#define ANGELSCRIPT_VERSION_STRING "2.7.1b"
```

## Сравнение заголовков

Сравнивались:

```text
C:\penumbra\build\angelscript-official.h
C:\penumbra\forks\NakedPenumbra\Engine\SDK\Include\angelscript.h
```

Оба файла имеют одинаковый SHA-256:

```text
2ea49f4e2c2a5efcb84b84285c553676f498a53ba281c23f2fbc547377a93e46
```

`diff -u` не показал различий: заголовки побайтно одинаковы. Заголовок в `forks` не изменялся.

## Vendor-набор

В `thirdparty/angelscript/` добавлены:

- `include/angelscript.h`;
- исходники `source/`, необходимые для сборки Win32/x86;
- `LICENSE` с официальным лицензионным уведомлением;
- краткий `README.md` с происхождением файлов и контрольной суммой.

Исходники из официального архива в vendor-коммите оставлены без изменений. В набор вошли 29 файлов `.cpp`, включая `as_callfunc_x86.cpp`. Не добавлялись реализации для MIPS, PPC и SH4, add-on, примеры, тесты, документация и старые проекты IDE.

Официальный add-on для строк не нужен: движок использует собственные реализации:

```text
engine/sources/impl/scriptstring.cpp
engine/sources/impl/stdstring.cpp
```

Они регистрируются самим `LowLevelSystemSDL.cpp`.

## Коммиты

- `af68927 Ignore Claude working files` — добавлена отдельная запись `.claude/` в `.gitignore`.
- `025a5ee vendor AngelScript 2.7.1b as-is` — отдельный неизменённый vendor-снимок официальных файлов.
- `32fd33c Build AngelScript from vendored source` — добавлена CMake-цель `angelscript`, подключена к движку и игре, удалены явная ссылка на SDK `angelscript.lib` и старый `#pragma comment(lib, "angelscript.lib")`.
- `bc542bb A1: avoid obsolete vsnprintf macro on modern MSVC` — правка категории A1.
- `80f14e5 A2: use const pointer for token literals` — правка категории A2.
- `9677e06 A3: preserve legacy vsnprintf truncation on modern MSVC` — правка категории A3.
- `c130dd4 Prioritize vendored AngelScript header over SDK` — собственный `thirdparty/angelscript/include` поставлен раньше SDK include path.

## Совместимость со свежим MSVC: правки категории A

Старый исходник AngelScript рассчитан на компиляторы своего времени. Были сделаны только минимальные правки, не меняющие намеренное поведение библиотеки.

### A1: конфликт `vsnprintf`

В старом коде `vsnprintf` безусловно заменялся на `_vsnprintf`. Современный UCRT уже объявляет стандартную функцию и отвергает такое макроопределение. Алиас оставлен только для старых версий MSVC (`_MSC_VER < 1900`), поэтому конфликт с современным UCRT устранён без изменения старых конфигураций.

### A2: таблица строковых литералов

В `as_tokendef.h` поле `sTokenWord::word` изменено с `char *` на `const char *`. Таблица содержит строковые литералы и используется только для чтения; запись в строки или в указатель не выполняется. Это исправляет ошибку `/Zc:strictStrings`, не меняя данные или логику токенизатора.

### A3: сохранение поведения форматирования

Современная стандартная `vsnprintf` при усечении возвращает требуемую полную длину, а старый код AngelScript ожидает отрицательный результат `_vsnprintf` и по нему увеличивает буфер. Для MSVC 19.51 добавлен отдельный `as_vsnprintf`, использующий `_vsnprintf`; вызовы форматирования переключены на него. Поэтому исправлена совместимость с UCRT, но сохранено исходное поведение роста буфера.

## Параметры сборки

Операционная система: Windows 11.

- CMake: `4.3.1-msvc1`;
- генератор: `Visual Studio 18 2026`;
- платформа: `Win32` / x86;
- MSVC: `19.51.36257.0`;
- Windows SDK: `10.0.26100.0`;
- конфигурация: `Release`;
- runtime: `/MD` (`MultiThreadedDLL`);
- предупреждения и совместимость AngelScript: `/W3 /sdl- /permissive-`;
- для Release отключены оптимизации, не соответствующие старому проекту: `/Gy- /Oi- /GL-`.

Конфигурация была выполнена так:

```text
C:\penumbra\build\cmake-dist\bin\cmake.exe
  -S .
  -B C:\penumbra\build\work-vs3
  -G "Visual Studio 18 2026"
  -A Win32
  -DPENUMBRA_DEPS_DIR=C:/penumbra/build/deps-sdk-overlay
```

Сборка:

```text
C:\penumbra\build\cmake-dist\bin\cmake.exe
  --build C:\penumbra\build\work-vs3
  --config Release
  --parallel 4
```

Чистая Release Win32-сборка завершилась с кодом **0**. Исходный worktree сборки и каталог результата — разные места: исходники были в изолированном worktree, результаты — в `C:\penumbra\build\work-vs3`.

## Результаты и размеры

Новая библиотека:

```text
C:\penumbra\build\work-vs3\Release\angelscript.lib
Размер: 1 097 508 байт
SHA-256: 0f736252b2c3f00c7eeb88b3a34407305479d4c6d88ecfa4654ef627c52be12d
```

Старая библиотека SDK для сравнения:

```text
C:\penumbra\build\deps-sdk-overlay\Libraries\angelscript.lib
Размер: 4 870 392 байта
```

Разница составляет **3 772 884 байта**; новая библиотека меньше примерно на **77,47%**. Это сравнение размера, а не утверждение о совместимости разных наборов объектных файлов: новая библиотека собрана из выбранных Win32-исходников официального архива.

Исполняемый файл:

```text
C:\penumbra\build\work-vs3\Release\Penumbra.exe
Размер: 3 657 216 байт
SHA-256: 39a93d98717615d61394bb944f4e2ff1d309c03b8bdc5b79c8c1f8faf7a0e2b8
```

## Проверка, что SDK `angelscript.lib` не участвует в линковке

Проверка была выполнена не только по CMake-файлу:

1. Файл SDK-overlay был временно переименован:

   ```text
   C:\penumbra\build\deps-sdk-overlay\Libraries\angelscript.lib
   -> C:\penumbra\build\deps-sdk-overlay\Libraries\angelscript.lib.verify-backup
   ```

2. После этого выполнены очистка цели и полная чистая Release Win32-сборка.
3. Сборка завершилась с кодом **0** и создала собственные файлы:

   ```text
   C:\penumbra\build\work-vs3\Release\angelscript.lib
   C:\penumbra\build\work-vs3\Release\Penumbra.exe
   ```

4. После проверки файл overlay был восстановлен под исходным именем и с исходным размером 4 870 392 байта.

Следовательно, старая библиотека из `PENUMBRA_DEPS_DIR` не нужна ни компилятору, ни линкеру. В сгенерированных параметрах линковки используется `Release\\angelscript.lib` — результат CMake-цели `angelscript`; пути к `PENUMBRA_DEPS_DIR/Libraries/angelscript.lib` там нет. Дополнительно удалён скрытый путь через старый `#pragma comment(lib, "angelscript.lib")`.

## Каталог для запуска

Подготовлен каталог:

```text
C:\penumbra\build\run-work3
```

Он сделан на основе `C:\penumbra\build\run-work2`; заменён только `Penumbra.exe`. Сравнение каталогов показало единственное различие — исполняемый файл. SHA-256 `Penumbra.exe` в `run-work3` совпадает с файлом из `work-vs3`:

```text
39a93d98717615d61394bb944f4e2ff1d309c03b8bdc5b79c8c1f8faf7a0e2b8
```

Игра и исполняемый файл не запускались.

## Что ещё делает `PENUMBRA_DEPS_DIR`

`PENUMBRA_DEPS_DIR` пока сохраняется как общий источник остальных старых зависимостей. Из него используются заголовки:

```text
Include
Include/SDL
```

и следующие библиотеки:

```text
SDL.lib
SDLmain.lib
SDL_image.lib
SDL_ttf.lib
newton.lib
cg.lib
cgGL.lib
glaux.lib
OpenAL32.lib
libogg.lib
libtheora.lib
libvorbis.lib
libvorbisfile.lib
```

Каталог `Libraries` также оставлен в `target_link_directories`, потому что старые части проекта содержат другие `#pragma comment(lib, ...)`. Но для AngelScript этот каталог больше не является источником ни заголовка, ни библиотеки:

- заголовок берётся из `thirdparty/angelscript/include`;
- исходники компилируются в цель `angelscript`;
- игра и движок используют созданную CMake библиотеку `Release\\angelscript.lib`.
