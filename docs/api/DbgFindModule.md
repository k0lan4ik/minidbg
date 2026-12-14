# DbgFindModule
Finds the module that contains an address.

## Syntax

```c
BOOL __stdcall DbgFindModule(DbgSession* session, DWORD address, DbgModule* info);
```

```asm
stdcall [DbgFindModule], [session], [address], info
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

`address`  
An address in the target.

`info`  
Receives a copy of the [DbgModule](../structures.md#dbgmodule) entry. May be `0` if only the answer is needed.

## Return value

`TRUE` if `address` lies inside a loaded module, `0` otherwise or if the session is `0` or the target is running.

## Remarks

- The table contains the main executable and every DLL loaded so far. The core fills it from the process-created and DLL-loaded debug events, so it does not depend on the GUI having seen those events.
- A module whose headers could not be read has size `0` and is never found.
- The result is a copy. It stays valid after the module is unloaded.

## When it can be called

Target stopped. See [session states](../overview.md#session-states).

## See also

- [DbgGetModuleCount](DbgGetModuleCount.md)
- [DbgGetModule](DbgGetModule.md)

[Back to index](../README.md)
