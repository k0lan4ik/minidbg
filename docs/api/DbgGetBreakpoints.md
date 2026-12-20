# DbgGetBreakpoints
Copies the breakpoints of a session into an array.

## Syntax

```c
DWORD __stdcall DbgGetBreakpoints(DbgSession* session, DbgBreakpointInfo* info, DWORD maxCount);
```

```asm
stdcall [DbgGetBreakpoints], [session], info, [maxCount]
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

`info`  
An array of at least `maxCount` [DbgBreakpointInfo](../structures.md#dbgbreakpointinfo) entries.

`maxCount`  
The capacity of the array.

## Return value

The number of entries written. The software breakpoints come first, then the hardware ones.

## When it can be called

Any state. The list changes only through [DbgToggleBreakpoint](DbgToggleBreakpoint.md), [DbgSetHwBreakpoint](DbgSetHwBreakpoint.md) and [DbgRemoveHwBreakpoint](DbgRemoveHwBreakpoint.md), which work on a stopped target, and when a new session starts.

## See also

- [DbgGetBreakpointCount](DbgGetBreakpointCount.md)
- [DbgIsBreakpoint](DbgIsBreakpoint.md)

[Back to index](../README.md)
