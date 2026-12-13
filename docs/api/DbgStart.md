# DbgStart
Starts an executable under the debugger.

## Syntax

```c
BOOL __stdcall DbgStart(DbgSession* session, exePath);
```

```asm
stdcall [DbgStart], [session], exePath
```

## Parameters

`session`  
The pointer returned by [DbgCreate](DbgCreate.md).

`exePath`  
Pointer to a null-terminated UTF-16 path of the executable. At most 4096 characters including the terminator.

## Return value

`TRUE` if the worker thread was created, `0` if the session is `0` or not idle, `exePath` is `0` or has no terminator within 4096 characters, or the thread could not be created.

## Remarks

- The function returns at once. The process is created on the worker thread, so launch problems are not reported through the return value. They arrive later as an [error event](../events.md#error-events) through the event callback.
- Set the callback with [DbgSetEventCallback](DbgSetEventCallback.md) before this call. Without a callback the events are dropped.
- The core copies the path. The caller may free its buffer after the call.
- Only 32-bit (i386) PE files are accepted. A PE file with another machine type produces an error event with status `EVENT_ERROR_STATUS_START` and Win32 code 193. A file that cannot be read or is not a PE file is passed to `CreateProcessW`, which reports the real error.
- The target is created with `DEBUG_ONLY_THIS_PROCESS`, so child processes of the target are not debugged.
- After a successful start the session is active. The usual event order is a START event, DLL and thread log events, then a PAUSE event for the initial breakpoint (reason 1).

## When it can be called

Session is idle. See [session states](../overview.md#session-states).

## See also

- [DbgSetEventCallback](DbgSetEventCallback.md)
- [DbgStop](DbgStop.md)
- [DbgDestroy](DbgDestroy.md)

[Back to index](../README.md)
