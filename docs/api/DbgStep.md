# DbgStep
Executes one instruction and stops again.

## Syntax

```c
BOOL __stdcall DbgStep(DbgSession* session);
```

```asm
stdcall [DbgStep], [session]
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

## Return value

`TRUE` if the command was queued, `0` otherwise (same conditions as [DbgResume](DbgResume.md)).

## Remarks

- The core sets the trap flag in the stopped thread. A RESUME event with method `EVENT_RESUME_STEP` is posted, followed by a PAUSE event with reason 3 (step) after the instruction completes.
- When the current instruction has a user breakpoint on it, the original byte is restored for the step and `0xCC` is written back afterwards.
- To step over a `call`, the GUI disassembles the current instruction and uses [DbgRunTo](DbgRunTo.md) with the address of the next instruction.

## When it can be called

Target is stopped. See [session states](../overview.md#session-states).

## See also

- [DbgResume](DbgResume.md)
- [DbgRunTo](DbgRunTo.md)

[Back to index](../README.md)
