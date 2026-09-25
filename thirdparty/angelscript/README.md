# AngelScript 2.7.1b

Official source archive: https://www.angelcode.com/angelscript/sdk/files/angelscript_2.7.1b.zip
Downloaded: 2026-09-25
Archive SHA-256: `fe3c8afdfcb3d5f352db6ded75c2f9ee8b2f8e72ed14e02466a1d992fe80d20f`

`include/angelscript.h` and `source/` come unchanged from `sdk/angelscript/` in that archive. Only the library's headers and implementation files required for Windows x86 are included; implementations for MIPS, PPC and SH4, sample projects, tests and documentation are omitted. `LICENSE` reproduces the notice at the start of the official `angelscript.h`.

The HPL1 engine uses its own `scriptstring` and `stdstring` implementations (`engine/sources/impl/`). The archive's official `add_on` is not used or included.
