# DbgCreate
Creates a debug session.

## Syntax

```c
DbgSession* __stdcall DbgCreate(void);
```

```asm
stdcall [DbgCreate]
```

## Parameters

None.

## Return value

A pointer to the new session, or `0` if memory or a synchronization object could not be allocated.

## Remarks

- The session is created idle (`DBG_STATE_IDLE`). It owns an event queue of 64 slots, a mutex that protects the queue, and an event object used to send commands to the worker thread.
- The pointer is opaque to the caller. Pass it as the first argument to every other function and release it with [DbgDestroy](DbgDestroy.md).
- On failure everything allocated so far is released before the function returns.

## When it can be called

Any time. See [session states](../overview.md#session-states).

## See also

- [DbgDestroy](DbgDestroy.md)
- [DbgStart](DbgStart.md)

[Back to index](../README.md)
