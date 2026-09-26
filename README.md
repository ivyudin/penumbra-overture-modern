Penumbra: Overture — современный порт на основе оригинальных исходников HPL1 и игры.
Лицензия: [GNU GPL v3](https://www.gnu.org/licenses/gpl-3.0.html).
Ассеты игры не входят; нужна своя законная копия Penumbra: Overture.

## Сборка Win32

Поддерживается только 32-разрядная конфигурация `Win32`/x86: используемая игрой Newton 1.x DLL не существует для x64. До конфигурации нужны три папки **вне** клона исходников:

| Переменная CMake | Что должно находиться в папке |
| --- | --- |
| `PENUMBRA_DEPS_DIR` | Общий legacy overlay: `Include` и `Libraries` с Cg, OpenAL, Ogg, Theora и Vorbis (`cg.lib`, `cgGL.lib`, `OpenAL32.lib`, `libogg.lib`, `libtheora.lib`, `libvorbis.lib`, `libvorbisfile.lib`). |
| `PENUMBRA_NEWTON_SDK_DIR` | Самостоятельно полученный Win32 Newton Game Dynamics 1.53 SDK: `Include\Newton.h` и `Libraries\newton.lib`. |
| `PENUMBRA_SDL_IMPORT_DIR` | `SDL.lib`, `SDL_image.lib` и `SDL_ttf.lib`, локально созданные из DLL законной копии игры. |

`PENUMBRA_DEPS_DIR` — не чистый Newton SDK. Newton SDK не входит в этот репозиторий, не добавляется в Git и не поставляется проектом: пользователь получает его самостоятельно и соблюдает его лицензию. Для подготовки SDL import-библиотек в Developer PowerShell для Visual Studio можно использовать существующий `tools\make-import-libs.ps1`; CMake берёт из его результата только три SDL-библиотеки.

Пример конфигурации и сборки:

```powershell
cmake -S C:\penumbra\work -B C:\penumbra\build\vs-win32 `
  -G "Visual Studio 18 2026" -A Win32 `
  "-DPENUMBRA_DEPS_DIR=C:\penumbra\deps\legacy-overlay" `
  "-DPENUMBRA_NEWTON_SDK_DIR=C:\penumbra\deps\newton-1.53" `
  "-DPENUMBRA_SDL_IMPORT_DIR=C:\penumbra\build\deps-libs"
cmake --build C:\penumbra\build\vs-win32 --config Release
```

Сборка создаёт исполняемый файл, но не поставляет DLL и игровые ассеты: для запуска по-прежнему нужна законная копия игры и её необходимые DLL.
