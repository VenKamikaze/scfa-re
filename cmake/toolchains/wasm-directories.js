// scfa-re: Supreme Commander: Forged Alliance engine reconstruction.
// Copyright (c) 2025-2026 Draiget and contributors. SPDX-License-Identifier: AGPL-3.0-or-later
// A library for Emscripten's linker (--js-library), in the row wasm-program of cmake/settings/compatible.cmake.
//
// Emscripten lists a folder in two steps: all names, then what each one is. When somebody deletes a file between them, it
// gives up with ENOENT, which the C library takes for the end of the folder. The files behind it are then not there: the
// engine does not find an archive of the game, because another program deleted a file beside it. On Linux the deleted
// file alone is missing, and so it is here. A program that opens no folder has another text there, and needs none of
// this.
//
// Guard: the link stops when Emscripten's text is another one, and
// Win32ShimFindFiles.AFileDeletedMeanwhileHidesNoOther in tests/linux/Win32ShimFindTests.cpp.
#if SYSCALLS_REQUIRE_FILESYSTEM
{
  const entry = '__syscall_getdents64';
  const text = LibraryManager.library[entry].toString();
  const skips = /if \(e\?\.errno === (EINVAL|28)\)/;
  if (!skips.test(text)) {
    throw new Error(`${entry} of this Emscripten is not the one that cmake/toolchains/wasm-directories.js knows`);
  }
  const cured = text.replace(skips, 'if (e?.errno === $1 || e?.errno === {{{ cDefs.ENOENT }}} || e?.code === "ENOENT")');
  LibraryManager.library[entry] = eval(`(${cured})`);
  delete LibraryManager.library[`${entry}__user`]; // it is still Emscripten's, which may use the rest of Emscripten
}
#endif
