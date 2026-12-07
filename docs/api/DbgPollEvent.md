# DbgPollEvent
Takes the oldest event from the queue.

## Syntax

```c
EventSlot* __stdcall DbgPollEvent(DbgSession* session);
```

```asm
stdcall [DbgPollEvent], [session]
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

## Return value

A pointer to an [EventSlot](../structures.md#eventslot), or `0` if the queue is empty or the session is `0`.

## Remarks

- Events come out in the order they were produced. Call the function in a loop until it returns `0`. The GUI does this from a 100 ms timer.
- The slot, the structure behind `eventData` and the string behind `eventText` belong to the core. They stay valid only until the next call to `DbgPollEvent` or to [DbgDestroy](DbgDestroy.md). Format or copy what you need straight away.
- Use one consumer thread. Concurrent calls are not supported.

## When it can be called

Any state. See [session states](../overview.md#session-states).

## See also

- [Events](../events.md)
- [EventSlot](../structures.md#eventslot)

[Back to index](../README.md)
