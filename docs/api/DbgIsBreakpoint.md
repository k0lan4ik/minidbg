# DbgIsBreakpoint
Tells whether a user breakpoint is set at an address.

## Syntax

```c
BOOL __stdcall DbgIsBreakpoint(DbgSession* session, address);
```

```asm
stdcall [DbgIsBreakpoint], [session], address
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

`address`  
Address to check.

## Return value

`1` if a user breakpoint exists at `address`, `0` otherwise (also when the session is `0`).

## Remarks

- Temporary breakpoints created by [DbgRunTo](DbgRunTo.md) are not reported.
- The GUI calls this for every disassembled line to draw the breakpoint marker.

## When it can be called

Any state. See [session states](../overview.md#session-states).

## See also

- [DbgToggleBreakpoint](DbgToggleBreakpoint.md)

[Back to index](../README.md)
