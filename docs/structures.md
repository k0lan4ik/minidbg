# Structures

[Back to index](README.md) | [Events](events.md) | [Constants](constants.md)

All fields are 32-bit (`dd`). Offsets are in bytes.

## EventSlot

Passed to the callback set with [DbgSetEventCallback](api/DbgSetEventCallback.md) and released with [DbgFreeEvent](api/DbgFreeEvent.md). Size: 12 bytes.

| Offset | Field | Description |
|---|---|---|
| 0 | `eventType` | One of the `EVENT_TYPE_*` values, see [Events](events.md#event-types) |
| 4 | `eventData` | Pointer to one of the structures below, or `0` |
| 8 | `eventText` | Pointer to a null-terminated UTF-16 string, or `0` |

## EventDataStart

Used by START events. Size: 8 bytes.

| Offset | Field | Description |
|---|---|---|
| 0 | `PID` | Process id |
| 4 | `iDmain` | Id of the main thread |

## EventDataPause

Used by PAUSE events. Size: 12 bytes.

| Offset | Field | Description |
|---|---|---|
| 0 | `PID` | Process id |
| 4 | `reasone` | Stop reason, see [Pause events](events.md#pause-events) |
| 8 | `address` | Instruction pointer of the stopped thread |

## EventDataResume

Used by RESUME events. Size: 4 bytes.

| Offset | Field | Description |
|---|---|---|
| 0 | `metod` | `EVENT_RESUME_CONTINUE` (1) or `EVENT_RESUME_STEP` (2) |

## EventDataExit

Used by EXIT events. Size: 4 bytes.

| Offset | Field | Description |
|---|---|---|
| 0 | `retCode` | Exit code of the process |

## EventDataLog

Used by LOG events. Size: 16 bytes.

| Offset | Field | Description |
|---|---|---|
| 0 | `type` | Log type, see [Log events](events.md#log-events) |
| 4 | `threadId` | Thread that produced the event |
| 8 | `address` | Address, meaning depends on the type |
| 12 | `value` | Value, meaning depends on the type |

## EventDataError

Used by ERROR events. Size: 8 bytes.

| Offset | Field | Description |
|---|---|---|
| 0 | `status` | Error status, see [Error events](events.md#error-events) |
| 4 | `win32Error` | Win32 error code |

## DbgRegisters

Filled by [DbgGetRegisters](api/DbgGetRegisters.md). Size: 64 bytes.

| Offset | Field | Register |
|---|---|---|
| 0 | `rEax` | EAX |
| 4 | `rEcx` | ECX |
| 8 | `rEdx` | EDX |
| 12 | `rEbx` | EBX |
| 16 | `rEsp` | ESP |
| 20 | `rEbp` | EBP |
| 24 | `rEsi` | ESI |
| 28 | `rEdi` | EDI |
| 32 | `rEip` | EIP |
| 36 | `rEflags` | EFLAGS |
| 40 | `rCs` | CS |
| 44 | `rDs` | DS |
| 48 | `rEs` | ES |
| 52 | `rFs` | FS |
| 56 | `rGs` | GS |
| 60 | `rSs` | SS |

These structures are declared in `core.h.asm`. The FASM names keep the original spelling (`iDmain`, `reasone`, `metod`).

## DbgModule

Filled by [DbgFindModule](api/DbgFindModule.md) and [DbgGetModule](api/DbgGetModule.md). Size: 140 bytes.

| Offset | Field | Description |
|---|---|---|
| 0 | `modBase` | Image base |
| 4 | `modSize` | `SizeOfImage` from the PE header, `0` if it could not be read |
| 8 | `modEntry` | Entry point address, `0` if there is none |
| 12 | `modName` | File name without the directory, UTF-16, null-terminated, at most 63 characters |

## DbgFrame

Filled by [DbgGetStackFrames](api/DbgGetStackFrames.md). Size: 12 bytes.

| Offset | Field | Description |
|---|---|---|
| 0 | `frPc` | Instruction address. For frame `0` it is `EIP`, for the others a return address |
| 4 | `frSlot` | Address of the stack slot that holds the return address, `0` for frame `0` |
| 8 | `frBp` | Value of `EBP` in this frame |

## DbgBreakpointInfo

Filled by [DbgGetBreakpoints](api/DbgGetBreakpoints.md). Size: 12 bytes.

| Offset | Field | Description |
|---|---|---|
| 0 | `bpiAddress` | Address of the breakpoint |
| 4 | `bpiKind` | `DBG_BP_SOFTWARE` (0), `DBG_BP_HW_EXEC` (1), `DBG_BP_HW_WRITE` (2) or `DBG_BP_HW_ACCESS` (3) |
| 8 | `bpiSize` | Watched size in bytes: `1` for software and execution breakpoints, `1`, `2` or `4` for data breakpoints |