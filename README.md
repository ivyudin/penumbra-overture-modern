Penumbra: Overture — современный порт на основе оригинальных исходников HPL1 и игры.
Лицензия: [GNU GPL v3](https://www.gnu.org/licenses/gpl-3.0.html).
Ассеты игры не входят; нужна своя законная копия Penumbra: Overture.

## Сторонние компоненты

### Newton Game Dynamics

Игра использует Newton Game Dynamics 1.53. В заголовке лицензии SDK указан правообладатель: Newton Game Dynamics, Copyright 2003–2006; лицензиар назван Newton Game Dynamics Limited.

Newton SDK и DLL не входят в репозиторий, не добавляются в Git и не поставляются проектом. Пользователь получает их самостоятельно и соблюдает их лицензионные условия.

Открытый вопрос: где именно это уведомление должно отображаться на странице «About» игры. Страница «About» в этой работе не изменяется.

## Сборка Win32

Поддерживается только 32-разрядная конфигурация `Win32`/x86: используемая игрой Newton 1.x DLL не существует для x64. До конфигурации нужны три папки **вне** клона исходников:

| Переменная CMake | Что должно находиться в папке |
| --- | --- |
| `PENUMBRA_DEPS_DIR` | Общий legacy overlay: `Include` и `Libraries` с Cg, OpenAL, Ogg, Theora и Vorbis (`cg.lib`, `cgGL.lib`, `OpenAL32.lib`, `libogg.lib`, `libtheora.lib`, `libvorbis.lib`, `libvorbisfile.lib`). |
| `PENUMBRA_NEWTON_SDK_DIR` | Корень самостоятельно полученного Win32 Newton Game Dynamics 1.53 SDK; CMake берёт заголовок из `app\sdk\Newton.h`. |
| `PENUMBRA_IMPORT_LIBS_DIR` | `SDL.lib`, `SDL_image.lib`, `SDL_ttf.lib` и `newton.lib`, локально созданные из DLL законной копии игры. |

`PENUMBRA_DEPS_DIR` — не чистый Newton SDK. Newton SDK не входит в этот репозиторий, не добавляется в Git и не поставляется проектом: пользователь получает его самостоятельно и соблюдает его лицензию. Для подготовки import-библиотек в Developer PowerShell для Visual Studio можно использовать существующий `tools\make-import-libs.ps1`; передайте его каталог результата в `PENUMBRA_IMPORT_LIBS_DIR`.

Пример конфигурации и сборки:

```powershell
cmake -S C:\penumbra\work -B C:\penumbra\build\vs-win32 `
  -G "Visual Studio 18 2026" -A Win32 `
  "-DPENUMBRA_DEPS_DIR=C:\penumbra\deps\legacy-overlay" `
  "-DPENUMBRA_NEWTON_SDK_DIR=C:\penumbra\deps\newton-1.53" `
  "-DPENUMBRA_IMPORT_LIBS_DIR=C:\penumbra\build\deps-libs" `
  "-DPENUMBRA_GAME_DIR=C:\penumbra\game"
cmake --build C:\penumbra\build\vs-win32 --config Release
```

## Запуск

DLL и игровые ассеты не входят в репозиторий: они берутся из законной копии Penumbra: Overture. Если при конфигурации задать `PENUMBRA_GAME_DIR` — каталог этой копии, — после успешной сборки `Release` CMake кладёт туда только `Penumbra.exe`. Запускайте его из этого каталога; Visual Studio использует ту же папку как рабочую при отладке.

`PENUMBRA_GAME_DIR` необязателен. Без него исполняемый файл остаётся в каталоге сборки, а CMake ничего в каталог игры не копирует.
