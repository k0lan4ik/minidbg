# DbgGetApiVersion
Returns the version of the core API.

## Syntax

```c
DWORD __stdcall DbgGetApiVersion(void);
```

```asm
stdcall [DbgGetApiVersion]
```

## Parameters

None.

## Return value

The API version. The current version is `1.3`.

## Remarks

- Call this first, right after `GetProcAddress`. The GUI compares the value with the version it was built for and refuses to run on a mismatch.
- The version changes only when an exported function or a public structure changes in an incompatible way.

## When it can be called

Any time after the DLL is loaded. See [session states](../overview.md#session-states).

## See also

- [DbgCreate](DbgCreate.md)

[Back to index](../README.md)
