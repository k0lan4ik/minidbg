# DbgRunTo
Continues until a given address is reached.

## Syntax

```c
BOOL __stdcall DbgRunTo(DbgSession* session, address);
```

```asm
stdcall [DbgRunTo], [session], address
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

`address`  
Address where the target should stop.

## Return value

`TRUE` if the command was queued, `0` otherwise (same conditions as [DbgResume](DbgResume.md)).

## Remarks

- Implemented with one temporary breakpoint. When it is hit the target stops with PAUSE reason 6 (run to) and the temporary breakpoint is removed.
- If a user breakpoint already exists at `address`, no temporary breakpoint is needed. The target stops there with reason 4 (breakpoint).
- The temporary breakpoint is also removed at the next stop of any kind, so at most one exists at a time.
- Other breakpoints stay active, so execution can stop before reaching `address`.

## When it can be called

Target is stopped. See [session states](../overview.md#session-states).

## See also

- [DbgResume](DbgResume.md)
- [DbgStep](DbgStep.md)
- [DbgToggleBreakpoint](DbgToggleBreakpoint.md)

[Back to index](../README.md)
