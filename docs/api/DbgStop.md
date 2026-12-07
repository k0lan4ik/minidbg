# DbgStop
Terminates the target.

## Syntax

```c
BOOL __stdcall DbgStop(DbgSession* session);
```

```asm
stdcall [DbgStop], [session]
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

## Return value

`TRUE` if the session is active and the stop command was issued, `0` otherwise.

## Remarks

- The stop command replaces any command that is still waiting. The worker calls `TerminateProcess`, an EXIT event follows, and the session becomes idle again.
- After the EXIT event the session can be reused with [DbgStart](DbgStart.md).

## When it can be called

Session is active (target running or stopped). See [session states](../overview.md#session-states).

## See also

- [DbgStart](DbgStart.md)
- [DbgDestroy](DbgDestroy.md)

[Back to index](../README.md)
