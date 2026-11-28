# MiniDbg

MiniDbg is a small debugger for Windows. It is a simplified version of x32dbg.
I am building it as my university course project, and I am writing it in assembly (FASM).

This project is still in progress, so many things do not work yet.

## How it works

The project has two parts:

- `miniDbg.exe` is the window you see (the GUI).
- `miniDbgCore.dll` is the debugger engine. It starts the program and listens to what happens inside it.

The window never talks to Windows debug functions directly. It only asks the DLL for events, for example "the program started" or "the program exited".

## What works now

- The main window with buttons, panels and a menu
- Starting a program under the debugger
- A queue of events between the engine and the window

## What I want to add

- Disassembly view
- Registers, memory and stack panels
- Pause, continue and step
- Breakpoints

## How to build

You need [FASM](https://flatassembler.net/).

#### if you do not use VS Code

1. Open `core/core.c.asm` in FASM and compile. FASM creates core.c.dll, rename to miniDbgCore.dll
2. Open `gui/main.c.asm` in FASM and compile. FASM creates main.c.exe, rename to miniDbg.exe
3. Move compiled files to one folder

#### if you use VS Code 

1. Open repo in VS Code
2. Use task `FASM: Собрать проект`
3. Compiled files will be in the folder `out/bin/`

## Feedback

If you see a bug or have an idea, please open an issue. I am a student, so I am happy to learn from you.
