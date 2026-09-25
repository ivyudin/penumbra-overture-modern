# Щелчки в звуке и совместимость с OpenAL Soft

Дата исследования: 2026-09-25. Сборка: Windows Win32 Release; каталог для ручного теста — `C:\penumbra\build\run-work5`.

## Краткий итог

- Установлена конкретная ошибка выбора OpenAL-устройства: исторический запасной вариант использовал строку `"NULL"`, а не указатель `NULL`. При отсутствии имён `"Generic Software"` и `"NULL"` OpenAL Soft не мог инициализироваться. В OALWrapper добавлена попытка `alcOpenDevice(NULL)`, если явно названное устройство не открылось.
- Обнаружен сильный кандидат на причину щелчков: при настройках предыдущего запуска `StreamUpdateFreq=10` и `UseThreading=true` поток обновления ждёт минимум 100 мс, а очередь из четырёх фактических буферов по 4096 байт содержит лишь около 93 мс звука для PCM 44,1 кГц stereo 16 bit. Число буферов по умолчанию увеличено с 4 до 8 (около 186 мс в том же примере). Это обоснованная профилактика underrun, **не доказательство**, что каждый наблюдавшийся щелчок имел именно эту причину.
- Win32 Release собран после каждой правки исходного кода, готовый `Penumbra.exe` помещён в `run-work5`. **Игру не запускали** — проверить звук и работу OpenAL Soft нужно вручную.
- `tools/make-import-libs.ps1` переведён полностью на английский ASCII без изменения алгоритма. Фактический запуск PowerShell с `-ExecutionPolicy Bypass` не состоялся: защита командного инструмента отклоняла вызов **до старта PowerShell**. Проверки кодировки и `git diff --check` прошли; успешное исполнение скрипта этим не подтверждено.

## 1. Почему OpenAL Soft мог не запускаться

В `engine/sources/impl/LowLevelSoundOpenAL.cpp:220` движок Windows задаёт имя software-устройства `"Generic Software"`. После неудачной инициализации он повторяет попытку с `msDeviceName = "NULL"` (`:238`) и в случае второй неудачи выдаёт `Failed! Check your OpenAL installation` (`:243`). Эта строка ошибки сама по себе не доказывает несовпадение разрядности DLL.

Место непосредственного открытия устройства — `oalwrapper/sources/OAL_Device.cpp:93-111`:

```cpp
if(acParams.msDeviceName.empty())
    mpDevice = alcOpenDevice(NULL);
else
    mpDevice = alcOpenDevice( acParams.msDeviceName.c_str() );

if(mpDevice == NULL && !acParams.msDeviceName.empty())
{
    LogMsg("",eOAL_LogVerbose_Low, eOAL_LogMsg_Error,
        "Could not open device '%s'; trying the system default device\n",
        acParams.msDeviceName.c_str() );
    mpDevice = alcOpenDevice(NULL);
}
```

До исправления оба непустых имени передавались буквально, в том числе `alcOpenDevice("NULL")`: это **не** то же самое, что `alcOpenDevice(NULL)` — выбор устройства по умолчанию. Если OpenAL Soft не предоставляет историческое имя `"Generic Software"`, теперь OALWrapper сразу пытается открыть default device. При существующем именованном устройстве поведение не меняется. Если обе попытки неудачны, первоначальная обработка ошибки сохраняется. Прежняя дополнительная попытка движка со строкой `"NULL"` остаётся, но уже не мешает корректной попытке открыть default device внутри OALWrapper.

В старых журналах `notes/hpl-work4.log` и `notes/hpl-steam.log` успешно открывалось `Generic Software` от Creative Labs (`OpenAL 1.1`), поэтому они подтверждают только работу прежней DLL, а не OpenAL Soft. DLL `OpenAL32.dll` в проверенных каталогах `build/run-work5` не было; конкретную подменявшуюся пользователем DLL и её x86/x64-разрядность проверить не удалось. `Penumbra.exe` — **PE32 Intel i386**, поэтому DLL в каталоге приложения для проверки должна быть **32-битной**. Неподходящая DLL, отсутствующие нужные экспорты или сбой самого аудиоустройства всё ещё могут препятствовать запуску; утверждать, что fallback уже испытан с OpenAL Soft, нельзя.

## 2. Разбор потокового звука

Фактическая строка из `build/run-work4/config/default_settings.cfg`:

```xml
<Sound Volume="1.000000" UseSoundHardware="false" MaxSoundChannels="32" StreamUpdateFreq="10" UseThreading="true" MaxMonoChannelsHint="0" MaxStereoChannelsHint="0" />
```

У неё нет `StreamBufferSize` и `StreamBufferCount`, поэтому `game/Init.cpp:409-410` использует значения по умолчанию. До правки они составляли соответственно `64` и `4`. OALWrapper принимает размер буфера только от `STREAMING_BLOCK_SIZE = 4096` байт (`oalwrapper/include/OALWrapper/OAL_Stream.h`, `OAL_Types.h`), поэтому `64` игнорируется, а реальный размер равен **4096 байт** (`oalwrapper/sources/OAL_Stream.cpp`).

В `oalwrapper/sources/OAL_SourceManager.cpp:92` задано `mlThreadWaitTime = 1000/alUpdateFreq`, а поток обновления вызывает `UpdateStreaming()` и затем `SDL_Delay(lWaitTime)` (`:330-341`). При 10 Гц номинальная задержка — 100 мс между проходами, не считая времени декодирования, чтения и возможного опоздания планировщика. OGG декодируется через `ov_read()` прямо при заполнении очереди в `oalwrapper/sources/OAL_OggStream.cpp`; отдельного worker-потока декодирования для каждого OGG нет.

Иллюстрация для PCM 44 100 выборок/с × 2 канала × 2 байта/выборку = 176 400 байт/с:

| Очередь | Приблизительный запас |
| --- | ---: |
| До правки: 4 × 4096 байт | 92,9 мс |
| После правки: 8 × 4096 байт | 185,8 мс |

Это оценка именно для указанного формата; у mono или другого sample rate запас будет иным. Когда очередь успевает опустеть, исходник переходит в состояние `Busy_BufferUnderrun`, после чего код в `oalwrapper/sources/OAL_Source.cpp` вызывает `LowLevelPlay()` для повторного запуска. Такой разрыв может восприниматься как щелчок. Удвоение числа буферов по умолчанию в `game/Init.cpp:410` создаёт запас относительно паузы 100 мс, но не защищает от любой длительной остановки потока. Явно заданное пользователем `StreamBufferCount` имеет прежний приоритет; частота и размер буфера не изменены.

### Связь с FPS, таймерами и компилятором

- При `UseThreading=true`, как в проверенной конфигурации, `OAL_Update()` возвращается, если работает поток OALWrapper (`oalwrapper/sources/OAL_Init.cpp`). Поэтому обновление OGG-очереди не привязано напрямую к FPS игрового цикла, хотя сильная нагрузка/планировщик всё равно способны задержать звуковой поток.
- При `UseThreading=false` обновление идёт из `cLowLevelSoundOpenAL::UpdateSound()` через `OAL_Update()` и задержки игрового кадра могут вызвать пропуски. Проверенная конфигурация этого режима не использует.
- Системный модуль игры использует `SDL_GetTicks()`; поток OALWrapper ждёт через `SDL_Delay()`. Задержка сна не гарантирует точного момента пробуждения. Доказательств, что смена CRT сама по себе создаёт щелчки, нет.
- В старом проекте `ref/OALWrapper/OALWrapper.vcproj` Release указан `/O2`, `/Oi`, `/Gy`, `/GL`; современная конфигурация MSVC Release использует `/O2 /Ob2` и отменяет `/Gy`, `/Oi`, `/GL` для целей. Старый проект не задаёт явно модель FPU. Это отличия сборки, но данных, связывающих их с щелчками, нет; флаги и FPU не менялись.
- Побайтовое сравнение `oalwrapper/sources/OAL_Stream.cpp`, `OAL_OggStream.cpp`, `OAL_SourceManager.cpp` и `engine/sources/impl/LowLevelSoundOpenAL.cpp` с соответствующими файлами в `C:\penumbra\ref` не выявило различий. `ref` не изменялся.

## 3. Внесённые изменения и проверки

| Файл | Изменение |
| --- | --- |
| `oalwrapper/sources/OAL_Device.cpp` | При неудаче именованного устройства пробовать `alcOpenDevice(NULL)` и записывать это в журнал. |
| `game/Init.cpp` | Значение `StreamBufferCount` по умолчанию: `4 → 8`. |
| `tools/make-import-libs.ps1` | Только английские сообщения и комментарии вместо кириллицы; алгоритм создания `.def`/`.lib` прежний. |

После правки OALWrapper, после перевода PowerShell-скрипта и после изменения числа буферов отдельно запускалась команда:

```text
C:\penumbra\build\cmake-dist\bin\cmake.exe --build C:\penumbra\build\work-vs4 --config Release --target PenumbraOverture --parallel 4
```

Во всех трёх случаях получен `C:\penumbra\build\work-vs4\Release\Penumbra.exe`. При первой сборке появилось существовавшее предупреждение `C4018` о signed/unsigned в `OAL_Device.cpp:327`, не связанное с добавленной веткой; сборка завершилась успешно. `git diff --check` не нашёл ошибок пробелов. Для `.ps1` Git предупреждает о будущем приведении LF к CRLF — не об ошибке содержимого.

Скрипт проверен как `text/plain; charset=us-ascii`; ASCII является подмножеством UTF-8 и не зависит от трактовки UTF-8 без BOM в Windows PowerShell 5.1. Попытки запустить `powershell.exe -NoProfile -ExecutionPolicy Bypass` (включая проверку синтаксиса) были отклонены защитой командного инструмента до запуска процесса. Таким образом **исполнение скрипта с `-ExecutionPolicy Bypass` не проверено**. Для отдельной проверки требуется Developer PowerShell с доступными `dumpbin.exe` и `lib.exe`; результат лучше направлять в новый пустой каталог внутри `build`, а DLL брать только из законной копии игры. Скрипт не перезаписывает существующие `.def`/`.lib`.

`C:\penumbra\build\run-work5` создан на основе `run-work4`; в него скопирован новый Win32 Release `Penumbra.exe`. Проверено: обе копии `PE32 Intel i386`, SHA-256 обеих — `73b28c7ccb4abfa2ba998896e32ca626be055b3d6341a46b8b33e1046d7bbaeb`. `OpenAL32.dll` в `run-work5` нет — OpenAL Soft туда не добавлялась. Игровые ассеты, папка Steam, Newton, Cg и рендер не менялись. **Игра не запускалась.**

## 4. Что проверить вручную

1. Запустить `C:\penumbra\build\run-work5\Penumbra.exe` со штатной OpenAL и сравнить музыку/длинные OGG-звуки с прежним `run-work4`: появились ли щелчки, исчезли ли они, когда и где слышны. Игру в рамках этой работы не запускали.
2. Для отдельной пробы OpenAL Soft использовать только её **32-битную** `OpenAL32.dll` в **`run-work5`**, не заменяя системную или Steam DLL. Наличие имени `Generic Software` не обязательно: если первая попытка неудачна, OALWrapper попробует устройство по умолчанию. Проверить журнал инициализации: какое устройство открылось и появилась ли строка `Could not open device 'Generic Software'; trying the system default device`. Если лог OALWrapper настроен на низкую подробность и строки нет, сообщить хотя бы итоговый `hpl.log` и симптомы.
3. Если щелчки сохранятся, нужны конкретная сцена/звук, примерная длительность и частота щелчков, режим `UseThreading`, использованная DLL OpenAL с её разрядностью и журнал запуска. Это поможет отделить опустошение очереди от проблем конкретной OpenAL-реализации, устройства или иных задержек. Без ручного прослушивания нельзя обещать, что увеличение буферов полностью устранило дефект.
4. Скрипт импорта отдельно проверить в Developer PowerShell (не нужен для запуска уже собранной игры): `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\make-import-libs.ps1 -DllDirectory <папка-с-DLL> -OutputDirectory <новая-пустая-папка-в-build>`. Это проверит не только кодировку/парсинг, но и реальное наличие инструментов и создание `.lib`.
