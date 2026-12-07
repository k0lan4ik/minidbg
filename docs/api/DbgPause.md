# DbgPause
Interrupts a running target.

## Syntax

```c
BOOL __stdcall DbgPause(DbgSession* session);
```

```asm
stdcall [DbgPause], [session]
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

## Return value

`TRUE` if the command was queued. `0` if the session is `0`, not active, the target is already stopped, or another command is pending.

## Remarks

- The worker checks for commands at least every 50 ms. It then calls `DebugBreakProcess`, and the resulting breakpoint exception is reported as a PAUSE event with reason 2 (manual pause).
- The pause is reported for the main thread of the target, not necessarily for the thread that was executing.

## When it can be called

Target is running. See [session states](../overview.md#session-states).

## See also

- [DbgResume](DbgResume.md)
- [DbgStop](DbgStop.md)

[Back to index](../README.md)
