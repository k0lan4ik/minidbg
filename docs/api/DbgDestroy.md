# DbgDestroy
Ends a session and frees all of its resources.

## Syntax

```c
void __stdcall DbgDestroy(DbgSession* session);
```

```asm
stdcall [DbgDestroy], [session]
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md). May be `0`.

## Return value

No return value.

## Remarks

- If a target is still active the function sends a stop command, which terminates the target, and waits up to 5 seconds for the worker thread to exit.
- If the worker does not exit in time the function returns without freeing the session.
- The core keeps no events, so there is nothing to free. Events that the callback has already received stay valid and still have to be released with [DbgFreeEvent](DbgFreeEvent.md). After the call the session pointer is invalid.
- Remove the callback with `DbgSetEventCallback(session, 0, 0)` before the call. If it is still set, the worker can call it while it shuts down, so the context must stay valid until `DbgDestroy` returns.
- Passing `0` is allowed and does nothing.

## When it can be called

Any state. See [session states](../overview.md#session-states).

## See also

- [DbgCreate](DbgCreate.md)
- [DbgStop](DbgStop.md)

[Back to index](../README.md)
