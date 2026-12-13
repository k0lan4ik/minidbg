# DbgSetEventCallback
Registers the function that receives every event of the session.

## Syntax

```c
typedef void (__stdcall *DbgEventCallback)(void* context, EventSlot* event);

BOOL __stdcall DbgSetEventCallback(DbgSession* session, DbgEventCallback callback, void* context);
```

```asm
stdcall [DbgSetEventCallback], [session], CoreEventCallback, [context]
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

`callback`  
The function to call, or `0` to remove it. It takes `context` and a pointer to an [EventSlot](../structures.md#eventslot) and uses the stdcall convention.

`context`  
A value that the core passes to `callback` unchanged. The GUI passes its window handle.

## Return value

`TRUE`, or `0` if the session is `0`.

## Remarks

- The core has no event queue. Every event is passed to the callback at once, on the worker thread, in the order it was produced.
- The event belongs to the receiver from the moment the callback gets it. Release it exactly once with [DbgFreeEvent](DbgFreeEvent.md), from any thread.
- The callback must return quickly. The worker waits for it. The GUI only posts a window message with the event pointer and frees the event later on its own thread.
- If no callback is set, the core frees the event and drops it.
- Set the callback before [DbgStart](DbgStart.md) and do not change it while the target runs. The function and the context are stored one after the other, not as a pair.
- Remove the callback before [DbgDestroy](DbgDestroy.md). The context must stay valid until `DbgDestroy` returns.

## When it can be called

Any state, but see the remarks about running targets. See [session states](../overview.md#session-states).

## See also

- [DbgFreeEvent](DbgFreeEvent.md)
- [Events](../events.md)

[Back to index](../README.md)
