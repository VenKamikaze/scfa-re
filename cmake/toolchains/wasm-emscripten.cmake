# scfa-re: Supreme Commander: Forged Alliance engine reconstruction.
# Copyright (c) 2025-2026 Draiget and contributors. SPDX-License-Identifier: AGPL-3.0-or-later
# Added in our engine implementation: WebAssembly with 64-bit memory, by Emscripten, for the headless simulation
# (scfa_sim, headless, the sim-math tests) under Node.js. Used by the wasm-emscripten-plain preset.
#
#   cmake --preset wasm-emscripten-plain && cmake --build --preset wasm-emscripten-plain
#
# Emscripten's C library is musl with much of Linux's interface, so the top-level CMakeLists.txt builds the Linux project
# (cmake/ScfaPosix.cmake) for it; SCFA_PLATFORM_WASM (cmake/ScfaPlatform.cmake) selects what differs there.
# docs/development/WEBASSEMBLY.md says what works.
#
#   SCFA_EMSDK   the folder of emsdk. Default: emsdk.cmake says which
#
# The options are in cmake/settings. Here: the compiler, the 64-bit target and the Node.js that runs the programs.

include("${CMAKE_CURRENT_LIST_DIR}/emsdk.cmake")

# try_compile projects re-read this file; pass the settings on.
list(APPEND CMAKE_TRY_COMPILE_PLATFORM_VARIABLES SCFA_EMSDK)

if(NOT SCFA_EMSDK)
  scfa_find_emsdk(SCFA_EMSDK)
endif()
file(TO_CMAKE_PATH "${SCFA_EMSDK}" SCFA_EMSDK)
set(SCFA_EMSDK "${SCFA_EMSDK}" CACHE PATH "The folder of emsdk")

scfa_emscripten_version(_scfa_emscripten "${SCFA_EMSDK}")
scfa_at_least(WASM emsdk "${_scfa_emscripten}" "Emscripten" "${SCFA_WASM_INSTALLS}")

if(NOT CMAKE_CROSSCOMPILING_EMULATOR)
  scfa_emsdk_node(_scfa_node "${SCFA_EMSDK}")
  if(_scfa_node)
    set(CMAKE_CROSSCOMPILING_EMULATOR "${_scfa_node}" CACHE FILEPATH "The Node.js that runs the programs")
  endif()
endif()

# CMake hands the target to the compiler. Emscripten's file looks for it in the flags of C to know the size of a pointer,
# and CMake reads that file once more after this one, so it stays there.
set(CMAKE_C_COMPILER_TARGET wasm64-unknown-emscripten)
set(CMAKE_CXX_COMPILER_TARGET wasm64-unknown-emscripten)
if(NOT CMAKE_C_FLAGS MATCHES "--target=wasm64")
  string(STRIP "${CMAKE_C_FLAGS} --target=wasm64-unknown-emscripten" CMAKE_C_FLAGS)
endif()
include("${SCFA_EMSDK}/upstream/emscripten/cmake/Modules/Platform/Emscripten.cmake")
