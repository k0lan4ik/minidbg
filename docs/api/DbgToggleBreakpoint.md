# DbgToggleBreakpoint
Sets or removes a software breakpoint.

## Syntax

```c
BOOL __stdcall DbgToggleBreakpoint(DbgSession* session, address);
```

```asm
stdcall [DbgToggleBreakpoint], [session], address
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

`address`  
Address of the instruction.

## Return value

`TRUE` if the breakpoint was added or removed, `0` otherwise.

## Remarks

- If a breakpoint exists at `address` it is removed and the original byte is restored. Otherwise the original byte is read, saved, and replaced with `0xCC` (`INT3`).
- Adding fails if 32 breakpoints already exist or the byte cannot be read or written.
- When a breakpoint is hit the target stops with PAUSE reason 4 and `EIP` is moved back to the breakpoint address.
- Breakpoints are lost when the target exits.

## When it can be called

Target is stopped. See [session states](../overview.md#session-states).

## See also

- [DbgIsBreakpoint](DbgIsBreakpoint.md)
- [DbgRunTo](DbgRunTo.md)
- [DbgReadMemory](DbgReadMemory.md)

[Back to index](../README.md)
