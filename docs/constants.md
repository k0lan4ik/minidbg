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

| Constant | Value | Meaning |
|---|---|---|
| `DBG_STOP_REASON_NONE` | 0 | Unknown |
| `DBG_STOP_REASON_INITIAL_BREAKPOINT` | 1 | The loader breakpoint at program start |
| `DBG_STOP_REASON_MANUAL` | 2 | [DbgPause](api/DbgPause.md) |
| `DBG_STOP_REASON_STEP` | 3 | [DbgStep](api/DbgStep.md) completed |
| `DBG_STOP_REASON_BREAKPOINT` | 4 | A software breakpoint was hit |
| `DBG_STOP_REASON_EXCEPTION` | 5 | Reserved for exceptions |
| `DBG_STOP_REASON_TEMP` | 6 | The target of [DbgRunTo](api/DbgRunTo.md) was reached |
| `DBG_STOP_REASON_ENTRY` | 7 | The entry point of the program was reached ([DBG_OPT_BREAK_AT_ENTRY](#session-options)) |
| `DBG_STOP_REASON_HARDWARE` | 8 | A hardware breakpoint was hit |

## Session options

Passed to [DbgSetOptions](api/DbgSetOptions.md).

| Constant | Value | Meaning |
|---|---|---|
| `DBG_OPT_BREAK_AT_ENTRY` | 1 | After the initial breakpoint, run on to the entry point of the program and stop there |

## Breakpoint kinds

Used in [DbgBreakpointInfo](structures.md#dbgbreakpointinfo) and as the `kind` argument of [DbgSetHwBreakpoint](api/DbgSetHwBreakpoint.md) and [DbgRemoveHwBreakpoint](api/DbgRemoveHwBreakpoint.md).

| Constant | Value | Meaning |
|---|---|---|
| `DBG_BP_SOFTWARE` | 0 | A software breakpoint (`int3`). Only reported by [DbgGetBreakpoints](api/DbgGetBreakpoints.md) |
| `DBG_BP_HW_EXEC` | 1 | Hardware, stops before the instruction at the address runs |
| `DBG_BP_HW_WRITE` | 2 | Hardware, stops after a write to the address |
| `DBG_BP_HW_ACCESS` | 3 | Hardware, stops after a read or a write |

## Limits and sizes

| Constant | Value | Meaning |
|---|---|---|
| `DBG_API_VERSION` | `00010005h` | Current API version, 1.5 (high word major, low word minor) |
| `DBG_MAX_THREADS` | 64 | Threads tracked per session |
| `DBG_MAX_HW_BREAKPOINTS` | 4 | Hardware breakpoints per session (the debug registers DR0 to DR3) |
| `DBG_BP_MIN_CAP` | 8 | Size of the first allocation of the software breakpoint list. The list doubles when full, so the number of software breakpoints is not limited |
| `DBG_MODULE_MIN_CAP` | 16 | Size of the first allocation of the module list. It doubles when full |
| `DBG_MODULE_NAME_CHARS` | 64 | Characters kept of a module name in [DbgModule](structures.md#dbgmodule) |
| `DBG_PATH_MAX_LENGHT` | 4096 (`0x1000`) | Longest accepted executable path in characters. The constant keeps its original spelling |
| `DBG_DLL_PATH_CHARS` | 1024 | Buffer for the path of a loaded DLL |
| `DBG_DEBUG_STRING_MAX` | 4096 | Bytes read from a target debug string |
| `DBG_POLL_MS` | 50 | Wait timeout of the worker loop in milliseconds, also the command check period |
