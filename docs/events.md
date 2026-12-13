# Events

[Back to index](README.md) | [Structures](structures.md) | [Constants](constants.md)

The core reports everything that happens in the target as events. Each event is passed to the callback set with [DbgSetEventCallback](api/DbgSetEventCallback.md) as an [EventSlot](structures.md#eventslot), in the order it was produced.

## Lifetime

The core has no event queue. The callback is called on the worker thread at the moment the event is produced, and the event belongs to the receiver from then on. The slot, the structure behind `eventData` and the string behind `eventText` stay valid until the receiver calls [DbgFreeEvent](api/DbgFreeEvent.md). Call it exactly once for every event. It can be called on any thread.

The worker waits until the callback returns, so the callback must be short. The GUI posts a window message with the event pointer and does the work, and the call to `DbgFreeEvent`, when it handles that message.

If no callback is set, the core frees every event itself and nothing is reported.

## Event types

| Type | Data | Text | Produced when |
|---|---|---|---|
| `EVENT_TYPE_START` (1) | [EventDataStart](structures.md#eventdatastart) | Executable path | The target process has been created |
| `EVENT_TYPE_PAUSE` (2) | [EventDataPause](structures.md#eventdatapause) | None | The target stopped and waits for a command |
| `EVENT_TYPE_RESUME` (3) | [EventDataResume](structures.md#eventdataresume) | None | A resume or step command was accepted |
| `EVENT_TYPE_EXIT` (4) | [EventDataExit](structures.md#eventdataexit) | None | The target process ended |
| `EVENT_TYPE_LOG` (5) | [EventDataLog](structures.md#eventdatalog) | Depends on the log type | Informational debug event |
| `EVENT_TYPE_ERROR` (0) | [EventDataError](structures.md#eventdataerror) | None | Something failed |

`eventData` or `eventText` can be `0`. Check before using them.

## Pause events

`EventDataPause.reasone` tells why the target stopped.

| Value | Constant | Meaning |
|---|---|---|
| 0 | `DBG_STOP_REASON_NONE` | Unknown |
| 1 | `DBG_STOP_REASON_INITIAL_BREAKPOINT` | The loader breakpoint at program start |
| 2 | `DBG_STOP_REASON_MANUAL` | [DbgPause](api/DbgPause.md) |
| 3 | `DBG_STOP_REASON_STEP` | [DbgStep](api/DbgStep.md) completed |
| 4 | `DBG_STOP_REASON_BREAKPOINT` | A user breakpoint was hit |
| 5 | `DBG_STOP_REASON_EXCEPTION` | Reserved for exceptions |
| 6 | `DBG_STOP_REASON_TEMP` | The target of [DbgRunTo](api/DbgRunTo.md) was reached |

`address` is the instruction pointer of the stopped thread. After a PAUSE event the registers and memory are available.

## Resume events

`EventDataResume.metod` is `EVENT_RESUME_CONTINUE` (1) or `EVENT_RESUME_STEP` (2). A RESUME event means the target is running again, even if only for one instruction.

## Log events

`EventDataLog.type` selects the meaning of the other fields.

| Value | Constant | `address` | `value` | Text |
|---|---|---|---|---|
| 1 | `EVENT_LOG_TYPE_LOAD_DLL` | Base address | not used | DLL path |
| 2 | `EVENT_LOG_TYPE_UNLOAD_DLL` | Base address | not used | None |
| 3 | `EVENT_LOG_TYPE_CREATE_THREAD` | Start address | not used | None |
| 4 | `EVENT_LOG_TYPE_EXIT_THREAD` | not used | Exit code | None |
| 5 | `EVENT_LOG_TYPE_OUTPUT_DEBUG_STRING` | not used | not used | The string, line breaks at the end removed |
| 6 | `EVENT_LOG_TYPE_EXCEPTION` | Exception address | Exception code | None |

`threadId` is filled for every log type. The DLL path comes from the file handle of the loaded module. It can be missing, in which case the text is `0`.

## Error events

`EventDataError.status` tells what failed and `win32Error` carries the Win32 error code.

| Value | Constant | Meaning | Ends the session |
|---|---|---|---|
| 1 | `EVENT_ERROR_STATUS_START` | The target could not be started. Code 193 means a non-i386 executable | Yes |
| 2 | `EVENT_ERROR_STATUS_RIP` | The target reported a RIP debug event | No |
| 3 | `EVENT_ERROR_STATUS_WAIT` | Waiting for debug events failed | Yes |
| 4 | `EVENT_ERROR_STATUS_CONTEXT` | The thread context could not be changed for a step | No |

## Typical sequence

1. START
2. LOG events for loaded DLLs and created threads
3. PAUSE (reason 1)
4. RESUME, then LOG events, then PAUSE or EXIT, repeated
5. EXIT
