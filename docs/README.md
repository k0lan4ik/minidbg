# miniDbgCore documentation
miniDbgCore.dll is the debugger core of MiniDbg: a small 32-bit user-mode debugger engine written in FASM. These pages describe API version 1.4.

The GUI that uses the core is in the same repository: [MiniDbg on GitHub](https://github.com/k0lan4ik/minidbg).

## Start here

- [Overview](overview.md): architecture, threads, session states and a typical call sequence.
- [Events](events.md): how the core reports what happens in the target.
- [Structures](structures.md): `EventSlot`, event data structures, `DbgRegisters`, `DbgModule`, `DbgFrame` and `DbgBreakpointInfo`.
- [Constants](constants.md): event types, stop reasons, options, breakpoint kinds, error statuses and limits.
- [Internals](internals.md): how stepping, breakpoints, hardware breakpoints and the worker thread work.

## Functions

### Session management

| Function | Description |
|---|---|
| [DbgGetApiVersion](api/DbgGetApiVersion.md) | Returns the version of the core API. |
| [DbgCreate](api/DbgCreate.md) | Creates a debug session. |
| [DbgDestroy](api/DbgDestroy.md) | Ends a session and frees all of its resources. |
| [DbgSetOptions](api/DbgSetOptions.md) | Sets the options of a session, for example the stop at the entry point. |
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

### Inspection and editing

| Function | Description |
|---|---|
| [DbgGetRegisters](api/DbgGetRegisters.md) | Reads the registers of the thread that caused the stop. |
| [DbgSetRegisters](api/DbgSetRegisters.md) | Changes a register of the thread that caused the stop. |
| [DbgReadMemory](api/DbgReadMemory.md) | Reads memory of the target. |
| [DbgWriteMemory](api/DbgWriteMemory.md) | Writes bytes into the memory of the target. |
| [DbgGetBaseAddress](api/DbgGetBaseAddress.md) | Returns the image base of the target. |
| [DbgGetStackFrames](api/DbgGetStackFrames.md) | Builds the list of stack frames from the EBP chain. |

### Modules

| Function | Description |
|---|---|
| [DbgGetModuleCount](api/DbgGetModuleCount.md) | Returns the number of loaded modules. |
| [DbgGetModule](api/DbgGetModule.md) | Returns a loaded module by index. |
| [DbgFindModule](api/DbgFindModule.md) | Finds the module that contains an address. |

### Breakpoints

| Function | Description |
|---|---|
| [DbgToggleBreakpoint](api/DbgToggleBreakpoint.md) | Sets or removes a software breakpoint. The number of breakpoints is not limited. |
| [DbgIsBreakpoint](api/DbgIsBreakpoint.md) | Tells whether a software or a hardware execution breakpoint is set at an address. |
| [DbgSetHwBreakpoint](api/DbgSetHwBreakpoint.md) | Sets a hardware breakpoint on execution, write or read/write access (4 at most). |
| [DbgRemoveHwBreakpoint](api/DbgRemoveHwBreakpoint.md) | Removes a hardware breakpoint. |
| [DbgGetBreakpointCount](api/DbgGetBreakpointCount.md) | Returns the number of breakpoints of both kinds. |
| [DbgGetBreakpoints](api/DbgGetBreakpoints.md) | Lists all breakpoints with their address, kind and size. |
