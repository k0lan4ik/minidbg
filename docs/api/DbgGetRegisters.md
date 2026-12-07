# DbgGetRegisters
Reads the registers of the thread that caused the stop.

## Syntax

```c
BOOL __stdcall DbgGetRegisters(DbgSession* session, pRegs);
```

```asm
stdcall [DbgGetRegisters], [session], pRegs
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

`pRegs`  
Pointer to a [DbgRegisters](../structures.md#dbgregisters) structure (64 bytes) that receives the values.

## Return value

`TRUE` and the structure is filled, or `0` if the session or `pRegs` is `0`, the target is not running under the debugger in a stopped state, or the thread context could not be read.

## Remarks

- Only the stopped thread is read. The core fetches its full context with `GetThreadContext`.
- At a breakpoint stop `EIP` already points at the address of the breakpoint, not behind the `0xCC` byte.

## When it can be called

Target is stopped. See [session states](../overview.md#session-states).

## See also

- [DbgReadMemory](DbgReadMemory.md)
- [DbgRegisters](../structures.md#dbgregisters)

[Back to index](../README.md)
