# DbgRemoveHwBreakpoint
Removes a hardware breakpoint.

## Syntax

```c
BOOL __stdcall DbgRemoveHwBreakpoint(DbgSession* session, DWORD address, DWORD kind);
```

```asm
stdcall [DbgRemoveHwBreakpoint], [session], [address], [kind]
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

`address`, `kind`  
The values that were passed to [DbgSetHwBreakpoint](DbgSetHwBreakpoint.md).

## Return value

`TRUE` if the breakpoint existed and was removed, `0` otherwise or if the target is running.

## When it can be called

Target stopped. See [session states](../overview.md#session-states).

## See also

- [DbgSetHwBreakpoint](DbgSetHwBreakpoint.md)

[Back to index](../README.md)
