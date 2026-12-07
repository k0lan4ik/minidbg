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
- Pending events are freed together with the queue. After the call the session pointer and every `EventSlot` pointer obtained from it are invalid.
- Passing `0` is allowed and does nothing.

## When it can be called

Any state. See [session states](../overview.md#session-states).

## See also

- [DbgCreate](DbgCreate.md)
- [DbgStop](DbgStop.md)

[Back to index](../README.md)
