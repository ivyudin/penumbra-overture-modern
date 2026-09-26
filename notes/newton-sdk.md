# Newton Game Dynamics 1.53 SDK: источники и совместимость

Дата проверки: 2026-09-26–2026-09-27
Проект: Penumbra: Overture (Win32/x86)

## Краткий вывод

Найден наиболее сильный источник происхождения SDK: архивированная страница официального сайта Newton Game Dynamics за июль 2006 года, где правообладатель размещал ссылку на `NewtonWin-1.53.zip`. Архив Wayback также хранит сам Win32 ZIP.

Локальный `C:\penumbra\deps\NewtonWin-1.53.zip` содержит единственный внешний файл `setup.exe`. Установщик не запускался: `setup.exe` извлечён из ZIP, а его внутреннее дерево распаковано `innoextract` 1.9 в `C:\penumbra\deps\newton-1.53`. Внутри находятся `app\doc\license.txt`, `app\sdk\Newton.h`, DLL и четыре варианта библиотек SDK.

Поэтому на 2026-09-27 результат такой:

- оригинальные `Newton.h`, `newton.lib` и DLL в репозиторий не добавлять;
- не называть Newton 1.53 open source, zlib-лицензированным или свободно распространяемым SDK;
- заголовок `C:\penumbra\deps\newton-1.53\app\sdk\Newton.h` побайтно совпадает с `C:\penumbra\build\deps-sdk-overlay\Include\Newton.h` (SHA-256 `560e3ae2ace47398d6148fff277d8e5193d152f98b04d71ab284c16f5ff8decf`);
- `build\deps-sdk-overlay\Libraries\Newton.lib` не является побайтной копией SDK import library: overlay был заново сгенерирован из игровой DLL скриптом `tools\make-import-libs.ps1`;
- подлинный заголовок содержит 229 API-объявлений; они один к одному совпадают по именам с 229 экспортами игровой DLL, а все 95 различных идентификаторов вызова, найденных в HPL, экспортируются DLL;
- это проверка соответствия имён, но не независимое полное доказательство ABI: экспортная таблица DLL не содержит типов параметров, calling convention и layout структур.

SDK теперь извлечён только во внешний каталог; сборка не запускалась, `PENUMBRA_NEWTON_SDK_DIR` не переключался, исходники HPL/игры и содержимое `game` не изменялись.

## 0. Проверка запрошенного `doc/license.txt`

### Что подтверждено напрямую

1. Локальный пакет существует по пути `C:\penumbra\deps\NewtonWin-1.53.zip`.
2. Внешний ZIP содержит только `setup.exe`; запись `doc/license.txt` в его оглавлении отсутствует.
3. `setup.exe` — самораспаковывающийся архив Inno Setup; он не запускался.
4. Вложенный `setup.exe` извлечён и прочитан `innoextract` 1.9. SDK распакован в `C:\penumbra\deps\newton-1.53`.
5. Лицензия прочитана непосредственно из `C:\penumbra\deps\newton-1.53\app\doc\license.txt`.

### Дословные фрагменты из `doc/license.txt` SDK 1.53

Заголовок и версия:

> Newton Game Dynamics SDK License Version 1.53
> Copyright 2003-2006 Newton Game Dynamics. All rights reserved.

Грант лицензиату:

> Newton Game Dynamics Limited grants to the LICENSEE and the LICENSEE hereby accepts a perpetual
> nontransferable and nonexclusive license to use and distribute the SOFTWARE, for any purpose.
> In addition, the following conditions apply:

Пункт о распространении:

> 4) The LICENSEE may not redistribute the SOFTWARE, except as part of a compiled software program that is
> not itself a physics library.

Перед этим в редакции 1.53 также присутствуют условия «as-is» и удаления файлов при отказе от условий. В тексте нет слов `personal use` или отдельного явного разрешения «личного использования».

### Сверка с цитатами `SDKLicense.html` Version 1.52

- Заголовок отличается: извлечённый файл прямо говорит **Version 1.53**, архивная HTML-страница — **Version 1.52**.
- Текст гранта совпадает дословно после удаления разрывов строк и пробельного форматирования.
- Пункт 4 о распространении совпадает дословно после удаления разрыва строки.
- Это не одна и та же редакция по номеру версии: в `license.txt` 1.53 есть также вступительные условия гарантии и прекращения лицензии, которые не были приведены в цитате HTML-страницы. Поэтому корректный вывод — цитируемые условия совпадают, но весь документ нельзя назвать идентичным; HTML подтверждает редакцию 1.52, а локальный файл — редакцию 1.53.

Вместо отдельного разрешения «личного использования» обе формулировки дают непередаваемую, неисключительную лицензию `to use and distribute the SOFTWARE, for any purpose`, после чего ограничивают способ перераспространения. Это не основание считать SDK свободно распространяемым компонентом.

## 1. Что требуется проекту

В `CMakeLists.txt` проект ожидает корень отдельного внешнего Newton SDK:

- `PENUMBRA_NEWTON_SDK_DIR/app/sdk/Newton.h`.

`PENUMBRA_IMPORT_LIBS_DIR` содержит `newton.lib`, локально созданную `tools/make-import-libs.ps1` из `C:\penumbra\game\Newton.dll`, а также import-библиотеки SDL. CMake не использует ни одну библиотеку из SDK: это гарантирует соответствие именно DLL из пользовательской копии игры.

`PENUMBRA_DEPS_DIR` — отдельный legacy overlay для Cg, OpenAL и Ogg/Theora/Vorbis; он не заменяет Newton SDK и не является местом, откуда CMake берёт `Newton.h` или `newton.lib`.

Сборка жёстко ограничена Windows Win32/x86, потому что используемая Newton 1.x DLL — 32-разрядная. HPL1 подключает заголовок через:

```cpp
#include <Newton.h>
```

В репозитории нет собственного `Newton.h` и нет `newton.lib`. Это правильно соответствует цели проекта: сторонний SDK не вендорится вместе с GPL-кодом.

## 2. Найденный официальный исторический источник

### 2.1. Архивная страница загрузок

**Ссылка:**

- [официальная страница загрузок, capture 2006-07-24](https://web.archive.org/web/20060724101800id_/http://www.newtondynamics.com/downloads.html)

На странице указано:

- `Newton Game Dynamics SDK 1.53` — `For Win32`;
- отдельные сборки для Mac и Linux;
- ссылка на лицензию;
- пояснение, что `license.txt` входит в SDK в каталоге `doc`;
- исходная ссылка `downloads/NewtonWin-1.53.zip`.

Wayback CDX показывает для Win32-архива capture:

- исходный URL: `http://www.newtondynamics.com/downloads/NewtonWin-1.53.zip`;
- дата capture: `2006-07-24 10:18:22 UTC`;
- MIME: `application/zip`.

### 2.2. Сам архив Win32

**Ссылка на архивную копию:**

- [NewtonWin-1.53.zip, capture 2006-07-24](https://web.archive.org/web/20060724101822id_/http://www.newtondynamics.com/downloads/NewtonWin-1.53.zip)

При первоначальной проверке архивной копии выполнен только HTTP HEAD-запрос, без скачивания её тела. Ответ сообщает:

- `Content-Type: application/zip`;
- размер: `15,187,263` байта;
- исходная дата: 24 июля 2006 года;
- исходный `Last-Modified`: 25 мая 2006 года.

Позднее проверен отдельный локальный файл `C:\penumbra\deps\NewtonWin-1.53.zip`; его внешнее содержимое и извлечение внутреннего дерева описаны в [разделе 0](#0-проверка-запрошенного-doclicensetxt). Извлечённый каталог имеет такую структуру верхних двух уровней:

```text
newton-1.53/
└── app/
    ├── doc/
    ├── sdk/
    │   ├── customJoints/
    │   ├── dll/
    │   ├── dll_double/
    │   ├── lib_mt/
    │   ├── lib_mt_double/
    │   ├── lib_st/
    │   └── lib_st_double/
    └── samples/
        ├── bin/
        ├── common/
        ├── gl/
        ├── toolBox/
        └── tutorial_*/
```

Основной заголовок находится в `app\sdk\Newton.h`. Import library, соответствующая DLL, находится в `app\sdk\dll\Newton.lib`; статические варианты находятся в `lib_mt`, `lib_st` и их `_double` вариантах. Это подтверждает прямое происхождение проверенного заголовка из внутреннего SDK, но не даёт разрешения распространять его в репозитории.

### 2.3. Лицензионная страница

**Ссылка:**

- [SDKLicense.html, capture 2006-07-24](https://web.archive.org/web/20060724101800id_/http://www.newtondynamics.com/SDKLicense.html)

Страница загрузок открывала её как `SDKLicense.html`. Текст начинается так:

> Newton Game Dynamics SDK License
> Version 1.52
> Copyright 2003-2006 Newton Game Dynamics. All rights reserved.

Ключевые условия, переданные простыми словами:

1. выдаётся бессрочная, непередаваемая и неисключительная лицензия использовать и распространять SOFTWARE;
2. запрещено reverse engineer компьютерного алгоритма;
3. нельзя искажать происхождение SOFTWARE;
4. нужно указывать использование Newton Game Dynamics в splash/about/instructions/packaging;
5. нельзя распространять SOFTWARE отдельно — исключение сделано для compiled software program, который сам не является physics library;
6. требуется уведомлять `www.newtondynamics.com` о продуктах, использующих Newton;
7. ПО предоставляется «as-is» без гарантии.

Внизу указаны Julio Jerez и Alain Suero.

#### Степень уверенности

Это сильное свидетельство условий, действовавших на официальном сайте рядом со страницей SDK 1.53. Заголовок HTML-лицензии говорит **1.52**, тогда как извлечённый `doc/license.txt` прямо говорит **1.53**: процитированные грант и пункт 4 совпадают после нормализации переносов строк, но это разные редакции, и вступительная часть документов не идентична.

Практический юридический вывод осторожнее и важнее номера версии: найденные условия явно не дают основания свободно положить оригинальный `Newton.h` в публичный GPL-репозиторий. В частности, ограничение на отдельное распространение SDK и непередаваемый характер лицензии несовместимы с предположением о свободном вендоринге без отдельного разрешения правообладателя.

### 2.4. Добросовестная попытка уведомления правообладателя

Пункт 5 лицензии 1.53 требует уведомить `www.newtondynamics.com` о продуктах, использующих Newton Game Dynamics. 2026-09-27 выполнена попытка открыть `https://www.newtondynamics.com` современным HTTPS-клиентом. Соединение не дошло до HTTP-ответа: проверка TLS была отклонена из-за просроченного сертификата. Поэтому обычным безопасным способом сайт недоступен; рабочий канал для предусмотренного лицензией уведомления не подтверждён.

Это техническая запись о добросовестной попытке, а не юридическое заключение об исполнении лицензионного условия. Следует повторно проверить официальный канал, если он появится.

## 3. Сопоставление возможных источников

| Источник | Что проверено | Статус для этого проекта |
|---|---|---|
| Архивная официальная страница Newton, 2006 | Название 1.53, Win32-ссылка, ссылка на license и указание `license.txt` в SDK | **Лучшее доказательство происхождения**, но не современная гарантия прав |
| Архивный `NewtonWin-1.53.zip` | Архивная копия: HEAD, правильное имя, capture, размер; локальный ZIP: Inno Setup `setup.exe`, из которого извлечено внутреннее дерево | **Точный локально проверенный SDK-кандидат**; лицензия, заголовок и библиотеки прочитаны напрямую |
| Архивный `SDKLicense.html` | Прочитан текст лицензии Version 1.52 и ограничения | **Сильное предупреждение о проприетарности**, не точная копия `license.txt` 1.53 |
| `MADEAPPS/newton-dynamics` | README, репозиторий, видимые tags | Современная/поздняя история; tags 3.x/4.x, 1.53 нет; не источник 1.53 |
| `JulioJerez/newton-dynamics` | README и указанный successor | Современный проект с zlib-лицензией для позднего кода; доказательства retroactive relicensing 1.53 нет |
| ScummVM `engines/hpl1/.../Newton.h` | Заголовок vendored Newton | Newton 2.36, не ABI 1.53; не подходит |
| OpenMoBu `Src_Archive/constraint_NewtonPhysics/Newton.h` | Vendored заголовок, отдельные API-строки | Похоже на ранний 1.x, но нет доказанного номера 1.53 и явной лицензии; не использовать как юридический источник |
| MSPhysics | `Newton.h` из Newton 3.14 | Не подходит к DLL 1.x |
| `sigmaco/newton-v2.36` | Заголовок/репозиторий Newton 2.36 | Не 1.53; условия не дают основания использовать для этого проекта |
| `JernejL/NewtonBinaries` | Наличие headers/binaries и ссылка на MADEAPPS | Версия 1.53 и права не подтверждены; не использовать |
| Debian/Ubuntu/Fedora package search | Поиск Newton Game Dynamics, `Newton.h`, `libnewton-dev`; copyright-пакет не найден | Отрицательный результат; свободный пакетный источник не обнаружен |

Полезные ссылки для проверки современного дерева:

- [MADEAPPS/newton-dynamics](https://github.com/MADEAPPS/newton-dynamics)
- [теги MADEAPPS/newton-dynamics](https://github.com/MADEAPPS/newton-dynamics/tags)
- [JulioJerez/newton-dynamics](https://github.com/JulioJerez/newton-dynamics)
- [ScummVM Newton.h](https://github.com/scummvm/scummvm/blob/master/engines/hpl1/engine/libraries/newton/Newton.h)
- [OpenMoBu Newton.h](https://github.com/Neill3d/OpenMoBu/blob/master/Src_Archive/constraint_NewtonPhysics/Newton.h)
- [MSPhysics Newton 3 header](https://github.com/AntonSynytsia/MSPhysics/blob/master/C%2B%2BExtension/ThirdParty/NewtonDynamics/dgNewton/Newton.h)
- [Debian package search](https://packages.debian.org/search?keywords=Newton%20Game%20Dynamics&searchon=names&suite=all&section=all)
- [Ubuntu package search](https://packages.ubuntu.com/search?keywords=newton&searchon=names)
- [Fedora package search](https://packages.fedoraproject.org/search?query=newton)

## 4. Что известно о DLL из пользовательской копии игры

Проверялась только `C:\penumbra\game\Newton.dll`; файл не изменялся.

| Свойство | Результат |
|---|---|
| Формат | PE32 |
| Архитектура | x86 (`machine 0x14c`) |
| PE timestamp | `2006-05-25 04:32:36 UTC` |
| Размер | 446 464 байта |
| SHA-256 | `69e6f1ba9d02e7febefcb6df9bfc6a5a8d8ed78fa659e86b06ca301bfac894ee` |
| Именованные экспорты | 229 |
| Ordinal base | 1 |

В строках DLL есть:

```text
Newton Game Dynamics is the property of Julio Jerez.
```

В экспортной таблице присутствуют все функции Newton, которые непосредственно вызываются HPL1, в том числе:

- создание/уничтожение мира и шаг симуляции: `NewtonCreate`, `NewtonDestroy`, `NewtonUpdate`;
- размеры мира и модели solver/friction;
- collision primitives, tree/compound collision и `NewtonCollisionCollide`;
- создание и настройка bodies;
- материалы и callbacks контактов;
- ball, hinge, corkscrew и slider joints;
- `NewtonWorldRayCast` и операции freeze/unfreeze.

### 4.1. Сверка имён с подлинным заголовком

Для технической проверки использовался извлечённый файл `C:\penumbra\deps\newton-1.53\app\sdk\Newton.h`. Его SHA-256 — `560e3ae2ace47398d6148fff277d8e5193d152f98b04d71ab284c16f5ff8decf`; он совпадает с SHA-256 `C:\penumbra\build\deps-sdk-overlay\Include\Newton.h`. Размер обоих файлов — 38 097 байт, `diff -u` не нашёл различий. Таким образом, прежняя проверка по overlay уже использовала тот же текст подлинного SDK, что подтверждено теперь напрямую.

Сопоставление объявлений `NEWTON_API`, экспортов игровой `Newton.dll` и исходников HPL дало такой результат:

| Проверка | Результат |
|---|---:|
| Уникальные API-объявления в подлинном `Newton.h` | 229 |
| Именованные экспорты игровой DLL | 229 |
| Объявления заголовка, отсутствующие в DLL | 0 |
| Экспорты DLL, отсутствующие в заголовке | 0 |
| Различные идентификаторы вида `Newton…(` в HPL | 95 |
| Такие идентификаторы, отсутствующие в DLL | 0 |

Иными словами, поверхность API по именам совпадает полностью, а HPL не ссылается на неэкспортируемую функцию. Счётчик 95 включает исходники и заголовки `engine` и `game` и ищет синтаксис вызова; он не предназначен для измерения числа фактических выполнений.

### 4.2. Сверка `Libraries\Newton.lib`

У извлечённого SDK нет каталога с именем `Libraries`: соответствующая import library находится в `app\sdk\dll\Newton.lib` (рядом с `app\sdk\dll\Newton.dll`). Сравнение с `C:\penumbra\build\deps-sdk-overlay\Libraries\Newton.lib`:

| Файл | Размер | SHA-256 |
|---|---:|---|
| SDK `app\sdk\dll\Newton.lib` | 62 540 | `af6de68412ba89362c5a0f65185d896e24db0c168d3cf62428b83c72b38403e0` |
| overlay `Libraries\Newton.lib` | 62 536 | `6a0b73181943f32d2cdde83f9b034d6666596e94d6fdcff5d58d8c807a82f40e` |

Библиотеки не совпадают: overlay короче на 4 байта, а `cmp` сообщает 37 366 отличающихся позиций (до конца более короткого файла). Все четыре статические библиотеки SDK (`lib_mt`, `lib_st`, `lib_mt_double`, `lib_st_double`) также имеют другие размеры и хэши и не являются этим import library. Это ожидаемо: `tools\make-import-libs.ps1` строит overlay заново из экспортов пользовательской `Newton.dll` через `dumpbin /exports` и `lib /def`, а не копирует библиотеку из SDK. Различие `.lib` не означает различие заголовка или экспортных имён; ABI-проверка выше выполнена отдельно по заголовку и DLL.

Но экспортная таблица DLL не содержит сигнатур. Она не даёт независимого подтверждения:

- типов всех параметров и результатов;
- calling convention;
- точных callback-прототипов;
- `const`, `float`/`int` и указательных типов;
- layout структур и ABI-порядка полей.

Поэтому эта сверка существенно подтверждает совместимость имён и то, что заголовок подходит для линковки, но не заменяет подтверждения лицензии SDK и не доказывает полную ABI-идентичность.

## 5. Запасные варианты

### Сгенерировать заголовок по экспортам

Не рекомендуется и сознательно не делалось. Экспорты позволяют увидеть только имена. Ошибка в callback или параметрах может привести к повреждению стека и трудноуловимым ошибкам физики. Пользователь отдельно решил не идти этим путём.

### Взять Newton 2/3/4

Не является заменой. Даже при похожих названиях функций меняются API, типы, ABI и поведение физики. Кроме того, проект обязан сохранить Newton 1.x, потому что именно он определяет ощущение оригинальной игры.

### Взять заголовок из другого проекта

ScummVM использует 2.36, а найденные заголовки Newton 3.x относятся к другим API. OpenMoBu выглядит технически интересным историческим материалом, но без точной версии и явной лицензии его нельзя рекомендовать как законный источник для публичного проекта.

## 6. Рекомендация

1. **Не вендорить `Newton.h`, `newton.lib` или DLL** в репозиторий Penumbra.
2. Считать архивную официальную ссылку на `NewtonWin-1.53.zip` самым сильным найденным источником происхождения, но обозначать её именно как историческую копию сайта правообладателя, а не как доказанно свободный SDK.
3. Хранить извлечённый SDK вне репозитория, например в отдельном каталоге, который передаётся как `-DPENUMBRA_NEWTON_SDK_DIR=...`. В этой проверке каталог уже подготовлен, но переменная сборки не переключалась.
4. Перед использованием учитывать условия `app\doc\license.txt`: публично распространять оригинальные header, import library или DLL без разрешения правообладателя не следует.
5. В инструкции проекта описывать только пользовательский dependency-step: исходники проекта остаются GPLv3, а Newton SDK и DLL остаются отдельными пользовательскими компонентами с их собственными условиями.

Итоговая формулировка: **точный исторический SDK извлечён и технически проверен, но свободного законного источника для включения `Newton.h` в репозиторий не найден**. Для воспроизводимой локальной сборки наиболее реалистичен пользовательский экземпляр архивного Newton Win32 SDK при соблюдении его лицензии; решение о переключении `PENUMBRA_NEWTON_SDK_DIR` остаётся за пользователем.
