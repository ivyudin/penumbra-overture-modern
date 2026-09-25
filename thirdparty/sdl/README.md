# SDL 1.2.11, SDL_image 1.2.5, SDL_ttf 2.0.8

Official source archives, downloaded 2026-09-25:

| Component | Archive URL | SHA-256 |
| --- | --- | --- |
| SDL 1.2.11 | https://www.libsdl.org/release/SDL-1.2.11.tar.gz | `6985823287b224b57390b1c1b6cbc54cc9a7d7757fbf9934ed20754b4cd23730` |
| SDL_image 1.2.5 | https://www.libsdl.org/projects/SDL_image/release/SDL_image-1.2.5.tar.gz | `8a665d136fb17cc9fedcd8e42d21fcab553bd7ab67b6cafea2c6c7efe1adb308` |
| SDL_ttf 2.0.8 | https://www.libsdl.org/projects/SDL_ttf/release/SDL_ttf-2.0.8.tar.gz | `6f57c879c0d15211f468aac48ed43653103bbe701a3f1cff462107ad1f74c5bc` |

`include/SDL/` contains the unchanged files from `SDL-1.2.11/include/`, plus the unchanged `SDL_image-1.2.5/SDL_image.h` and `SDL_ttf-2.0.8/SDL_ttf.h`. `LICENSE-SDL`, `LICENSE-SDL_image` and `LICENSE-SDL_ttf` are unmodified copies of each archive's `COPYING` (GNU LGPL 2.1). `.gitattributes` preserves their original bytes on Windows checkouts. The archives' implementations, examples, tests, DLLs, `.def` and `.lib` files are not included. The player's own DLLs and locally generated import libraries are not distributed here.

A byte-for-byte comparison against the legacy SDK headers found 43 files differing only in CRLF versus LF line endings. `SDL_config.h` additionally differs: the SDK adds a `__LINUX__` branch and a separate SDK-only `SDL_config_linux.h`. The official `SDL_config.h` takes the same `SDL_config_win32.h` branch on Windows; neither SDK modification was copied. The full comparison and build validation are recorded in `notes/deps-sdl.md`.
