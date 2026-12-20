format PE GUI 4.0 DLL
entry DllEntryPoint


include 'win32w.inc'
include 'session.h.asm'
include 'core.h.asm'
include 'debug.h.asm'


DBG_API_VERSION = 00010004h


section '.data' data readable writeable

    moduleHandle dd 0


section '.text' code readable executable


proc DllEntryPoint hinstDLL, fdwReason, lpvReserved
    cmp     dword [fdwReason], DLL_PROCESS_ATTACH
    jne     .endProc

    mov     eax, [hinstDLL]
    mov     [moduleHandle], eax

.endProc:
    mov     eax, TRUE
    ret
endp


proc DbgGetApiVersion
    mov     eax, DBG_API_VERSION
    ret
endp


proc DbgCreate uses ebx esi
    xor     ebx, ebx
    invoke  GetProcessHeap
    xchg    esi, eax
    invoke  HeapAlloc, esi, HEAP_ZERO_MEMORY, sizeof.DbgSession
    test    eax, eax
    jz      .exitProc
    mov     ebx, eax
    mov     [ebx + DbgSession.structSize], sizeof.DbgSession
    mov     [ebx + DbgSession.state], DBG_STATE_IDLE

    invoke  CreateEventW, NULL, FALSE, FALSE, NULL
    test    eax, eax
    jz      .exitError
    mov     [ebx + DbgSession.commandEvent], eax
    jmp     .exitProc

.exitError:
    invoke  HeapFree, esi, 0, ebx
    xor     ebx, ebx

.exitProc:
    mov     eax, ebx
    ret
endp


proc DbgDestroy uses ebx, session
    mov     ebx, [session]
    test    ebx, ebx
    jz      .exitProc

    cmp     [ebx + DbgSession.workerThreadHandle], 0
    je      .noWorker
    cmp     [ebx + DbgSession.state], DBG_STATE_ACTIVE
    jne     @F
    mov     ecx, DBG_CMD_STOP
    xchg    ecx, [ebx + DbgSession.command]
    invoke  SetEvent, [ebx + DbgSession.commandEvent]
@@:
    invoke  WaitForSingleObject, [ebx + DbgSession.workerThreadHandle], 5000
    cmp     eax, WAIT_OBJECT_0
    jne     .exitProc
    invoke  CloseHandle, [ebx + DbgSession.workerThreadHandle]
    mov     [ebx + DbgSession.workerThreadHandle], 0
.noWorker:
    stdcall DbgModulesFree, ebx
    stdcall BpListFree, ebx
    invoke  CloseHandle, [ebx + DbgSession.commandEvent]
    invoke  GetProcessHeap
    invoke  HeapFree, eax, NULL, ebx
.exitProc:
    ret
endp


proc DbgStart uses ebx edi esi, session, exePath
    local   procHeap:DWORD

    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .exitProc
    cmp     [ebx + DbgSession.state], DBG_STATE_IDLE
    jne     .exitProc

    cld
    mov     ecx, DBG_PATH_MAX_LENGHT
    mov     edi, [exePath]
    test    edi, edi
    jz      .exitProc
    repne scasw
    jnz     .exitProc
    mov     edi, DBG_PATH_MAX_LENGHT
    sub     edi, ecx
    lea     esi, [edi * 2]

    invoke  GetProcessHeap
    mov     [procHeap], eax
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, esi
    test    eax, eax
    jz      .exitProc

    mov     ecx, edi
    mov     esi, [exePath]
    mov     edi, eax
    rep movsw
    mov     [ebx + DbgSession.exePath], eax

    mov     eax, [ebx + DbgSession.workerThreadHandle]
    test    eax, eax
    jz      @F
    invoke  CloseHandle, eax
    mov     [ebx + DbgSession.workerThreadHandle], 0
@@:
    xor     eax, eax
    mov     [ebx + DbgSession.exitCode], eax
    mov     [ebx + DbgSession.hasExitCode], eax
    mov     [ebx + DbgSession.command], eax
    mov     [ebx + DbgSession.stopped], eax
    mov     [ebx + DbgSession.hasPendingEvent], eax
    mov     [ebx + DbgSession.pauseRequested], eax
    mov     [ebx + DbgSession.stepPending], eax
    mov     [ebx + DbgSession.stepThreadId], eax
    mov     [ebx + DbgSession.threadCount], eax
    mov     [ebx + DbgSession.stepSilent], eax
    mov     [ebx + DbgSession.bpReinsert], eax
    mov     [ebx + DbgSession.bpCount], eax
    mov     [ebx + DbgSession.tempBpAddr], eax
    mov     [ebx + DbgSession.entryBpAddr], eax
    mov     [ebx + DbgSession.moduleCount], eax
    lea     edi, [ebx + DbgSession.hwKind]                  ; hwKind, hwAddr and hwSize follow each other
    mov     ecx, DBG_MAX_HW_BREAKPOINTS * 3
    cld
    rep     stosd
    invoke  ResetEvent, [ebx + DbgSession.commandEvent]

    mov     [ebx + DbgSession.state], DBG_STATE_ACTIVE
    lea     eax, [ebx + DbgSession.workerThreadId]
    invoke  CreateThread, NULL, 0, DbgWorkerThread, ebx, 0, eax
    test    eax, eax
    jz      .errorProc
    mov     [ebx + DbgSession.workerThreadHandle], eax
    mov     eax, TRUE
    jmp     .exitProc

.errorProc:
    invoke  HeapFree, [procHeap], NULL, [ebx + DbgSession.exePath]
    mov     [ebx + DbgSession.exePath], NULL
    mov     [ebx + DbgSession.state], DBG_STATE_IDLE
    xor     eax, eax
.exitProc:
    ret
endp


proc DbgSetEventCallback uses ebx, session, callback, context
    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    mov     [ebx + DbgSession.eventCallback], 0
    mov     eax, [context]
    mov     [ebx + DbgSession.eventContext], eax
    mov     eax, [callback]
    mov     [ebx + DbgSession.eventCallback], eax
    mov     eax, TRUE
.endProc:
    ret
endp


proc DbgFreeEvent uses ebx esi, pEvent
    mov     esi, [pEvent]
    test    esi, esi
    jz      .endProc
    invoke  GetProcessHeap
    mov     ebx, eax
    cmp     [esi + EventSlot.eventData], NULL
    jz      @F
    invoke  HeapFree, ebx, NULL, [esi + EventSlot.eventData]
@@:
    cmp     [esi + EventSlot.eventText], NULL
    jz      @F
    invoke  HeapFree, ebx, NULL, [esi + EventSlot.eventText]
@@:
    invoke  HeapFree, ebx, NULL, esi
.endProc:
    xor     eax, eax
    ret
endp


proc DbgSendCommand uses ebx, session, cmd
    mov     ebx, [session]
    mov     ecx, [cmd]
    xor     eax, eax
    lock cmpxchg [ebx + DbgSession.command], ecx
    jnz     .busy
    invoke  SetEvent, [ebx + DbgSession.commandEvent]
    mov     eax, TRUE
    ret
.busy:
    xor     eax, eax
    ret
endp


proc DbgResume uses ebx, session
    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    cmp     [ebx + DbgSession.stopped], 0
    je      .endProc
    stdcall DbgSendCommand, ebx, DBG_CMD_RESUME
.endProc:
    ret
endp


proc DbgStep uses ebx, session
    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    cmp     [ebx + DbgSession.stopped], 0
    je      .endProc
    stdcall DbgSendCommand, ebx, DBG_CMD_STEP
.endProc:
    ret
endp


proc DbgRunTo uses ebx, session, address
    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    cmp     [ebx + DbgSession.stopped], 0
    je      .endProc
    mov     eax, [address]
    mov     [ebx + DbgSession.commandArg], eax
    stdcall DbgSendCommand, ebx, DBG_CMD_RUNTO
.endProc:
    ret
endp


proc DbgPause uses ebx, session
    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    cmp     [ebx + DbgSession.state], DBG_STATE_ACTIVE
    jne     .endProc
    cmp     [ebx + DbgSession.stopped], 0
    jne     .endProc
    stdcall DbgSendCommand, ebx, DBG_CMD_PAUSE
.endProc:
    ret
endp


proc DbgStop uses ebx, session
    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    cmp     [ebx + DbgSession.state], DBG_STATE_ACTIVE
    jne     .endProc
    mov     ecx, DBG_CMD_STOP
    xchg    ecx, [ebx + DbgSession.command]
    invoke  SetEvent, [ebx + DbgSession.commandEvent]
    mov     eax, TRUE
.endProc:
    ret
endp


proc DbgGetRegisters uses ebx esi edi, session, pRegs
    local   ctx:DBG_CONTEXT

    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    cmp     [ebx + DbgSession.stopped], 0
    je      .endProc
    mov     edi, [pRegs]
    test    edi, edi
    jz      .endProc

    stdcall ThreadFind, ebx, [ebx + DbgSession.stoppedThreadId]
    test    eax, eax
    jz      .fail
    mov     esi, eax

    mov     [ctx.ContextFlags], DBG_CONTEXT_FULL
    lea     ecx, [ctx]
    invoke  GetThreadContext, esi, ecx
    test    eax, eax
    jz      .fail

    mov     eax, [ctx.Eax]
    mov     [edi + DbgRegisters.rEax], eax
    mov     eax, [ctx.Ecx]
    mov     [edi + DbgRegisters.rEcx], eax
    mov     eax, [ctx.Edx]
    mov     [edi + DbgRegisters.rEdx], eax
    mov     eax, [ctx.Ebx]
    mov     [edi + DbgRegisters.rEbx], eax
    mov     eax, [ctx.Esp]
    mov     [edi + DbgRegisters.rEsp], eax
    mov     eax, [ctx.Ebp]
    mov     [edi + DbgRegisters.rEbp], eax
    mov     eax, [ctx.Esi]
    mov     [edi + DbgRegisters.rEsi], eax
    mov     eax, [ctx.Edi]
    mov     [edi + DbgRegisters.rEdi], eax
    mov     eax, [ctx.Eip]
    mov     [edi + DbgRegisters.rEip], eax
    mov     eax, [ctx.EFlags]
    mov     [edi + DbgRegisters.rEflags], eax
    mov     eax, [ctx.SegCs]
    mov     [edi + DbgRegisters.rCs], eax
    mov     eax, [ctx.SegDs]
    mov     [edi + DbgRegisters.rDs], eax
    mov     eax, [ctx.SegEs]
    mov     [edi + DbgRegisters.rEs], eax
    mov     eax, [ctx.SegFs]
    mov     [edi + DbgRegisters.rFs], eax
    mov     eax, [ctx.SegGs]
    mov     [edi + DbgRegisters.rGs], eax
    mov     eax, [ctx.SegSs]
    mov     [edi + DbgRegisters.rSs], eax

    mov     eax, TRUE
    jmp     .endProc

.fail:
    xor     eax, eax
.endProc:
    ret
endp


proc DbgReadMemory uses ebx, session, readAddress, pBuffer, byteCount
    local   bytesRead:DWORD

    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    cmp     [ebx + DbgSession.stopped], 0
    je      .endProc

    mov     [bytesRead], 0
    lea     ecx, [bytesRead]
    invoke  ReadProcessMemory, [ebx + DbgSession.processHandle], \
            [readAddress], [pBuffer], [byteCount], ecx
    stdcall BpMaskBuffer, ebx, [readAddress], [pBuffer], [bytesRead]
    mov     eax, [bytesRead]
.endProc:
    ret
endp


; Sets or removes a software breakpoint (int3) at the address.
proc DbgToggleBreakpoint uses ebx esi, session, bpAddress
    local   orig:DWORD
    local   bytesRead:DWORD

    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    cmp     [ebx + DbgSession.stopped], 0
    je      .endProc

    stdcall BpFind, ebx, [bpAddress]
    cmp     eax, -1
    je      .add

    mov     esi, eax
    mov     ecx, [ebx + DbgSession.bps]
    stdcall BpWriteByte, ebx, [bpAddress], [ecx + esi * 8 + 4]
    stdcall BpListRemove, ebx, esi
    mov     eax, TRUE
    jmp     .endProc

.add:
    mov     [orig], 0
    mov     [bytesRead], 0
    lea     ecx, [bytesRead]
    lea     edx, [orig]
    invoke  ReadProcessMemory, [ebx + DbgSession.processHandle], [bpAddress], \
            edx, 1, ecx
    test    eax, eax
    jz      .fail
    cmp     [bytesRead], 1
    jne     .fail

    stdcall BpListAdd, ebx, [bpAddress], [orig]
    test    eax, eax
    jz      .fail
    stdcall BpWriteInt3, ebx, [bpAddress]
    test    eax, eax
    jnz     .added
    mov     eax, [ebx + DbgSession.bpCount]
    dec     eax
    stdcall BpListRemove, ebx, eax                  ; 0xCC could not be written
    jmp     .fail
.added:
    mov     eax, TRUE
    jmp     .endProc

.fail:
    xor     eax, eax
.endProc:
    ret
endp

proc DbgGetBaseAddress uses ebx, session
    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    mov     eax, [ebx + DbgSession.baseAddress]
.endProc:
    ret
endp


; TRUE if a software breakpoint or a hardware execution breakpoint is set at the address.
proc DbgIsBreakpoint uses ebx, session, address
    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    stdcall BpFind, ebx, [address]
    cmp     eax, -1
    jne     .yes
    xor     ecx, ecx
.hardware:
    cmp     ecx, DBG_MAX_HW_BREAKPOINTS
    jae     .no
    cmp     [ebx + DbgSession.hwKind + ecx * 4], DBG_BP_HW_EXEC
    jne     .next
    mov     eax, [ebx + DbgSession.hwAddr + ecx * 4]
    cmp     eax, [address]
    je      .yes
.next:
    inc     ecx
    jmp     .hardware
.yes:
    mov     eax, TRUE
    jmp     .endProc
.no:
    xor     eax, eax
.endProc:
    ret
endp


include 'worker.c.asm'
include 'modules.c.asm'
include 'frames.c.asm'
include 'edit.c.asm'
include 'breakpoints.c.asm'


section '.edata' export data readable

    export 'miniDbgCore.dll', \
        DbgGetApiVersion, 'DbgGetApiVersion', \
        DbgCreate, 'DbgCreate', \
        DbgDestroy, 'DbgDestroy', \
        DbgStart, 'DbgStart', \
        DbgSetEventCallback, 'DbgSetEventCallback', \
        DbgFreeEvent, 'DbgFreeEvent', \
        DbgSetOptions, 'DbgSetOptions', \
        DbgResume, 'DbgResume', \
        DbgStep, 'DbgStep', \
        DbgPause, 'DbgPause', \
        DbgStop, 'DbgStop', \
        DbgGetRegisters, 'DbgGetRegisters', \
        DbgSetRegisters, 'DbgSetRegisters', \
        DbgReadMemory, 'DbgReadMemory', \
        DbgWriteMemory, 'DbgWriteMemory', \
        DbgRunTo, 'DbgRunTo', \
        DbgToggleBreakpoint, 'DbgToggleBreakpoint', \
        DbgIsBreakpoint, 'DbgIsBreakpoint', \
        DbgGetBreakpointCount, 'DbgGetBreakpointCount', \
        DbgGetBreakpoints, 'DbgGetBreakpoints', \
        DbgSetHwBreakpoint, 'DbgSetHwBreakpoint', \
        DbgRemoveHwBreakpoint, 'DbgRemoveHwBreakpoint', \
        DbgGetBaseAddress, 'DbgGetBaseAddress', \
        DbgFindModule, 'DbgFindModule', \
        DbgGetModuleCount, 'DbgGetModuleCount', \
        DbgGetModule, 'DbgGetModule', \
        DbgGetStackFrames, 'DbgGetStackFrames'


section '.idata' data import readable writeable

library kernel32, 'kernel32.dll'
include 'api/KERNEL32.INC'


section '.reloc' fixups data readable discardable