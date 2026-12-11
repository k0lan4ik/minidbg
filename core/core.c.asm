format PE GUI 4.0 DLL
entry DllEntryPoint


include 'win32w.inc'
include 'session.h.asm'
include 'core.h.asm'
include 'debug.h.asm'


DBG_API_VERSION = 00000001h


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

    invoke  HeapAlloc, esi, HEAP_ZERO_MEMORY, sizeof.EventSlot * DBG_EVENT_QUEUE_CAPACITY
    test    eax, eax
    jz      .exitError
    mov     [ebx + DbgSession.eventSlots], eax
    mov     [ebx + DbgSession.eventCapacity], DBG_EVENT_QUEUE_CAPACITY

    invoke  HeapAlloc, esi, HEAP_ZERO_MEMORY, sizeof.EventSlot
    test    eax, eax
    jz      .exitError
    mov     [ebx + DbgSession.eventLastPoll], eax

    invoke  CreateMutexW, NULL, FALSE, NULL
    test    eax, eax
    jz      .exitError
    mov     [ebx + DbgSession.eventMutex], eax

    invoke  CreateEventW, NULL, FALSE, FALSE, NULL
    test    eax, eax
    jz      .exitError
    mov     [ebx + DbgSession.commandEvent], eax
    jmp     .exitProc

.exitError:
    mov     eax, [ebx + DbgSession.eventMutex]
    test    eax, eax
    jz      @F
    invoke  CloseHandle, eax
@@:
    cmp     [ebx + DbgSession.eventLastPoll], 0
    je      @F
    invoke  HeapFree, esi, 0, [ebx + DbgSession.eventLastPoll]
@@:
    cmp     [ebx + DbgSession.eventSlots], 0
    je      @F
    invoke  HeapFree, esi, 0, [ebx + DbgSession.eventSlots]
@@:
    invoke  HeapFree, esi, 0, ebx
    xor     ebx, ebx

.exitProc:
    mov     eax, ebx
    ret
endp


proc DbgDestroy uses ebx edi, session
    local   procHeap:DWORD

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

    invoke  WaitForSingleObject, [ebx + DbgSession.eventMutex], INFINITE
    invoke  GetProcessHeap
    mov     [procHeap], eax

    cmp     [ebx + DbgSession.eventLastPoll], NULL
    jz      .noLast
    mov     edi, [ebx + DbgSession.eventLastPoll]
    cmp     [edi + EventSlot.eventData], NULL
    jz      @F
    invoke  HeapFree, [procHeap], NULL, [edi + EventSlot.eventData]
@@:
    cmp     [edi + EventSlot.eventText], NULL
    jz      @F
    invoke  HeapFree, [procHeap], NULL, [edi + EventSlot.eventText]
@@:
    invoke  HeapFree, [procHeap], NULL, [ebx + DbgSession.eventLastPoll]
.noLast:

    cmp     [ebx + DbgSession.eventSlots], NULL
    jz      .skipFree
    mov     ecx, [ebx + DbgSession.eventCount]
.startFree:
    jecxz   .endFree
    push    ecx

    mov     eax, [ebx + DbgSession.eventHead]
    push    eax

    inc     eax

    xor     edx, edx
    mov     ecx, [ebx + DbgSession.eventCapacity]
    div     ecx
    mov     [ebx + DbgSession.eventHead], edx

    dec     [ebx + DbgSession.eventCount]

    pop     eax
    mov     ecx, sizeof.EventSlot
    mul     ecx

    mov     edx, [ebx + DbgSession.eventSlots]
    lea     edi, [edx + eax]

    cmp     [edi + EventSlot.eventData], NULL
    jz      @F
    invoke  HeapFree, [procHeap], NULL, [edi + EventSlot.eventData]
@@:
    cmp     [edi + EventSlot.eventText], NULL
    jz      @F
    invoke  HeapFree, [procHeap], NULL, [edi + EventSlot.eventText]
@@:
    pop     ecx
    dec     ecx
    jmp     .startFree
.endFree:
    invoke  HeapFree, [procHeap], NULL, [ebx + DbgSession.eventSlots]
.skipFree:
    invoke  ReleaseMutex, [ebx + DbgSession.eventMutex]
    invoke  CloseHandle, [ebx + DbgSession.eventMutex]
    invoke  CloseHandle, [ebx + DbgSession.commandEvent]

    invoke  HeapFree, [procHeap], NULL, ebx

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


proc DbgPollEvent uses ebx esi edi, session
    local   procHeap:DWORD

    xor     edi, edi
    mov     ebx, [session]
    test    ebx, ebx
    jz      .exitProc
    invoke  WaitForSingleObject, [ebx + DbgSession.eventMutex], INFINITE
    cmp     eax, WAIT_OBJECT_0
    jne     .exitProc
    cmp     [ebx + DbgSession.eventCount], 0
    jz      .release

    mov     eax, [ebx + DbgSession.eventHead]
    push    eax

    inc     eax

    xor     edx, edx
    mov     ecx, [ebx + DbgSession.eventCapacity]
    div     ecx
    mov     [ebx + DbgSession.eventHead], edx

    dec     [ebx + DbgSession.eventCount]

    pop     eax
    mov     ecx, sizeof.EventSlot
    mul     ecx

    mov     edx, [ebx + DbgSession.eventSlots]
    lea     esi, [edx + eax]

    invoke  GetProcessHeap
    mov     [procHeap], eax
    mov     edi, [ebx + DbgSession.eventLastPoll]
    cmp     [edi + EventSlot.eventData], NULL
    jz      @F
    invoke  HeapFree, [procHeap], NULL, [edi + EventSlot.eventData]
@@:
    cmp     [edi + EventSlot.eventText], NULL
    jz      @F
    invoke  HeapFree, [procHeap], NULL, [edi + EventSlot.eventText]
@@:
    mov     ecx, sizeof.EventSlot
    rep     movsb
    sub     edi, sizeof.EventSlot

.release:
    invoke  ReleaseMutex, [ebx + DbgSession.eventMutex]
.exitProc:
    mov     eax, edi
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


proc DbgToggleBreakpoint uses ebx esi edi, session, bpAddress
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
    lea     edi, [ebx + DbgSession.bps + esi * 8]
    stdcall BpWriteByte, ebx, [bpAddress], [edi + 4]
    dec     [ebx + DbgSession.bpCount]
    mov     ecx, [ebx + DbgSession.bpCount]
    lea     edx, [ebx + DbgSession.bps + ecx * 8]
    mov     eax, [edx]
    mov     [edi], eax
    mov     eax, [edx + 4]
    mov     [edi + 4], eax
    mov     eax, TRUE
    jmp     .endProc

.add:
    cmp     [ebx + DbgSession.bpCount], DBG_MAX_BREAKPOINTS
    jae     .fail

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

    stdcall BpWriteInt3, ebx, [bpAddress]
    test    eax, eax
    jz      .fail

    mov     ecx, [ebx + DbgSession.bpCount]
    lea     edx, [ebx + DbgSession.bps + ecx * 8]
    mov     eax, [bpAddress]
    mov     [edx], eax
    mov     eax, [orig]
    mov     [edx + 4], eax
    inc     [ebx + DbgSession.bpCount]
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

proc DbgIsBreakpoint uses ebx, session, address
    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    stdcall BpFind, ebx, [address]
    cmp     eax, -1
    setne   al
    movzx   eax, al
.endProc:
    ret
endp


include 'worker.c.asm'


section '.edata' export data readable

    export 'miniDbgCore.dll', \
        DbgGetApiVersion, 'DbgGetApiVersion', \
        DbgCreate, 'DbgCreate', \
        DbgDestroy, 'DbgDestroy', \
        DbgStart, 'DbgStart', \
        DbgPollEvent, 'DbgPollEvent', \
        DbgResume, 'DbgResume', \
        DbgStep, 'DbgStep', \
        DbgPause, 'DbgPause', \
        DbgStop, 'DbgStop', \
        DbgGetRegisters, 'DbgGetRegisters', \
        DbgToggleBreakpoint, 'DbgToggleBreakpoint', \
        DbgIsBreakpoint, 'DbgIsBreakpoint', \
        DbgRunTo, 'DbgRunTo', \
        DbgReadMemory, 'DbgReadMemory', \
        DbgGetBaseAddress, 'DbgGetBaseAddress'


section '.idata' data import readable writeable

library kernel32, 'kernel32.dll'
include 'api/KERNEL32.INC'


section '.reloc' fixups data readable discardable