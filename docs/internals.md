# Internals

[Back to index](README.md) | [Overview](overview.md)

This page explains how the core works inside. It is not needed to use the API.

## Worker loop

The worker thread created by [DbgStart](api/DbgStart.md) does this:

1. Checks that the file is an i386 PE (`DbgCheckPe`). Unreadable files are passed on to `CreateProcessW` so that it reports the real error.
2. Creates the process with `DEBUG_ONLY_THIS_PROCESS`.
3. Loops: checks for a pause or stop command, then calls `WaitForDebugEvent` with a 50 ms timeout.
4. Dispatches each debug event to a handler through a table indexed by the event code. A handler returns the status for `ContinueDebugEvent`, or `0` when the process has exited.
5. If a handler asked for a stop, the worker publishes a PAUSE event and waits for a command (`DbgHandleStop`). Then it continues the event.
6. On exit it closes the handles, clears the session and sets the state back to idle.

## Commands

[DbgResume](api/DbgResume.md), [DbgStep](api/DbgStep.md), [DbgRunTo](api/DbgRunTo.md) and [DbgPause](api/DbgPause.md) put a command number into one slot with an atomic compare-and-exchange and signal an event object. If the slot is occupied the call returns `0`. The worker takes the command with an atomic exchange, so a stale signal is harmless: it takes the command first and only then waits.

[DbgStop](api/DbgStop.md) exchanges the slot unconditionally, so a stop overrides anything pending.

## Software breakpoints

- The breakpoints are kept in a list on the heap: a block of pairs of address and original byte. The first breakpoint allocates room for 8 entries. When the list is full the block is doubled with `HeapReAlloc`, so the number of breakpoints is not limited and an empty session takes no memory for them.
- Removing an entry moves the last one into the gap. The block is not shrunk and is reused by the next session. It is freed by [DbgDestroy](api/DbgDestroy.md).
- Setting a breakpoint reads the original byte, adds the entry (this can grow the list), writes `0xCC` with `WriteProcessMemory` and flushes the instruction cache. If writing fails, the entry is removed again.
- When the CPU hits it, the exception address identifies the breakpoint. The core sets `EIP` to that address and reports reason 4.
- [DbgReadMemory](api/DbgReadMemory.md) patches the original bytes back into the returned buffer. The same is done for the temporary and the entry point breakpoints.

## Stepping over a breakpoint

When the thread sits on a breakpoint and the user continues or steps, the core:

1. writes the original byte back,
2. sets the trap flag (`TF`),
3. lets the thread execute one instruction,
4. on the single-step exception writes `0xCC` back.

For Continue this step is silent (no PAUSE event). For Step it ends with a PAUSE of reason 3.

## Run to

[DbgRunTo](api/DbgRunTo.md) uses one extra breakpoint kept outside the user list (`tempBpAddr`, `tempBpOrig`). It is removed when hit and at every stop. If a user breakpoint already exists at the target address, none is created.

## Entry point breakpoint

With the option `DBG_OPT_BREAK_AT_ENTRY` ([DbgSetOptions](api/DbgSetOptions.md)) the core reacts to the loader breakpoint in two steps. It still stops there with reason 1. Before that it writes `0xCC` at the entry point of the main module (`entryBpAddr`, `entryBpOrig`; the entry point comes from the module list, module 0). The next Continue runs to that address and the stop is reported with reason 7. The breakpoint is then removed.

It is kept apart from the temporary breakpoint because the temporary one is cleared at every stop. A stop in a DLL initializer or at a user breakpoint before the entry point must not lose it. If a user breakpoint already sits at the entry point, no extra breakpoint is created and that user breakpoint stops the target as usual.

## Hardware breakpoints

The core keeps four slots in the session (`hwKind`, `hwAddr`, `hwSize`), one for each debug register DR0 to DR3. A slot with kind `0` is free.

- **Setting.** [DbgSetHwBreakpoint](api/DbgSetHwBreakpoint.md) checks the kind, the size (1, 2 or 4) and the alignment of the address, takes a free slot and writes the slots into every known thread with `SetThreadContext`: DR0 to DR3 from the addresses, DR6 cleared and DR7 built from the slots. In DR7 each slot has an enable bit, two bits for the access type (execute `00`, write `01`, read or write `11`) and two bits for the length (1 byte `00`, 2 bytes `01`, 4 bytes `11`). If no thread accepted the registers, the slot is released again and the call fails.
- **New threads.** The debug registers belong to a thread. On every thread-create event the core writes the slots into the new thread before it runs.
- **Hit.** The CPU reports a hit as a single-step exception. On such an exception the core reads DR6 of the thread. If one of the low four bits is set and the slot is in use, the stop is reported with reason 8. DR6 is cleared, because the CPU never clears it.
- **Execution breakpoints** are faults: the exception comes before the instruction runs. The core sets the resume flag (`RF`) in `EFLAGS`, so the instruction can run on the next resume without faulting again.
- **Data breakpoints** are traps: the exception comes after the instruction, and `EIP` already points to the next one.
- **Steps.** If a hardware breakpoint fires while a step or the silent step over a software breakpoint is running, that step ends at once: the trap flag is cleared, a removed `0xCC` is put back and the stop has reason 8.

The slots are cleared when a new session starts. [DbgIsBreakpoint](api/DbgIsBreakpoint.md) also reports a hardware execution breakpoint, so a client can draw one marker for both kinds.

## Modules

The core keeps the list of loaded modules (the main image and every DLL) in a block that grows by doubling. The list is updated in the handlers of the create-process, load-DLL and unload-DLL events, before the matching events reach the callback. [DbgFindModule](api/DbgFindModule.md) answers from this list without reading the target.

## Threads in the target

The core keeps a table of thread ids and handles (up to 64), updated on thread create and exit events. Registers and steps are applied to the thread that caused the stop. Other threads keep running while the user steps. Hardware breakpoints are written into all threads of the table.

## Event delivery

There is no queue. `DbgAddEvent` allocates an `EventSlot`, stores the type, the data pointer and the text pointer in it, and calls the callback set with [DbgSetEventCallback](api/DbgSetEventCallback.md) with the context and the slot. The worker thread makes the call and waits until it returns. Only the worker produces events, so they reach the callback in order and no lock is needed.

The slot, the data and the text belong to the callback from then on. [DbgFreeEvent](api/DbgFreeEvent.md) frees all three. If no callback is set, or the slot cannot be allocated, `DbgAddEvent` frees the data and the text itself and drops the event.

The session keeps the callback and the context in two fields (`eventCallback`, `eventContext`). They are not changed together atomically, so set them before [DbgStart](api/DbgStart.md).
