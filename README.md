<div align="center">

# MiniDbg

**A small x86 debugger for Windows, written entirely in assembly (FASM).**

A simplified take on x32dbg: start a program, stop it where you want, look inside, change what you see.

![Platform](https://img.shields.io/badge/platform-Windows-0078D6?logo=windows&logoColor=white)
![Architecture](https://img.shields.io/badge/target-x86%20(32--bit)-blue)
![Language](https://img.shields.io/badge/language-FASM-orange)
![Status](https://img.shields.io/badge/status-in%20development-yellow)

[Features](#features) · [Build](#build) · [Usage](#usage) · [Architecture](#architecture) · [Documentation](#documentation) · [Roadmap](#roadmap)

</div>

## Features

**Execution control**

- Start a 32-bit executable under the debugger, pause, continue and kill it
- Step into (`F7`), step over (`F8`), run to cursor (`F4`)
- Stop at the entry point of the program, in addition to the loader breakpoint (can be turned off in the Debug menu)

**Breakpoints**

- Software breakpoints (`int3`) on `F2`, with no limit on their number
- Hardware breakpoints (DR0 to DR3) on execution, write or read/write, 1, 2 or 4 bytes
- A breakpoint list (`Ctrl+B`) with address, type, size and module, with go to, remove and remove all

**Inspection**

- Disassembly with the current instruction and breakpoint markers, scrolling up and down
- Registers and flags, grouped by purpose: general, pointers, flags, segments
- Memory dump with hex and ASCII, go to address (`Ctrl+G`), go to the data section, ESP or EIP
- Stack and stack frames built from the EBP chain
- Event log: loaded and unloaded DLLs, threads, exceptions, debug strings

**Editing**

- Change registers and flags, double click or context menu
- Edit memory bytes, with input checks
- Follow a register value in the disassembler or in memory

## Build

You need [FASM](https://flatassembler.net/) with the Win32 includes. The debugger itself runs on Windows and debugs 32-bit programs.

### With VS Code

1. Open the repository in VS Code.
2. In `.vscode/tasks.json` set the `INCLUDE` variable to the `INCLUDE` folder of your FASM.
3. Run the task **FASM: Build Project (GUI + CORE + tests)**.
4. The result is in `out/bin/`: `miniDbg.exe` and `miniDbgCore.dll`. The demo program is in `out/test/demo.exe`.
5. Copy `lib/disassembler.DLL` next to `miniDbg.exe`.

### Without VS Code

```text
fasm core/core.c.asm  out/bin/miniDbgCore.dll
fasm gui/main.c.asm   out/bin/miniDbg.exe
fasm test/demo.asm    out/test/demo.exe
```

Set the `INCLUDE` environment variable to the FASM `INCLUDE` folder first, and copy `lib/disassembler.DLL` into `out/bin/`.

## Usage

1. Run `miniDbg.exe`.
2. Open an executable with **File → Open** and start it (**Debug → Start**). The target stops at the loader breakpoint.
3. Continue with `F9`: it runs on and stops at the entry point of the program.
4. Set breakpoints, step, look at the registers, the memory and the stack.

`test/demo.asm` is a ready target for trying the debugger. It has recursion (Fibonacci), a loop with multiplication, a bubble sort over an array in `.data`, handled exceptions, DLL load and unload, two worker threads and a long loop where you can press **Pause**.

### Hotkeys

| Key | Action |
|---|---|
| `F2` | Toggle a software breakpoint |
| `F4` | Run to cursor |
| `F7` | Step into |
| `F8` | Step over |
| `F9` | Continue |
| `Ctrl+B` | Breakpoint list |
| `Ctrl+G` | Go to address |

## Architecture

MiniDbg has two parts that talk only through a small API:

```mermaid
flowchart LR
    GUI["miniDbg.exe<br/>window, panels, menus"] -- "Dbg* functions" --> CORE["miniDbgCore.dll<br/>debug loop, breakpoints, threads"]
    CORE -- "events (callback)" --> GUI
    CORE -- "Win32 Debug API" --> TARGET["target process"]
    GUI -- "decode instructions" --> DIS["DISASSEMBLER.DLL"]
```

- **The core** owns the debug loop. A worker thread starts the target, waits for debug events and reports each of them through a callback.
- **The window** never calls the Windows debug functions. It sends commands (resume, step, set a breakpoint) and reacts to events (started, paused, exited).
- **The disassembler** is a separate library that turns bytes into instructions.

The core is a normal DLL with a documented API, so another front end could use it.

### Project layout

| Folder | Content |
|---|---|
| `core/` | The debugger engine, `miniDbgCore.dll` |
| `gui/` | The window, `miniDbg.exe` |
| `lib/` | The disassembler library |
| `test/` | `demo.asm`, a program to debug |
| `docs/` | Documentation of the core API |

## Documentation

The API of the core is described in [docs/README.md](docs/README.md): functions, events, structures, constants and a page about how the core works inside.

## Roadmap

- [x] Start, pause, continue and kill a program
- [x] Step into, step over, run to cursor
- [x] Software breakpoints
- [x] Disassembly, registers, memory, stack and stack frames
- [x] Event log
- [x] Edit registers and memory
- [x] Entry point stop
- [x] Hardware breakpoints
- [ ] Symbols and exported function names
- [ ] Conditional breakpoints
- [ ] Search in memory and in the disassembly

## About the project

MiniDbg is my university course project. I write it in FASM to understand how a debugger works from the inside: debug events, thread contexts, breakpoints and the debug registers.

## Feedback

Found a bug or have an idea? Please [open an issue](https://github.com/k0lan4ik/minidbg/issues).
