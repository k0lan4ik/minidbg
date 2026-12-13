# Overview

[Back to index](README.md)

## What the core does

The core starts an executable under the Win32 debugging API, runs the debug loop on its own thread, and exposes a small synchronous API for the GUI. The GUI never calls `WaitForDebugEvent` itself.

- 32-bit (x86) targets only.
- All functions use the stdcall convention and return the result in `eax`.
- All text is UTF-16 and null-terminated.
- One target process per session.

## Loading the DLL

1. `LoadLibraryW` the DLL.
2. Resolve each function by name with `GetProcAddress`.
3. Call [DbgGetApiVersion](api/DbgGetApiVersion.md) and compare the result with the version you were built for.
4. Create a session with [DbgCreate](api/DbgCreate.md).
5. Set the event callback with [DbgSetEventCallback](api/DbgSetEventCallback.md).

## Threads

| Thread | Work |
|---|---|
| GUI thread | Calls the API, receives events through a window message and frees them with [DbgFreeEvent](api/DbgFreeEvent.md). |
| Worker thread | Created by [DbgStart](api/DbgStart.md). Creates the target, waits for debug events, handles them, and waits for commands while the target is stopped and calls the event callback. |

A process must be debugged by the thread that created it, which is why the worker creates the target. Commands travel from the GUI to the worker through one command slot and an event object. A second command is rejected until the worker has taken the first.

Events travel the other way through the callback. The worker calls it directly and there is no queue. See [Events](events.md).

## Session states

A session is **idle** or **active**.

| State | Meaning | Allowed |
|---|---|---|
| Idle | No target. | [DbgStart](api/DbgStart.md) |
| Active, running | The target executes. | [DbgPause](api/DbgPause.md), [DbgStop](api/DbgStop.md) |
| Active, stopped | The target waits for a command. | [DbgResume](api/DbgResume.md), [DbgStep](api/DbgStep.md), [DbgRunTo](api/DbgRunTo.md), [DbgStop](api/DbgStop.md), [DbgGetRegisters](api/DbgGetRegisters.md), [DbgReadMemory](api/DbgReadMemory.md), [DbgToggleBreakpoint](api/DbgToggleBreakpoint.md) |

"Stopped" means a PAUSE event has been produced and no resume command has been accepted yet. After an EXIT event the session is idle again and can be restarted.

## Typical sequence

1. `DbgCreate`.
2. `DbgSetEventCallback(session, callback, context)`.
3. `DbgStart(session, path)`.
4. The callback receives events. The first PAUSE event (reason 1) is the initial breakpoint. Show the event, then call `DbgFreeEvent`.
5. While stopped, read registers and memory, and set or remove breakpoints.
6. Send `DbgResume`, `DbgStep` or `DbgRunTo`. A RESUME event confirms it. The next PAUSE or EXIT event ends the run.
7. After EXIT, call `DbgStart` again, or remove the callback and finish with `DbgDestroy`.

```asm
    stdcall [DbgCreate]
    mov     [session], eax

    stdcall [DbgSetEventCallback], [session], OnEvent, 0
    stdcall [DbgStart], [session], exePath

; Runs on the worker thread. Pass the event to your own thread and return.
proc OnEvent, context, pEvent
    ; for example PostMessageW with pEvent in lParam
    xor     eax, eax
    ret
endp

; On the thread that handles the event: use the EventSlot, then release it.
    stdcall [DbgFreeEvent], [pEvent]
```

## Source files

| File | Contents |
|---|---|
| `core.c.asm` | DLL entry point and the exported `Dbg*` functions |
| `worker.c.asm` | Worker thread, debug loop, stop handling, PE check |
| `session.c.asm` | Event delivery to the callback, thread table, debug event handlers, breakpoint helpers |
| `session.h.asm` | `DbgSession` structure and internal constants |
| `core.h.asm` | Public event structures and constants shared with the GUI |
| `debug.h.asm` | Win32 debug structures and constants |
