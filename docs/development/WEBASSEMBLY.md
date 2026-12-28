# WebAssembly

The simulation and `headless`, compiled to 64-bit WebAssembly by Emscripten and run by Node.js. It is the first step towards the game in a browser, and the smallest one that a recorded game can prove.

- [State](#state)
- [Build](#build)
- [Run a recorded game](#run-a-recorded-game)
- [What differs from Linux](#what-differs-from-linux)
- [Settings](#settings)
- [Not there yet](#not-there-yet)

## State

| | |
|---|---|
| Compiles and links | the simulation, `headless`, and the tests of the build preset |
| Passes under Node.js | the tests of the build preset, among them the arithmetic of the simulation against [`golden.txt`](../../tests/sim_math/golden.txt) and the software x87 against an Intel processor's results |
| **Not proved** | **a recorded game.** Until one plays with every checksum matching, nobody knows whether this build stays in step with the others |
| Nobody gets a package of it | no CI job builds it |

## Build

Emscripten comes from its own [emsdk](https://github.com/emscripten-core/emsdk), which brings the compiler and the Node.js that runs the programs. The oldest release that the build takes is the row `WASM emsdk` of [`tools.cmake`](../../cmake/settings/tools.cmake). The package of a Linux distribution is not looked for: it has another compiler with each update.

```bash
git clone https://github.com/emscripten-core/emsdk ~/emsdk
```

```bash
~/emsdk/emsdk install 7.0.5 && ~/emsdk/emsdk activate 7.0.5
```

```bash
cmake --preset wasm-emscripten-plain && cmake --build --preset wasm-emscripten-plain
```

The build looks for the emsdk in the folder that `EMSDK` names, then in `~/emsdk`. It also needs a C++ compiler for the computer that builds, for the programs that check the build. CMake and Ninja are those of [Toolchains](TOOLCHAINS.md). A link takes about a minute, since `wasm-opt` goes over the whole program; with `BINARYEN_CORES=1` in the environment many links at once don't get in each other's way.

`ctest` names the tests of all programs, and reports `Not Run` for those that the preset does not build. Choose by name, `ctest -R sim_math`, or start one program:

```bash
~/emsdk/node/*/bin/node scfa_sim_math_tests.js
```

The Node.js has to be that of the emsdk or another one from version 24: older ones refuse a memory with 64-bit addresses.

## Run a recorded game

The program is `headless.js` with `headless.wasm` beside it. It takes the arguments of [`headless`](../reference/SWITCHES.md#headless), reads and writes the computer's files, and needs the same folder around it, the game's data and the same version of it that the game was recorded on ([Playing a replay](PR_REPLAY_CHECK.md#playing-a-replay)).

```bash
~/emsdk/node/*/bin/node headless.js --replay 26902315.scfareplay /init init.lua /nosound /log wasm.log --state-digests wasm.txt
```

The last line has the verdict, and the exit code is that of `headless`: 0 when every recorded checksum matched. To find the first beat that differs, play the same game with the Linux build and `--state-digests linux.txt`, and compare:

```bash
cmp wasm.txt linux.txt
```

## What differs from Linux

`SCFA_PLATFORM_WASM` is 1, and so are `SCFA_PLATFORM_LINUX` and `SCFA_PLATFORM_POSIX`, as for Android: Emscripten has musl and most of POSIX. Code that asks Linux for something WebAssembly lacks tests `SCFA_PLATFORM_WASM` first. The processor is `SCFA_ARCH_WASM64`.

| | On Linux | Here |
|---|---|---|
| x87 | the unit of the processor | the software one, as on ARM64 ([x87 math](X87_MATH.md)). WebAssembly has no fused multiply-add, so the fast paths that need one are off and those calls take the exact model, which is slower |
| The Lua heap and the pools | `mmap` with addresses to choose | parts of the one memory, which ends at 16 GB. The small-block pool reserves 4 GB in place of 64 |
| Floating-point control | MXCSR and the x87 control word | none. The rounding is always to nearest, and nothing can change it or trap |
| Threads | pthreads with priorities and CPUs of their own | workers of JavaScript. All are equal, so asking for a priority or a CPU does nothing |
| `_Exit` | ends the process | the engine's own ([`SystemPosix.cpp`](../../src/platform/posix/SystemPosix.cpp)): Emscripten's leaves the program running when a thread other than JavaScript's calls it |
| A folder in which others delete files | the others are listed | the same, by a cure of Emscripten's list, which ends at the deleted file ([`wasm-directories.js`](../../cmake/toolchains/wasm-directories.js)) |
| A crash | a report with the stack of each thread | the stack of the thread that crashed, as JavaScript tells it |
| File names, time zone | any bytes, and `TZ` | JavaScript's: a name that is not UTF-8 cannot be opened, and the zone is the one that Node.js started with |
| Network | UDP and TCP | none for `headless` |

### The sign of a NaN

An operation without a result, like `inf * 0`, gives a NaN with the sign bit set on a PC and without it on ARM64. The simulation puts the PC's sign on it where it can reach the checksum ([`NanSign.h`](../../src/platform/NanSign.h)). WebAssembly leaves the sign to the processor below, so one program meets both. This build is made for the PC's. On another processor, a Mac with Apple's own or a phone, `headless` prints a `WARNING` at the start, and a game in which such a NaN reaches the checksum will not match there.

## Settings

Only the modes `PLAIN`, `DEV` and `DEBUG` are there. Rows of [`cmake/settings`](../../cmake/settings) that answer `--` for `WASM` do so for one of these reasons:

- **Native programs only:** alignment of loops, sections, the procedure linkage table, folding equal functions in the linker. A WebAssembly program has no addresses of code, and the browser's own compiler lays it out.
- **Not before a recorded game matches:** the recorded profile, ThinLTO, direct virtual calls. Each can only make the build faster, and a difference has to be looked for in the plain one.

The rows that only WebAssembly has are `wasm-objects`, `wasm-objects-link` ([`language.cmake`](../../cmake/settings/language.cmake)) and `wasm-program` ([`compatible.cmake`](../../cmake/settings/compatible.cmake)).

The check of the math functions that the simulation calls ([`MathCalls.h`](../../cmake/gates/MathCalls.h)) reads these objects too, with the same list as every other system.

## Not there yet

- **A browser.** The programs are linked for Node.js (`-sENVIRONMENT=node -sNODERAWFS`). A page needs another way to the files, and the headers for shared memory (`Cross-Origin-Opener-Policy`, `Cross-Origin-Embedder-Policy`).
- **Graphics, sound, input:** the game client is not built. Static objects are made on another thread than the one that runs `main()`, so what remembers the main thread while they are made, as the client's worker pool does ([`UserWorkerPool.cpp`](../../src/moho/app/UserWorkerPool.cpp)), remembers the wrong one: that pool would run everything on one thread.
- **Network:** `scfa_online` and the server are not built. A browser has no UDP and no TCP.
- **Tests that start other programs or break on purpose:** crash reports, priorities of threads and the watcher of tests are about processes, and there are none.
