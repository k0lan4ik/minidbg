# DbgSetHwBreakpoint
Sets a hardware breakpoint.

## Syntax

```c
BOOL __stdcall DbgSetHwBreakpoint(DbgSession* session, DWORD address, DWORD kind, DWORD size);
```

```asm
stdcall [DbgSetHwBreakpoint], [session], [address], [kind], [size]
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

`address`  
The address to watch.

`kind`  
`DBG_BP_HW_EXEC` (1): the instruction at the address is about to execute.  
`DBG_BP_HW_WRITE` (2): the memory is written.  
`DBG_BP_HW_ACCESS` (3): the memory is read or written.

`size`  
`1`, `2` or `4` bytes. For an execution breakpoint the value is ignored and `1` is used. The address must be aligned to the size.

## Return value

`TRUE`, or `0` if the target is running, an argument is invalid, the address is not aligned or all four slots are in use.

## Remarks

- The processor has four debug registers, so at most four hardware breakpoints exist at the same time. The core writes them into every thread of the target and into the threads created later.
- A hit stops the target with reason `DBG_STOP_REASON_HARDWARE` (8). An execution breakpoint stops before the instruction runs. A data breakpoint stops after the instruction that touched the memory, so `EIP` points to the next instruction.
- The breakpoints are removed when a new session starts.
- A hardware execution breakpoint also counts for [DbgIsBreakpoint](DbgIsBreakpoint.md).

## When it can be called

Target stopped. See [session states](../overview.md#session-states).

## See also

- [DbgRemoveHwBreakpoint](DbgRemoveHwBreakpoint.md)
- [DbgGetBreakpoints](DbgGetBreakpoints.md)

[Back to index](../README.md)
