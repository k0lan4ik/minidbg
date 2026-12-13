# DbgFreeEvent
Releases an event that the core passed to the callback.

## Syntax

```c
void __stdcall DbgFreeEvent(EventSlot* event);
```

```asm
stdcall [DbgFreeEvent], [event]
```

## Parameters

`event`  
The pointer received by the callback set with [DbgSetEventCallback](DbgSetEventCallback.md). `0` is allowed and does nothing.

## Return value

None.

## Remarks

- Frees the slot, the structure behind `eventData` and the string behind `eventText`. After the call none of them may be used.
- Call it exactly once for every event, after the event has been shown or copied. It can be called from any thread and does not need a session.

## When it can be called

Any time after the DLL is loaded.

## See also

- [DbgSetEventCallback](DbgSetEventCallback.md)
- [Events](../events.md)

[Back to index](../README.md)
