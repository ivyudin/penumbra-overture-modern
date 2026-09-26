cmake_minimum_required(VERSION 3.25)
project(PenumbraOverture LANGUAGES C CXX)

if(NOT WIN32 OR NOT CMAKE_SIZEOF_VOID_P EQUAL 4)
    message(FATAL_ERROR "Penumbra: Overture supports only Windows Win32 (x86): Newton 1.x is available here only as a 32-bit DLL. Configure with -A Win32.")
endif()

if(NOT DEFINED PENUMBRA_DEPS_DIR OR PENUMBRA_DEPS_DIR STREQUAL "")
    message(FATAL_ERROR "Set the cache variable PENUMBRA_DEPS_DIR to the local legacy dependency overlay containing Include and Libraries (-DPENUMBRA_DEPS_DIR=...).")
endif()
if(NOT IS_DIRECTORY "${PENUMBRA_DEPS_DIR}/Include" OR NOT IS_DIRECTORY "${PENUMBRA_DEPS_DIR}/Libraries")
    message(FATAL_ERROR "PENUMBRA_DEPS_DIR must contain both Include and Libraries: ${PENUMBRA_DEPS_DIR}")
endif()
foreach(legacy_library IN ITEMS cg cgGL OpenAL32 libogg libtheora libvorbis libvorbisfile)
    if(NOT EXISTS "${PENUMBRA_DEPS_DIR}/Libraries/${legacy_library}.lib")
        message(FATAL_ERROR "PENUMBRA_DEPS_DIR is missing ${legacy_library}.lib: ${PENUMBRA_DEPS_DIR}/Libraries/${legacy_library}.lib")
    endif()
endforeach()

set(PENUMBRA_NEWTON_SDK_DIR "" CACHE PATH "Directory containing the external Win32 Newton Game Dynamics 1.53 SDK")
if(PENUMBRA_NEWTON_SDK_DIR STREQUAL "")
    message(FATAL_ERROR "Set the cache variable PENUMBRA_NEWTON_SDK_DIR to the external Newton 1.53 SDK (-DPENUMBRA_NEWTON_SDK_DIR=...).")
endif()
if(NOT EXISTS "${PENUMBRA_NEWTON_SDK_DIR}/Include/Newton.h")
    message(FATAL_ERROR "Newton.h was not found at ${PENUMBRA_NEWTON_SDK_DIR}/Include/Newton.h. Obtain the Newton Game Dynamics 1.53 SDK yourself, keep it outside this repository, and pass its root with -DPENUMBRA_NEWTON_SDK_DIR=<path-to-newton-1.53>.")
endif()
if(NOT EXISTS "${PENUMBRA_NEWTON_SDK_DIR}/Libraries/newton.lib")
    message(FATAL_ERROR "newton.lib was not found at ${PENUMBRA_NEWTON_SDK_DIR}/Libraries/newton.lib. Provide the Newton 1.53 SDK Libraries directory through -DPENUMBRA_NEWTON_SDK_DIR=<path-to-newton-1.53>.")
endif()

set(PENUMBRA_SDL_IMPORT_DIR "" CACHE PATH "Directory containing SDL, SDL_image and SDL_ttf import libraries generated from the player's DLLs")
foreach(sdl_library IN ITEMS SDL SDL_image SDL_ttf)
    if(NOT EXISTS "${PENUMBRA_SDL_IMPORT_DIR}/${sdl_library}.lib")
        message(FATAL_ERROR "PENUMBRA_SDL_IMPORT_DIR must contain ${sdl_library}.lib generated from the player's DLLs: ${PENUMBRA_SDL_IMPORT_DIR}")
    endif()
endforeach()

# The original Windows project uses the compiler's default dialect (C++14 on MSVC).
set(CMAKE_CXX_STANDARD 14)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>DLL")

# Keep the original Windows source selections, not tests, tools, POSIX or SDLMain.m.
file(GLOB_RECURSE HPL_SOURCES CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/engine/sources/*.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/engine/sources/*.c")
list(FILTER HPL_SOURCES EXCLUDE REGEX "[/\\\\]impl[/\\\\][Pp]latform[/\\\\]posix\\.cpp$")
file(GLOB GAME_SOURCES CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/game/*.cpp")
file(GLOB OAL_SOURCES CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/oalwrapper/sources/*.cpp")
file(GLOB ANGELSCRIPT_SOURCES CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/thirdparty/angelscript/source/*.cpp")
list(LENGTH HPL_SOURCES HPL_SOURCE_COUNT)
list(LENGTH GAME_SOURCES GAME_SOURCE_COUNT)
list(LENGTH OAL_SOURCES OAL_SOURCE_COUNT)
if(NOT HPL_SOURCE_COUNT EQUAL 231 OR NOT GAME_SOURCE_COUNT EQUAL 59 OR NOT OAL_SOURCE_COUNT EQUAL 23)
    message(FATAL_ERROR "Windows source list changed (hpl1=${HPL_SOURCE_COUNT}/231, game=${GAME_SOURCE_COUNT}/59, oalwrapper=${OAL_SOURCE_COUNT}/23); compare against NakedPenumbra's Release|Win32 .vcxproj before building.")
endif()

add_library(oalwrapper STATIC ${OAL_SOURCES})
add_library(hpl1 STATIC ${HPL_SOURCES})
add_library(angelscript STATIC ${ANGELSCRIPT_SOURCES})
add_executable(PenumbraOverture WIN32 ${GAME_SOURCES})
set_target_properties(PenumbraOverture PROPERTIES OUTPUT_NAME Penumbra)

foreach(target IN ITEMS oalwrapper hpl1 PenumbraOverture)
    target_compile_definitions(${target} PRIVATE
        $<$<CONFIG:Release>:WIN32;NDEBUG;_WINDOWS;_CRT_SECURE_NO_WARNINGS>
        _MBCS)
    target_compile_options(${target} PRIVATE
        /W3 /sdl- /permissive-
        $<$<CONFIG:Release>:/Gy- /Oi- /GL->)
    set_target_properties(${target} PROPERTIES VS_GLOBAL_CharacterSet MultiByte)
    target_include_directories(${target} PRIVATE
        "${CMAKE_CURRENT_SOURCE_DIR}/thirdparty/sdl/include"
        "${CMAKE_CURRENT_SOURCE_DIR}/thirdparty/sdl/include/SDL"
        "${PENUMBRA_DEPS_DIR}/Include"
        "${CMAKE_CURRENT_SOURCE_DIR}/oalwrapper/include")
endforeach()

target_compile_definitions(angelscript PRIVATE ANGELSCRIPT_EXPORT)
target_compile_options(angelscript PRIVATE
    /W3 /sdl- /permissive-
    $<$<CONFIG:Release>:/Gy- /Oi- /GL->)
target_include_directories(angelscript
    PUBLIC "${CMAKE_CURRENT_SOURCE_DIR}/thirdparty/angelscript/include"
    PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/thirdparty/angelscript/source")

target_include_directories(hpl1 BEFORE PRIVATE
    "${PENUMBRA_NEWTON_SDK_DIR}/Include"
    "${CMAKE_CURRENT_SOURCE_DIR}/thirdparty/angelscript/include")
target_include_directories(hpl1 PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/engine/include")
target_include_directories(PenumbraOverture BEFORE PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/thirdparty/angelscript/include")
target_include_directories(PenumbraOverture PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/engine/include"
    "${CMAKE_CURRENT_SOURCE_DIR}/game")

# Legacy sources use #pragma comment(lib, ...), so retain both search directories.
# Newton comes first to avoid selecting a stale newton.lib from the legacy overlay.
target_link_directories(PenumbraOverture PRIVATE
    "${PENUMBRA_NEWTON_SDK_DIR}/Libraries"
    "${PENUMBRA_DEPS_DIR}/Libraries")
target_link_libraries(PenumbraOverture PRIVATE
    hpl1 oalwrapper angelscript
    "${PENUMBRA_SDL_IMPORT_DIR}/SDL.lib"
    "${PENUMBRA_SDL_IMPORT_DIR}/SDL_image.lib"
    "${PENUMBRA_SDL_IMPORT_DIR}/SDL_ttf.lib"
    "${PENUMBRA_NEWTON_SDK_DIR}/Libraries/newton.lib"
    "${PENUMBRA_DEPS_DIR}/Libraries/cg.lib"
    "${PENUMBRA_DEPS_DIR}/Libraries/cgGL.lib"
    "${PENUMBRA_DEPS_DIR}/Libraries/OpenAL32.lib"
    "${PENUMBRA_DEPS_DIR}/Libraries/libogg.lib"
    "${PENUMBRA_DEPS_DIR}/Libraries/libtheora.lib"
    "${PENUMBRA_DEPS_DIR}/Libraries/libvorbis.lib"
    "${PENUMBRA_DEPS_DIR}/Libraries/libvorbisfile.lib"
    opengl32 glu32 wsock32 comctl32)
