# Инвентаризация SDK NakedPenumbra

Дата проверки: 20 сентября 2026 года.

## 1. Объект проверки и краткий вывод

Проверен каталог:

```text
C:\penumbra\forks\NakedPenumbra\Engine\SDK
```

В нём находятся заголовки в `Include` и старые 32-битные бинарные файлы в `Libraries`. Отдельных файлов `LICENSE`, `COPYING`, `NOTICE`, `README` или аналогичных лицензионных документов непосредственно в SDK не найдено. Поэтому для части компонентов ниже указано только то, что можно подтвердить комментариями в заголовках, а для остальных отдельно отмечена необходимость проверить лицензию по оригинальному источнику и конкретной версии.

Главные результаты:

1. 14 runtime DLL из SDK, которые также присутствуют в `C:\penumbra\game`, побайтово совпадают с DLL пользовательской игры по SHA-256.
2. `fltkdll.dll` есть в SDK, но отсутствует в `C:\penumbra\game`; Windows-код NakedPenumbra её не импортирует по найденным исходникам.
3. В игре есть DLL, которых нет в SDK: `BlackBox.dll`, `keyhook.dll`, `libpng12.dll`, `msvcp71.dll`, `msvcr71.dll`, `wrap_oal.dll`.
4. Самая важная нерешённая зависимость — Newton 1.x: DLL совпадает с пользовательской игрой, но это не делает её открытой или свободно распространяемой.
5. NVIDIA Cg старой версии также является проблемной проприетарной зависимостью; открытая пересборка из исходников не предполагается.

## 2. Что именно перечислено

Таблицы включают каждый файл из `Engine/SDK/Libraries`. Заголовки сгруппированы по каталогам, чтобы не превращать отчёт в перечень почти двух сотен имён FLTK-классов.

Обозначения наличия DLL в игре:

- **да, SHA совпал** — файл есть и байты совпадают;
- **нет** — файла с таким именем в `C:\penumbra\game` нет;
- **аналог/другая DLL** — в игре есть родственная DLL, но не тот же файл и не побайтовый заменитель.

## 3. Заголовки SDK

| Группа | Заголовки | Назначение |
|---|---|---|
| OpenAL | `Include/AL/al.h`, `alc.h`, `alext.h`, `efx.h` | Основной API OpenAL, контекст/устройства, расширения и эффекты. |
| NVIDIA Cg | `Include/Cg/cg.h`, `cgGL.h`, `cgGL_profiles.h`, `cgD3D8.h`, `cgD3D9.h`, `cg_bindlocations.h`, `cg_datatypes.h`, `cg_enums.h`, `cg_errors.h`, `cg_profiles.h` | API компиляции/загрузки Cg-программ и интеграция с графическими API. В проекте используется OpenGL-ветка `cgGL`. |
| FLTK | `Include/FL/*.H` | Старый GUI toolkit Fast Light Toolkit, включая диалоги, окна, изображения и OpenGL-виджеты. |
| SDL | `Include/SDL/*.h` | Оконный слой, ввод, таймеры, поверхности и базовая переносимость SDL 1.2. |
| SDL_image | `Include/SDL_image.h` | Загрузка изображений через SDL_image. |
| SDL_ttf | `Include/SDL_ttf.h` | Работа со шрифтами через SDL_ttf. |
| Ogg | `Include/ogg/*.h` | Контейнер Ogg и низкоуровневые структуры потока. |
| Vorbis | `Include/vorbis/*.h` | Декодирование Vorbis и потокового Vorbis-файла. |
| Theora | `Include/theora/*.h` | Декодирование видео Theora. |
| AngelScript | `Include/angelscript.h` | Встраиваемый скриптовый движок и C++ API регистрации типов. |
| Newton | `Include/Newton.h` | API Newton Game Dynamics 1.x — физика, тела, столкновения и joints. |

Отдельных заголовков для JPEG, libpng, zlib и ALUT в этом SDK не найдено; соответствующие бинарные файлы при этом присутствуют.

## 4. Полный список бинарных файлов Libraries

### 4.1. Аудио: OpenAL, ALUT и OALWrapper

| Файл | Тип | Назначение | Версия/лицензия по SDK | DLL в игре |
|---|---|---|---|---|
| `EFX-Util.lib` | static/import `.lib` | Утилиты OpenAL Effects Extension. | Точная версия не записана; отдельного license-файла нет. | Неприменимо, DLL с этим именем не нужна. |
| `OpenAL32.lib` | import `.lib` | Линковка с OpenAL API. | API 1.1 виден в `AL/al.h`; конкретная DLL в SDK отсутствует. | Не совпоставляется напрямую. В игре есть `wrap_oal.dll`, а не `OpenAL32.dll`. |
| `alut.lib` | import/static `.lib` | Вспомогательные функции ALUT. | Точная версия не записана; отдельного заголовка в SDK нет. | DLL `alut.dll`: **да, SHA совпал**. |
| `alut.dll` | runtime DLL | Реализация ALUT. | Точная версия не записана в SDK metadata. | **да, SHA совпал**. |

OALWrapper — это отдельный исходный проект в NakedPenumbra, а не DLL из этой таблицы. Он связывает движок с OpenAL и потоковой загрузкой звука.

### 4.2. SDL

| Файл | Тип | Назначение | Версия/лицензия | DLL в игре |
|---|---|---|---|---|
| `SDL.dll` | runtime DLL | Базовый SDL 1.2. | 1.2.11; в заголовке указана LGPL 2.1-or-later. | **да, SHA совпал**. |
| `SDL.lib` | import `.lib` | Линковка с `SDL.dll`. | SDL 1.2.11. | Неприменимо. |
| `SDLmain.lib` | static `.lib` | Стартовый код SDL для Windows. | SDL 1.2.11; та же LGPL-линейка. | Неприменимо. |
| `SDL_image.dll` | runtime DLL | Загрузка растровых изображений. | 1.2.5; комментарий лицензии SDL image — LGPL 2.1-or-later. | **да, SHA совпал**. |
| `SDL_image.lib` | import `.lib` | Линковка с `SDL_image.dll`. | 1.2.5. | Неприменимо. |
| `SDL_ttf.dll` | runtime DLL | TrueType-шрифты для SDL. | 2.0.8; в заголовке приведена историческая формулировка GNU Library GPL v2-or-later. | **да, SHA совпал**. |
| `SDL_ttf.lib` | import `.lib` | Линковка с `SDL_ttf.dll`. | 2.0.8. | Неприменимо. |

### 4.3. NVIDIA Cg

| Файл | Тип | Назначение | Версия/лицензия | DLL в игре |
|---|---|---|---|---|
| `cg.dll` | runtime DLL | Компилятор/рантайм NVIDIA Cg. | API headers: `CG_VERSION_NUM 1502` (1.5.2); PE metadata DLL: 1.5.0019. Проприетарная redistributable-лицензия NVIDIA, текст которой включён в `Cg/cg.h`. | **да, SHA совпал**. |
| `cg.lib` | import `.lib` | Линковка с `cg.dll`. | Cg 1.5.x. | Неприменимо. |
| `cgGL.dll` | runtime DLL | Связка Cg с OpenGL. | Cg 1.5.0019 по PE metadata. Проприетарная лицензия NVIDIA. | **да, SHA совпал**. |
| `cgGL.lib` | import `.lib` | Линковка с `cgGL.dll`. | Cg 1.5.x. | Неприменимо. |

Это не обычная открытая библиотека. Сборка из открытых исходников как замена Cg не предусмотрена; нужно соблюдать условия redistributable-лицензии конкретной версии NVIDIA.

### 4.4. FLTK

| Файл | Тип | Назначение | Версия/лицензия | DLL в игре |
|---|---|---|---|---|
| `fltk.lib` | static/import `.lib` | Основная библиотека FLTK. | 1.1.8; в заголовках указана GNU Library GPL v2-or-later/LGPL-линейка. | Неприменимо. |
| `fltkforms.lib` | `.lib` | Совместимость с Forms API FLTK. | 1.1.8. | Неприменимо. |
| `fltkgl.lib` | `.lib` | OpenGL-виджеты FLTK. | 1.1.8. | Неприменимо. |
| `fltkimages.lib` | `.lib` | Общая поддержка изображений FLTK. | 1.1.8. | Неприменимо. |
| `fltkjpeg.lib` | `.lib` | JPEG-поддержка FLTK. | 1.1.8. | Неприменимо. |
| `fltkpng.lib` | `.lib` | PNG-поддержка FLTK. | 1.1.8. | Неприменимо. |
| `fltkz.lib` | `.lib` | zlib-поддержка FLTK. | 1.1.8. | Неприменимо. |
| `fltkdll.dll` | runtime DLL | DLL-сборка FLTK 1.1.8. | 1.1.8; лицензия FLTK указана в заголовках. | **нет**. |

### 4.5. AngelScript

| Файл | Тип | Назначение | Версия/лицензия | DLL в игре |
|---|---|---|---|---|
| `angelscript.lib` | static `.lib` | Встраиваемый скриптовый движок. | 2.7.1b; в `angelscript.h` находится permissive zlib-like разрешение. | DLL не поставляется. |
| `angelscript.h` | header из `Include` | API AngelScript. | 2.7.1b. | Не DLL. |

### 4.6. Newton Game Dynamics

| Файл | Тип | Назначение | Версия/лицензия | DLL в игре |
|---|---|---|---|---|
| `Newton.dll` | runtime DLL | 32-битная Newton Game Dynamics 1.x. | Точный номер не указан; `Newton.h` содержит copyright 2000–2004 и старый API. Лицензия/разрешение на перераспределение в SDK не приложены. | **да, SHA совпал**. |
| `newton.lib` | import/static `.lib` | Линковка с Newton. | Та же неопределённая версия 1.x. | Неприменимо. |

Newton определяет физическое ощущение игры. Этот отчёт не предлагает заменять или переписывать Newton.

### 4.7. Ogg, Vorbis и Theora

| Файл | Тип | Назначение | Версия/лицензия | DLL в игре |
|---|---|---|---|---|
| `libogg.dll` | runtime DLL | Ogg container. | Точный runtime version не записан в PE metadata; заголовок содержит BSD-style Xiph license. | **да, SHA совпал**. |
| `libogg.lib` | import `.lib` | Линковка с `libogg.dll`. | Ogg/Xiph. | Неприменимо. |
| `libvorbis.dll` | runtime DLL | Декодирование Vorbis. | Точная версия не записана; BSD-style Xiph license в заголовках. | **да, SHA совпал**. |
| `libvorbis.lib` | import `.lib` | Линковка с `libvorbis.dll`. | Vorbis/Xiph. | Неприменимо. |
| `libvorbisfile.dll` | runtime DLL | Удобный API потокового Vorbis-файла. | Точная версия не записана; BSD-style Xiph license. | **да, SHA совпал**. |
| `libvorbisfile.lib` | import `.lib` | Линковка с `libvorbisfile.dll`. | Vorbis/Xiph. | Неприменимо. |
| `libtheora.dll` | runtime DLL | Декодирование видео Theora. | Точная версия не записана; BSD-style Xiph license в `theora.h`. | **да, SHA совпал**. |
| `libtheora.lib` | import `.lib` | Линковка с `libtheora.dll`. | Theora/Xiph. | Неприменимо. |

### 4.8. Изображения, сжатие и старый OpenGL auxiliary API

| Файл | Тип | Назначение | Версия/лицензия | DLL в игре |
|---|---|---|---|---|
| `jpeg.dll` | runtime DLL | JPEG-декодирование, вероятно через FLTK/старые image helpers. | Точный номер не записан; отдельного `jpeglib.h` и license-файла в SDK нет. | **да, SHA совпал**. |
| `libpng13.dll` | runtime DLL | PNG ABI с именем `libpng13`. | PE metadata: 1.2.7; license-файл отсутствует. | **да, SHA совпал**. |
| `zlib1.dll` | runtime DLL | Сжатие zlib. | PE metadata: 1.2.1; license-файл отсутствует. | **да, SHA совпал**. |
| `glaux.lib` | `.lib` | Старый OpenGL Auxiliary Library. | Версия и лицензия в SDK не указаны; современный системный API/библиотека не гарантируется. | DLL не требуется по имени. |

В `C:\penumbra\game` дополнительно есть `libpng12.dll` версии 1.2.10. Она не является побайтовым совпадением с SDK `libpng13.dll` и поэтому не заменяет вывод о конкретном файле.

## 5. Побайтовая сверка DLL с пользовательской игрой

Для каждой пары с одинаковым именем рассчитан SHA-256. Совпадение означает идентичные байты файла, а не только совпадение версии.

| DLL | SHA-256 | Побайтовое совпадение |
|---|---|---|
| `Newton.dll` | `69e6f1ba9d02e7febefcb6df9bfc6a5a8d8ed78fa659e86b06ca301bfac894ee` | да |
| `SDL.dll` | `0a48932c999ff1279c7bfa9e1117f49bf0f52cee4077edaf5858d28c7af93d84` | да |
| `SDL_image.dll` | `9a8b0f15ef8ec0d1cb2eb6620f9b48068872d35f7943022722fc459311c60979` | да |
| `SDL_ttf.dll` | `8d9072192143f1dc6a3e0a61c3cb3c00e1dbc8bfaa76ec984fb1eb0a9c26cd84` | да |
| `alut.dll` | `d81dea8e88e35c319f7f2d8aaeb14c63a4986131492d3df860d1f2c18b844590` | да |
| `cg.dll` | `d122a8a63677bee4a7202de8ad58220ca8dcd11ba819d8b103fcc537d11aa2e5` | да |
| `cgGL.dll` | `cf5bdc81dff3e4f820768ce80feb3714fa1a753b5acbef7a2fe9e5bab026a1be` | да |
| `jpeg.dll` | `ac3f25027c9725fb6c6a4d54b3764b08cd99928a395b1cfe8682bb447b3790be` | да |
| `libogg.dll` | `7b92204eb40fed1846f17f2053997cc1d031bd00e4b5e7973c795183a2df93d9` | да |
| `libpng13.dll` | `34f1b7455996d2d47b89e3887af6dc38f5ac6284adb07058e41640b3cadf8df9` | да |
| `libtheora.dll` | `cad233e2d0ca9af94a7e84d6b49bab26d5e32279073d701d9477a72abe38e9ad` | да |
| `libvorbis.dll` | `fcf63e2818fc615b00706998d4a0653134f1b839a78dbaceaa3bccadb8763ae7` | да |
| `libvorbisfile.dll` | `cdc1c2fb1db3631ec92c6ac49f078e35699a384e5688ca68b0274a7a13e8987c` | да |
| `zlib1.dll` | `8aaf9e851021d1afab9e2b93c9e796d37dd31c114a76476e6c00bd8931ee9446` | да |

### DLL из SDK, которой нет в игре

```text
fltkdll.dll  effcbd9ad560cccbc6f3e5a335d09a5d01874f7d787ecb5e210995cbb3d6eac8
```

Отсутствие в игре не доказывает само по себе, что DLL никогда не использовалась в другой конфигурации, но в исследованной Windows-конфигурации импорт не найден.

### DLL игры, которых нет в SDK

```text
BlackBox.dll
keyhook.dll
libpng12.dll
msvcp71.dll
msvcr71.dll
wrap_oal.dll
```

Особенности:

- `wrap_oal.dll` — OpenAL Soft/Creative wrapper старого игрового дистрибутива, metadata: `2.1.4.0, Creative Labs OpenAL32`; это не то же самое, что SDK-файл `OpenAL32.lib`;
- `libpng12.dll` — отдельный ABI-файл PNG 1.2.10, тогда как SDK содержит `libpng13.dll` 1.2.7;
- `msvcp71.dll` и `msvcr71.dll` — старый Microsoft Visual C++ .NET runtime;
- `BlackBox.dll` и `keyhook.dll` не представлены в SDK, их назначение по одному имени нельзя надёжно объявить частью открытого SDK.

## 6. Что такое `fltkdll.dll`

`fltkdll.dll` — динамическая сборка **FLTK (Fast Light Toolkit) версии 1.1.8**. Это не библиотека физики, не звуковой движок и не игровой ассет. FLTK — старый кроссплатформенный GUI toolkit: окна, кнопки, диалоги, выбор файлов, простые сообщения.

### Какой код её использует

Единственное найденное фактическое подключение FLTK в исходниках:

```text
Engine/Sources/HPL1/HPL/Implementation/LowLevelSystemSDL.cpp:31
```

```cpp
#ifndef WIN32
// Include FLTK
#include "FL/fl_ask.H"
#endif
```

Для Windows макрос `WIN32` определён, поэтому этот include не компилируется. Поиск по исходникам и `.vcxproj` не нашёл вызова API `fltkdll.dll` и не нашёл явной зависимости от `fltkdll.dll` как runtime DLL.

### Зачем FLTK оставили в SDK

Исторически HPL1 имел платформенный слой для Unix/POSIX, где FLTK мог показывать простые диалоги/сообщения. В Windows-ветке использовались Windows API и SDL, а условный FLTK-код отключён.

`.vcxproj` всё же добавляет `fltk.lib` в `AdditionalDependencies` у старых конфигураций. Это, вероятнее всего, остаток общего/старого набора линковки. Само наличие `fltk.lib` в XML не доказывает загрузку `fltkdll.dll`: статическая `.lib`, import library и runtime DLL — разные вещи.

Практический вывод: для исследованной 32-битной Windows-цели `fltkdll.dll` выглядит как неиспользуемый остаток SDK. Удалять её из защищённого SDK в рамках этой работы не следует; достаточно не считать её обязательной DLL игры без отдельной проверки загрузки.

## 7. Группировка по способу получения зависимости

### 7.1. Можно взять из пользовательской игры — при соблюдении лицензий и прав

Побайтово совпадающие runtime DLL:

```text
Newton.dll
SDL.dll
SDL_image.dll
SDL_ttf.dll
alut.dll
cg.dll
cgGL.dll
jpeg.dll
libogg.dll
libpng13.dll
libtheora.dll
libvorbis.dll
libvorbisfile.dll
zlib1.dll
```

Это технический факт о совпадении с установленной у пользователя игрой. Он не является разрешением включать эти DLL в распространяемый GPL-репозиторий или в готовый дистрибутив. Пользователь должен иметь законную копию игры, а лицензии проприетарных компонентов нужно соблюдать отдельно.

Практически также нужно учитывать DLL игры, отсутствующие в SDK (`wrap_oal.dll`, старые MSVC runtime и другие): одной папки `Engine/SDK/Libraries` недостаточно для точного воспроизведения старого игрового окружения.

### 7.2. Можно собрать из открытых исходников или получить из соответствующих upstream-пакетов

С относительно ясной открытой лицензией в найденных заголовках:

- SDL 1.2.11 и SDL_image 1.2.5 — LGPL-линейка;
- SDL_ttf 2.0.8 — исторически GNU Library GPL в заголовке;
- Ogg, Vorbis, Theora — BSD-style Xiph license;
- AngelScript 2.7.1b — permissive zlib-like разрешение;
- FLTK 1.1.8 — GNU Library GPL/LGPL-линейка;
- zlib — известная permissive-лицензия upstream, но license-файл в данном SDK отсутствует;
- libpng и JPEG — открытые upstream-проекты, но точные версии и тексты лицензий в SDK не приложены.

Для совместимости с оригиналом важны именно старые ABI и 32-битная сборка. «Собрать более новую версию» не означает получить совместимую замену.

### 7.3. Проблемные зависимости

1. **Newton 1.x.** Точная версия не указана, в SDK нет отдельного лицензионного текста. Newton нельзя заменять другой физикой: это изменило бы поведение игры.
2. **NVIDIA Cg 1.5.x.** Проприетарный runtime и redistributable-условия NVIDIA; открытая пересборка из исходников не является обычным вариантом.
3. **Старые бинарные артефакты без документов.** `alut.dll`, `jpeg.dll`, `libpng13.dll`, `zlib1.dll`, `glaux.lib` не сопровождаются отдельными лицензиями/точными версиями в SDK.
4. **Старое окружение игры.** `wrap_oal.dll`, `libpng12.dll`, `msvcp71.dll`, `msvcr71.dll`, `BlackBox.dll`, `keyhook.dll` отсутствуют в SDK и требуют отдельного решения, если цель — повторить именно старую поставку игры.
5. **FLTK DLL.** `fltkdll.dll` присутствует в SDK, но не нужна обнаруженной Windows-ветке по статическому анализу; считать её обязательной зависимостью без runtime-проверки нельзя.

## 8. Итог

SDK содержит полный исторический набор для 32-битного HPL1, но это не единый современный пакет с чистыми лицензиями и согласованными версиями. Технически значительная часть DLL уже есть в законной пользовательской копии и побайтово совпадает с SDK. Одновременно критические компоненты Newton и Cg нельзя автоматически считать свободно распространяемыми, а `fltkdll.dll` — обязательной DLL Windows-игры.

Проверка была статической: SDK и игру не запускали, бинарники не заменяли, ничего не устанавливали и не изменяли.
