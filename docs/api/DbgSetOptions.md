# DbgSetOptions
Sets the options of a session. They are used by the next [DbgStart](DbgStart.md).

## Syntax

```c
BOOL __stdcall DbgSetOptions(DbgSession* session, DWORD options);
```

```asm
stdcall [DbgSetOptions], [session], [options]
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

`options`  
A combination of:

| Value | Constant | Meaning |
|---|---|---|
| 1 | `DBG_OPT_BREAK_AT_ENTRY` | After the initial breakpoint the core sets a breakpoint at the entry point of the program. The next resume runs to it and stops with reason `DBG_STOP_REASON_ENTRY` (7). |

## Return value

`TRUE`, or `0` if the session is `0`.

## Remarks

- The initial breakpoint stop is not skipped. The entry point breakpoint comes in addition to it.
- The entry point breakpoint stays until it is hit. Reads of the target memory do not show its `0xCC`.
- The default is `0`: no options.

## When it can be called

Any state. The value is read when the initial breakpoint is reached.

## See also

- [DbgStart](DbgStart.md)

[Back to index](../README.md)
