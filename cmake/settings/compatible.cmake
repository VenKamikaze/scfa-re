# Compatible: the oldest computers and systems that the game starts on. The oldest processor is the first row of its
# architecture in cmake/settings/processors.cmake; the oldest system stands in the toolchain files, since CMake, the SDKs
# and the NDK ask for it before the first setting. The form of a row is explained in docs/development/BUILDING.md, "Settings".

scfa_setting(page-size link "starts on phones with memory pages of 16 KB, which Google Play demands" FOR everything
  WINDOWS "-- its pages have 4 KB"
  LINUX "-- the pages of x64 have 4 KB"
  MACOS "-- Apple's linker knows the 16 KB of its processors"
  ANDROID -Wl,-z,max-page-size=16384
  WASM "-- its pages have 64 KB")

# main() runs on a thread of its own: the first thread has to stay free, since it starts the others and answers for the
# files. The memory grows up to 16 GB, the most that a 64-bit memory can have in JavaScript. A thread gets the 8 MB of
# stack that Linux gives it. The warning is about JavaScript, which is slower at a memory that grows; the engine has none.
scfa_setting(wasm-program link "a program for Node.js, with the files, the stacks and the memory of one on Linux"
  FOR everything
  WINDOWS "-- only WebAssembly asks for it"
  LINUX "-- only WebAssembly asks for it"
  MACOS "-- only WebAssembly asks for it"
  ANDROID "-- only WebAssembly asks for it"
  WASM -sENVIRONMENT=node -sNODERAWFS -sPROXY_TO_PTHREAD -sEXIT_RUNTIME -sSTACK_SIZE=8388608
    -sDEFAULT_PTHREAD_STACK_SIZE=8388608 -sINITIAL_MEMORY=268435456 -sALLOW_MEMORY_GROWTH -sMAXIMUM_MEMORY=17179869184
    -Wno-pthreads-mem-growth --js-library=<source>/cmake/toolchains/wasm-directories.js)
