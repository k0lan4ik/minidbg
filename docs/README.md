# miniDbgCore documentation
miniDbgCore.dll is the debugger core of MiniDbg: a small 32-bit user-mode debugger engine written in FASM. These pages describe API version 1.3.

## Start here

- [Overview](overview.md): architecture, threads, session states and a typical call sequence.
- [Events](events.md): how the core reports what happens in the target.
- [Structures](structures.md): `EventSlot`, event data structures and `DbgRegisters`.
- [Constants](constants.md): event types, stop reasons, error statuses and limits.
- [Internals](internals.md): how stepping, breakpoints and the worker thread work.

## Functions

### Session management

| Function | Description |
|---|---|
| [DbgGetApiVersion](api/DbgGetApiVersion.md) | Returns the version of the core API. |
| [DbgCreate](api/DbgCreate.md) | Creates a debug session. |
| [DbgDestroy](api/DbgDestroy.md) | Ends a session and frees all of its resources. |
| [DbgStart](api/DbgStart.md) | Starts an executable under the debugger. |
| [DbgSetEventCallback](api/DbgSetEventCallback.md) | Sets the function that receives every event. |
| [DbgFreeEvent](api/DbgFreeEvent.md) | Releases an event received by the callback. |

### Execution control

| Function | Description |
|---|---|
| [DbgResume](api/DbgResume.md) | Continues a stopped target. |
| [DbgStep](api/DbgStep.md) | Executes one instruction and stops again. |
| [DbgRunTo](api/DbgRunTo.md) | Continues until a given address is reached. |
| [DbgPause](api/DbgPause.md) | Interrupts a running target. |
| [DbgStop](api/DbgStop.md) | Terminates the target. |

### Inspection

| Function | Description |
|---|---|
| [DbgGetRegisters](api/DbgGetRegisters.md) | Reads the registers of the thread that caused the stop. |
| [DbgReadMemory](api/DbgReadMemory.md) | Reads memory of the target. |
| [DbgGetBaseAddress](api/DbgGetBaseAddress.md) | Returns the image base of the target. |

### Breakpoints

| Function | Description |
|---|---|
| [DbgToggleBreakpoint](api/DbgToggleBreakpoint.md) | Sets or removes a software breakpoint. |
| [DbgIsBreakpoint](api/DbgIsBreakpoint.md) | Tells whether a user breakpoint is set at an address. |
