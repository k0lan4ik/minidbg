# DbgGetModule
Copies a module entry by index.

## Syntax

```c
BOOL __stdcall DbgGetModule(DbgSession* session, DWORD index, DbgModule* info);
```

```asm
stdcall [DbgGetModule], [session], [index], info
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

`index`  
A zero-based index less than the result of [DbgGetModuleCount](DbgGetModuleCount.md). Index `0` is the main executable.

`info`  
Receives a copy of the [DbgModule](../structures.md#dbgmodule) entry.

## Return value

`TRUE`, or `0` if the session is `0`, the target is running, `info` is `0` or `index` is out of range.

## When it can be called

Target stopped. See [session states](../overview.md#session-states).

## See also

- [DbgGetModuleCount](DbgGetModuleCount.md)
- [DbgFindModule](DbgFindModule.md)

[Back to index](../README.md)
