# scfa-re: Supreme Commander: Forged Alliance engine reconstruction.
# Copyright (c) 2025-2026 Draiget and contributors. SPDX-License-Identifier: AGPL-3.0-or-later
# Where Emscripten and the Node.js that runs its programs are, and which release it is: for wasm-emscripten.cmake. The
# oldest one that a build takes is the row WASM emsdk of cmake/settings/tools.cmake.

include("${CMAKE_CURRENT_LIST_DIR}/../ScfaPolicy.cmake" NO_POLICY_SCOPE)

include("${CMAKE_CURRENT_LIST_DIR}/../ScfaGlob.cmake")
include("${CMAKE_CURRENT_LIST_DIR}/../ScfaTools.cmake")
scfa_tool_of(SCFA_RELEASED_EMSDK WASM emsdk RELEASE)
set(SCFA_WASM_INSTALLS "git clone https://github.com/emscripten-core/emsdk && emsdk/emsdk install ${SCFA_RELEASED_EMSDK} \
&& emsdk/emsdk activate ${SCFA_RELEASED_EMSDK}, then set EMSDK to that folder")

# Sets <out> to the folder of an emsdk with a compiler, or to "" without any.
function(scfa_find_emsdk out)
  set(${out} "" PARENT_SCOPE)
  foreach(folder IN ITEMS "$ENV{EMSDK}" "$ENV{HOME}/emsdk")
    if(folder AND EXISTS "${folder}/upstream/emscripten/emscripten-version.txt")
      set(${out} "${folder}" PARENT_SCOPE)
      return()
    endif()
  endforeach()
endfunction()

# Sets <out> to the release of Emscripten in <folder>, or to "" when it says none.
function(scfa_emscripten_version out folder)
  set(version "")
  if(EXISTS "${folder}/upstream/emscripten/emscripten-version.txt")
    file(READ "${folder}/upstream/emscripten/emscripten-version.txt" version)
  endif()
  string(REGEX REPLACE "[\" \r\n]" "" version "${version}")
  set(${out} "${version}" PARENT_SCOPE)
endfunction()

# Sets <out> to the newest Node.js that <folder> brings, or to "". One of the system can be too old for 64-bit memory.
function(scfa_emsdk_node out folder)
  scfa_glob_pattern(pattern "${folder}")
  file(GLOB nodes "${pattern}/node/*/bin/node" "${pattern}/node/*/bin/node.exe")
  list(SORT nodes COMPARE NATURAL ORDER DESCENDING)
  set(node "")
  if(nodes)
    list(GET nodes 0 node)
  endif()
  set(${out} "${node}" PARENT_SCOPE)
endfunction()
