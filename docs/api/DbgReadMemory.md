# DbgReadMemory
Reads memory of the target.

## Syntax

```c
DWORD __stdcall DbgReadMemory(DbgSession* session, address, buffer, count);
```

```asm
stdcall [DbgReadMemory], [session], address, buffer, count
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

`address`  
Address in the target to read from.

`buffer`  
Buffer that receives the bytes.

`count`  
Number of bytes to read.

## Return value

The number of bytes actually read. `0` if the session is `0`, the target is not stopped, or nothing could be read.

## Remarks

- Partial reads are allowed. When a range crosses into an unmapped page the bytes before it are returned.
- Bytes that belong to user breakpoints are replaced with the original instruction bytes, so memory and disassembly never show `0xCC` for your own breakpoints.
- Memory is read with `ReadProcessMemory`, so the usual access rules apply.

## When it can be called

Target is stopped. See [session states](../overview.md#session-states).

## See also

- [DbgGetRegisters](DbgGetRegisters.md)
- [DbgToggleBreakpoint](DbgToggleBreakpoint.md)
- [DbgGetBaseAddress](DbgGetBaseAddress.md)

[Back to index](../README.md)
