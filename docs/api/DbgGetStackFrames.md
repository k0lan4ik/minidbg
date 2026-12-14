# DbgGetStackFrames
Walks the call stack of the thread that caused the stop.

## Syntax

```c
DWORD __stdcall DbgGetStackFrames(DbgSession* session, DbgFrame* frames, DWORD maxFrames);
```

```asm
stdcall [DbgGetStackFrames], [session], frames, [maxFrames]
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

`frames`  
An array of at least `maxFrames` [DbgFrame](../structures.md#dbgframe) entries.

`maxFrames`  
The capacity of the array.

## Return value

The number of frames written, or `0` if the session is `0`, the target is running, `frames` is `0` or `maxFrames` is `0`.

## Remarks

- Frame `0` is the current instruction. Each next frame is a return address found through the chain of saved `EBP` values. The function recognises the places where the frame is not built yet: before `push ebp`, before `mov ebp, esp` and at `ret`.
- The core copies up to 1 MB of the stack once and follows the chain in the copy, so the walk costs one memory read.
- The walk stops at the first value that is not a valid link: an unaligned or non-increasing `EBP`, a zero return address or a read outside the copy.
- If the result equals `maxFrames` there can be more frames. Call again with a larger array.
- Code compiled without frame pointers gives a short or empty chain.

## When it can be called

Target stopped. See [session states](../overview.md#session-states).

## See also

- [DbgGetRegisters](DbgGetRegisters.md)
- [DbgFindModule](DbgFindModule.md)

[Back to index](../README.md)
