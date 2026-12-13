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

## Breakpoints

- A user breakpoint is a pair: address and original byte. The table holds 32 entries. Removing an entry moves the last one into the gap.
- Setting a breakpoint writes `0xCC` with `WriteProcessMemory` and flushes the instruction cache.
- When the CPU hits it, the exception address identifies the breakpoint. The core sets `EIP` to that address and reports reason 4.
- [DbgReadMemory](api/DbgReadMemory.md) patches the original bytes back into the returned buffer.

## Stepping over a breakpoint

When the thread sits on a breakpoint and the user continues or steps, the core:

1. writes the original byte back,
2. sets the trap flag (`TF`),
3. lets the thread execute one instruction,
4. on the single-step exception writes `0xCC` back.

For Continue this step is silent (no PAUSE event). For Step it ends with a PAUSE of reason 3.

## Run to

[DbgRunTo](api/DbgRunTo.md) uses one extra breakpoint kept outside the user table (`tempBpAddr`, `tempBpOrig`). It is removed when hit and at every stop. If a user breakpoint already exists at the target address, none is created.

## Threads in the target

The core keeps a table of thread ids and handles (up to 64), updated on thread create and exit events. Registers and steps are applied to the thread that caused the stop. Other threads keep running while the user steps.

## Event delivery

There is no queue. `DbgAddEvent` allocates an `EventSlot`, stores the type, the data pointer and the text pointer in it, and calls the callback set with [DbgSetEventCallback](api/DbgSetEventCallback.md) with the context and the slot. The worker thread makes the call and waits until it returns. Only the worker produces events, so they reach the callback in order and no lock is needed.

The slot, the data and the text belong to the callback from then on. [DbgFreeEvent](api/DbgFreeEvent.md) frees all three. If no callback is set, or the slot cannot be allocated, `DbgAddEvent` frees the data and the text itself and drops the event.

The session keeps the callback and the context in two fields (`eventCallback`, `eventContext`). They are not changed together atomically, so set them before [DbgStart](api/DbgStart.md).
