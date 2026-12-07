# DbgResume
Continues a stopped target.

## Syntax

```c
BOOL __stdcall DbgResume(DbgSession* session);
```

```asm
stdcall [DbgResume], [session]
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

## Return value

`TRUE` if the command was queued. `0` if the session is `0`, the target is not stopped, or another command is still waiting for the worker.

## Remarks

- The call only queues the command. A RESUME event with method `EVENT_RESUME_CONTINUE` confirms that the target is running again.
- If the target is stopped on a user breakpoint, the core silently steps over it first (restores the original byte, single steps, puts `0xCC` back) and then continues.

## When it can be called

Target is stopped. See [session states](../overview.md#session-states).

## See also

- [DbgStep](DbgStep.md)
- [DbgRunTo](DbgRunTo.md)
- [DbgPause](DbgPause.md)

[Back to index](../README.md)
