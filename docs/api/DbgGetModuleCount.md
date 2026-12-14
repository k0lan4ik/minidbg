# DbgGetModuleCount
Returns the number of loaded modules.

## Syntax

```c
DWORD __stdcall DbgGetModuleCount(DbgSession* session);
```

```asm
stdcall [DbgGetModuleCount], [session]
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

## Return value

The number of modules, including the main executable, or `0` if the session is `0` or the target is running.

## Remarks

Modules are numbered in load order. Unloading a module renumbers the later ones.

## When it can be called

Target stopped. See [session states](../overview.md#session-states).

## See also

- [DbgGetModule](DbgGetModule.md)
- [DbgFindModule](DbgFindModule.md)

[Back to index](../README.md)
