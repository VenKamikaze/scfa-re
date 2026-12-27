// scfa-re: Supreme Commander: Forged Alliance engine reconstruction.
// Copyright (c) 2025-2026 Draiget and contributors. SPDX-License-Identifier: AGPL-3.0-or-later
// A folder is listed while another program works in it, as in the folder of the game's data or in /tmp. The engine
// finds its archives by such lists, so a file that somebody deletes may not take others with it. Emscripten's own list
// ended there (cmake/toolchains/wasm-directories.js).

#include <atomic>
#include <cstddef>
#include <filesystem>
#include <fstream>
#include <string>
#include <system_error>
#include <thread>

#include <Windows.h>

#include <gtest/gtest.h>

TEST(
  Win32ShimFindFiles,
  AFileDeletedMeanwhileHidesNoOther
)
{
  constexpr std::size_t kFiles = 100;
  const std::filesystem::path folder =
    std::filesystem::temp_directory_path() / ("scfa_find_files_" + std::to_string(::GetCurrentProcessId()));
  std::error_code error;
  std::filesystem::remove_all(folder, error);
  ASSERT_TRUE(std::filesystem::create_directories(folder));
  for (std::size_t file = 0; file < kFiles; ++file) {
    std::ofstream(folder / ("stays" + std::to_string(file)));
  }

  std::atomic<bool> done{false};
  std::atomic<std::size_t> deleted{0};
  std::thread other([&] {
    while (!done) {
      const std::filesystem::path passing = folder / ("passes" + std::to_string(deleted % 7));
      std::ofstream{passing};
      std::error_code ignored;
      std::filesystem::remove(passing, ignored);
      ++deleted;
    }
  });
  while (deleted == 0) {
    std::this_thread::yield();
  }
  const std::string all = (folder / "stays*").string();
  for (int round = 0; round < 200; ++round) {
    std::size_t found = 0;
    WIN32_FIND_DATAA data{};
    const HANDLE search = ::FindFirstFileA(all.c_str(), &data);
    if (search != INVALID_HANDLE_VALUE) {
      do {
        ++found;
      } while (::FindNextFileA(search, &data) != FALSE);
      ::FindClose(search);
    }
    EXPECT_EQ(found, kFiles) << "round " << round;
    if (found != kFiles) {
      break;
    }
  }
  done = true;
  other.join();
  EXPECT_GT(deleted, 1u);
  std::filesystem::remove_all(folder, error);
}
