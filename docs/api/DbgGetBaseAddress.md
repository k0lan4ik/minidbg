# DbgGetBaseAddress
Returns the image base of the target.

## Syntax

```c
DWORD __stdcall DbgGetBaseAddress(DbgSession* session);
```

```asm
stdcall [DbgGetBaseAddress], [session]
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

## Return value

The load address of the main executable, or `0` if there is no target.

## Remarks

- The value is recorded when the target process is created and cleared when the session ends.
- The GUI uses it to read the PE headers, find the `.data` section and show it in the memory panel.

## When it can be called

Any state. See [session states](../overview.md#session-states).

## See also

- [DbgReadMemory](DbgReadMemory.md)

[Back to index](../README.md)
