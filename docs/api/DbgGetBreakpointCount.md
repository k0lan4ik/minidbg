# DbgGetBreakpointCount
Returns the number of breakpoints of a session: software and hardware together.

## Syntax

```c
DWORD __stdcall DbgGetBreakpointCount(DbgSession* session);
```

```asm
stdcall [DbgGetBreakpointCount], [session]
```

## Return value

The number of breakpoints, `0` if the session is `0`.

## Remarks

Use it to size the array for [DbgGetBreakpoints](DbgGetBreakpoints.md). The number of software breakpoints is not limited: the list grows when it is full.

## See also

- [DbgGetBreakpoints](DbgGetBreakpoints.md)

[Back to index](../README.md)
