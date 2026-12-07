# Constants

[Back to index](README.md) | [Events](events.md) | [Structures](structures.md)

## Event types

| Constant | Value |
|---|---|
| `EVENT_TYPE_ERROR` | 0 |
| `EVENT_TYPE_START` | 1 |
| `EVENT_TYPE_PAUSE` | 2 |
| `EVENT_TYPE_RESUME` | 3 |
| `EVENT_TYPE_EXIT` | 4 |
| `EVENT_TYPE_LOG` | 5 |

## Log types

| Constant | Value |
|---|---|
| `EVENT_LOG_TYPE_UNKNOWN` | 0 |
| `EVENT_LOG_TYPE_LOAD_DLL` | 1 |
| `EVENT_LOG_TYPE_UNLOAD_DLL` | 2 |
| `EVENT_LOG_TYPE_CREATE_THREAD` | 3 |
| `EVENT_LOG_TYPE_EXIT_THREAD` | 4 |
| `EVENT_LOG_TYPE_OUTPUT_DEBUG_STRING` | 5 |
| `EVENT_LOG_TYPE_EXCEPTION` | 6 |

`EVENT_LOG_TYPE_CREATE_THERAD` and `EVENT_LOG_TYPE_EXIT_THERAD` are old misspelled aliases of the thread constants. Use the correct names in new code.

## Error statuses

| Constant | Value |
|---|---|
| `EVENT_ERROR_STATUS_UNKNOWN` | 0 |
| `EVENT_ERROR_STATUS_START` | 1 |
| `EVENT_ERROR_STATUS_RIP` | 2 |
| `EVENT_ERROR_STATUS_WAIT` | 3 |
| `EVENT_ERROR_STATUS_CONTEXT` | 4 |

## Resume methods

| Constant | Value |
|---|---|
| `EVENT_RESUME_CONTINUE` | 1 |
| `EVENT_RESUME_STEP` | 2 |

## Stop reasons

| Constant | Value |
|---|---|
| `DBG_STOP_REASON_NONE` | 0 |
| `DBG_STOP_REASON_INITIAL_BREAKPOINT` | 1 |
| `DBG_STOP_REASON_MANUAL` | 2 |
| `DBG_STOP_REASON_STEP` | 3 |
| `DBG_STOP_REASON_BREAKPOINT` | 4 |
| `DBG_STOP_REASON_EXCEPTION` | 5 |
| `DBG_STOP_REASON_TEMP` | 6 |

## Limits and sizes

| Constant | Value | Meaning |
|---|---|---|
| `DBG_API_VERSION` | 1 | Current API version |
| `DBG_EVENT_QUEUE_CAPACITY` | 64 | Initial number of event slots, doubles when full |
| `DBG_MAX_THREADS` | 64 | Threads tracked per session |
| `DBG_MAX_BREAKPOINTS` | 32 | User breakpoints per session |
| `DBG_PATH_MAX_LENGHT` | 4096 (`0x1000`) | Longest accepted executable path in characters. The constant keeps its original spelling |
| `DBG_DLL_PATH_CHARS` | 1024 | Buffer for the path of a loaded DLL |
| `DBG_DEBUG_STRING_MAX` | 4096 | Bytes read from a target debug string |
| `DBG_POLL_MS` | 50 | Wait timeout of the worker loop in milliseconds, also the command check period |
