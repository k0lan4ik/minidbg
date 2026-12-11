proc DbgAddEvent uses ebx edi esi, type, string, info, session
    push    0
    mov     ebx, [session]
    test    ebx, ebx
    jz      .free
    invoke  WaitForSingleObject, [ebx + DbgSession.eventMutex], INFINITE
    cmp     eax, WAIT_OBJECT_0
    jne     .free
    mov     eax, [ebx + DbgSession.eventCapacity]
    cmp     eax, [ebx + DbgSession.eventCount]
    ja      .ok
    shl     eax, 1
    mov     edx, sizeof.EventSlot
    mul     edx
    push    eax
    invoke  GetProcessHeap
    pop     ecx
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, ecx
    test    eax, eax
    jz      .freeMutex
    mov     edi, eax
    push    edi

    mov     ecx, [ebx + DbgSession.eventCount]
.startMov:
    jecxz   .endMov
    push    ecx

    mov     eax, [ebx + DbgSession.eventHead]
    push    eax

    inc     eax

    xor     edx, edx
    mov     ecx, [ebx + DbgSession.eventCapacity]
    div     ecx
    mov     [ebx + DbgSession.eventHead], edx

    pop     eax
    mov     ecx, sizeof.EventSlot
    mul     ecx

    mov     edx, [ebx + DbgSession.eventSlots]
    lea     esi, [edx + eax]

    mov     ecx, sizeof.EventSlot
    rep     movsb

    pop     ecx
    dec     ecx
    jmp     .startMov
.endMov:
    shl     [ebx + DbgSession.eventCapacity], 1
    invoke  GetProcessHeap
    invoke  HeapFree, eax, NULL, [ebx + DbgSession.eventSlots]
    pop     edi
    mov     [ebx + DbgSession.eventSlots], edi
    mov     [ebx + DbgSession.eventHead], 0
    mov     eax, [ebx + DbgSession.eventCount]
    mov     [ebx + DbgSession.eventTail], eax
.ok:
    inc     [ebx + DbgSession.eventCount]
    mov     eax, [ebx + DbgSession.eventTail]
    push    eax

    inc     eax

    xor     edx, edx
    mov     ecx, [ebx + DbgSession.eventCapacity]
    div     ecx
    mov     [ebx + DbgSession.eventTail], edx

    pop     eax
    mov     ecx, sizeof.EventSlot
    mul     ecx

    mov     edx, [ebx + DbgSession.eventSlots]
    lea     eax, [edx + eax]
    mov     ecx, [type]
    mov     [eax + EventSlot.eventType], ecx
    mov     ecx, [info]
    mov     [eax + EventSlot.eventData], ecx
    mov     ecx, [string]
    mov     [eax + EventSlot.eventText], ecx
    mov     dword[esp], TRUE

    invoke  ReleaseMutex, [ebx + DbgSession.eventMutex]
.endProc:
    pop     eax
    ret

.freeMutex:
    invoke  ReleaseMutex, [ebx + DbgSession.eventMutex]
.free:
    invoke  GetProcessHeap
    mov     esi, eax
    cmp     [string], 0
    je      @F
    invoke  HeapFree, esi, 0, [string]
@@:
    cmp     [info], 0
    je      .endProc
    invoke  HeapFree, esi, 0, [info]
    jmp     .endProc
endp


proc StringCopy uses esi edi, source, isUnicode
    cmp     [isUnicode], 0
    jnz     .copy
    mov     esi, [source]
    invoke  MultiByteToWideChar, CP_ACP, 0, esi, -1, NULL, 0
    test    eax, eax
    jz      .endProc
    xchg    eax, edi
    shl     edi, 2
    invoke  GetProcessHeap
    invoke  HeapAlloc, eax, 0, edi
    test    eax, eax
    jz      .endProc
    xchg    eax, edi
    shr     eax, 1
    invoke  MultiByteToWideChar, CP_ACP, 0, esi, -1, edi, eax
    test    eax, eax
    mov     eax, edi
    jnz     .endProc
    invoke  GetProcessHeap
    invoke  HeapFree, eax, 0, edi
    xor     eax, eax
    jmp     .endProc
.copy:
    mov     ecx, 0x1000
    mov     edx, ecx
    xor     eax, eax
    mov     edi, [source]
    cld
    repne   scasw
    jnz     .endProc
    sub     edx, ecx
    test    edx, edx
    jz      .endProc
    push    edx
    shl     edx, 1
    invoke  GetProcessHeap
    invoke  HeapAlloc, eax, 0, edx
    pop     ecx
    test    eax, eax
    jz      .endProc
    push    eax
    xchg    edi, eax
    mov     esi, [source]

    rep     movsw

    pop     eax

.endProc:
    ret
endp


proc ThreadAdd uses ebx esi, session, threadId, hThread
    mov     ebx, [session]
    mov     ecx, [ebx + DbgSession.threadCount]
    cmp     ecx, DBG_MAX_THREADS
    jae     .full
    lea     esi, [ebx + DbgSession.threads + ecx * 8]
    mov     eax, [threadId]
    mov     [esi], eax
    mov     eax, [hThread]
    mov     [esi + 4], eax
    inc     [ebx + DbgSession.threadCount]
    mov     eax, TRUE
    ret
.full:
    xor     eax, eax
    ret
endp


proc ThreadRemove uses ebx esi edi, session, threadId
    mov     ebx, [session]
    mov     ecx, [ebx + DbgSession.threadCount]
    lea     esi, [ebx + DbgSession.threads]
    mov     edx, [threadId]
.find:
    test    ecx, ecx
    jz      .notFound
    cmp     [esi], edx
    je      .found
    add     esi, 8
    dec     ecx
    jmp     .find
.found:
    dec     [ebx + DbgSession.threadCount]
    mov     eax, [ebx + DbgSession.threadCount]
    lea     edi, [ebx + DbgSession.threads + eax * 8]
    mov     eax, [edi]
    mov     [esi], eax
    mov     eax, [edi + 4]
    mov     [esi + 4], eax
    mov     eax, TRUE
    ret
.notFound:
    xor     eax, eax
    ret
endp


proc ThreadFind uses ebx esi, session, threadId
    mov     ebx, [session]
    mov     ecx, [ebx + DbgSession.threadCount]
    lea     esi, [ebx + DbgSession.threads]
    mov     edx, [threadId]
.find:
    test    ecx, ecx
    jz      .notFound
    cmp     [esi], edx
    je      .found
    add     esi, 8
    dec     ecx
    jmp     .find
.found:
    mov     eax, [esi + 4]
    ret
.notFound:
    xor     eax, eax
    ret
endp


proc ThreadSetTrap uses ebx, session, threadId
    local ctx:DBG_CONTEXT

    stdcall ThreadFind, [session], [threadId]
    test    eax, eax
    jnz     @F
    invoke  SetLastError, DBG_ERROR_INVALID_HANDLE
    xor     eax, eax
    ret
@@:
    mov     ebx, eax
    mov     [ctx.ContextFlags], DBG_CONTEXT_CONTROL
    lea     ecx, [ctx]
    invoke  GetThreadContext, ebx, ecx
    test    eax, eax
    jz      .fail

    or      [ctx.EFlags], TRAP_FLAG
    lea     ecx, [ctx]
    invoke  SetThreadContext, ebx, ecx
    test    eax, eax
    jz      .fail

    mov     eax, TRUE
    ret
.fail:
    xor     eax, eax
    ret
endp


proc DbgGetStopEip uses ebx esi, session
    local ctx:DBG_CONTEXT

    mov     ebx, [session]
    stdcall ThreadFind, ebx, [ebx + DbgSession.stoppedThreadId]
    test    eax, eax
    jz      .none
    mov     esi, eax

    mov     [ctx.ContextFlags], DBG_CONTEXT_CONTROL
    lea     ecx, [ctx]
    invoke  GetThreadContext, esi, ecx
    test    eax, eax
    jz      .none

    test    [ctx.EFlags], TRAP_FLAG
    jz      @F
    and     [ctx.EFlags], not TRAP_FLAG
    lea     ecx, [ctx]
    invoke  SetThreadContext, esi, ecx
@@:
    mov     eax, [ctx.Eip]
    ret
.none:
    xor     eax, eax
    ret
endp


proc ExeptionDebugHandler uses ebx esi edi, session, pEvent
    mov     ebx, [session]
    mov     edi, [pEvent]
    mov     esi, DBG_EXCEPTION_NOT_HANDLED

    mov     eax, [edi + DEBUG_EVENT.uException + \
                  EXCEPTION_DEBUG_INFO.ExceptionRecord + EXCEPTION_RECORD.ExceptionCode]
    cmp     eax, EXCEPTION_BREAKPOINT
    je      .isBreakpoint
    cmp     eax, STATUS_WX86_BREAKPOINT
    je      .isBreakpoint
    cmp     eax, EXCEPTION_SINGLE_STEP
    je      .isSingleStep
    jmp     .log

.isBreakpoint:
    mov     esi, DBG_CONTINUE
    cmp     [ebx + DbgSession.stopReason], DBG_STOP_REASON_NONE
    jne     .notInitial
    mov     [ebx + DbgSession.stopReason], DBG_STOP_REASON_INITIAL_BREAKPOINT
    mov     eax, [edi + DEBUG_EVENT.dwThreadId]
    jmp     .stopHere

.notInitial:
    mov     edx, [edi + DEBUG_EVENT.uException + \
                  EXCEPTION_DEBUG_INFO.ExceptionRecord + EXCEPTION_RECORD.ExceptionAddress]
    mov     eax, [ebx + DbgSession.tempBpAddr]
    test    eax, eax
    jz      .checkUser
    cmp     edx, eax
    jne     .checkUser
    stdcall BpClearTemp, ebx
    mov     edx, [edi + DEBUG_EVENT.uException + \
                  EXCEPTION_DEBUG_INFO.ExceptionRecord + EXCEPTION_RECORD.ExceptionAddress]
    stdcall ThreadSetEip, ebx, [edi + DEBUG_EVENT.dwThreadId], edx
    mov     [ebx + DbgSession.stopReason], DBG_STOP_REASON_TEMP
    mov     eax, [edi + DEBUG_EVENT.dwThreadId]
    jmp     .stopHere

.checkUser:
    mov     edx, [edi + DEBUG_EVENT.uException + \
                  EXCEPTION_DEBUG_INFO.ExceptionRecord + EXCEPTION_RECORD.ExceptionAddress]
    stdcall BpFind, ebx, edx
    cmp     eax, -1
    je      .notListed
    mov     edx, [edi + DEBUG_EVENT.uException + \
                  EXCEPTION_DEBUG_INFO.ExceptionRecord + EXCEPTION_RECORD.ExceptionAddress]
    stdcall ThreadSetEip, ebx, [edi + DEBUG_EVENT.dwThreadId], edx
    mov     [ebx + DbgSession.stopReason], DBG_STOP_REASON_BREAKPOINT
    mov     eax, [edi + DEBUG_EVENT.dwThreadId]
    jmp     .stopHere

.notListed:
    cmp     [ebx + DbgSession.pauseRequested], 0
    je      .log
    mov     [ebx + DbgSession.pauseRequested], 0
    mov     [ebx + DbgSession.stopReason], DBG_STOP_REASON_MANUAL
    mov     eax, [ebx + DbgSession.mainThreadId]
    jmp     .stopHere

.isSingleStep:
    cmp     [ebx + DbgSession.stepPending], 0
    je      .log
    mov     eax, [edi + DEBUG_EVENT.dwThreadId]
    cmp     eax, [ebx + DbgSession.stepThreadId]
    jne     .log
    mov     [ebx + DbgSession.stepPending], 0
    mov     esi, DBG_CONTINUE

    cmp     [ebx + DbgSession.bpReinsert], 0
    je      @F
    stdcall BpWriteInt3, ebx, [ebx + DbgSession.bpReinsert]
    mov     [ebx + DbgSession.bpReinsert], 0
@@:
    cmp     [ebx + DbgSession.stepSilent], 0
    je      .stepStop
    mov     [ebx + DbgSession.stepSilent], 0
    stdcall ThreadClearTrap, ebx, [edi + DEBUG_EVENT.dwThreadId]
    jmp     .endProc

.stepStop:
    mov     [ebx + DbgSession.stopReason], DBG_STOP_REASON_STEP
    mov     eax, [edi + DEBUG_EVENT.dwThreadId]

.stopHere:
    mov     [ebx + DbgSession.stoppedThreadId], eax
    mov     [ebx + DbgSession.hasPendingEvent], TRUE
    jmp     .endProc

.log:
    invoke  GetProcessHeap
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, sizeof.EventDataLog
    test    eax, eax
    jz      .endProc

    mov     [eax + EventDataLog.type], EVENT_LOG_TYPE_EXCEPTION
    mov     edx, [edi + DEBUG_EVENT.dwThreadId]
    mov     [eax + EventDataLog.threadId], edx
    mov     edx, [edi + DEBUG_EVENT.uException + \
                  EXCEPTION_DEBUG_INFO.ExceptionRecord + EXCEPTION_RECORD.ExceptionAddress]
    mov     [eax + EventDataLog.address], edx
    mov     edx, [edi + DEBUG_EVENT.uException + \
                  EXCEPTION_DEBUG_INFO.ExceptionRecord + EXCEPTION_RECORD.ExceptionCode]
    mov     [eax + EventDataLog.value], edx

    stdcall DbgAddEvent, EVENT_TYPE_LOG, NULL, eax, ebx

.endProc:
    mov     eax, esi
    ret
endp


proc CreateThreadDebugHandler uses ebx, session, pEvent
    mov     ebx, [session]

    mov     edx, [pEvent]
    stdcall ThreadAdd, ebx, [edx + DEBUG_EVENT.dwThreadId], \
            [edx + DEBUG_EVENT.uCreateThread + CREATE_THREAD_DEBUG_INFO.hThread]

    invoke  GetProcessHeap
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, sizeof.EventDataLog
    test    eax, eax
    jz      .endProc

    mov     edx, [pEvent]
    mov     [eax + EventDataLog.type], EVENT_LOG_TYPE_CREATE_THREAD

    mov     ecx, [edx + DEBUG_EVENT.dwThreadId]
    mov     [eax + EventDataLog.threadId], ecx

    mov     ecx, [edx + DEBUG_EVENT.uCreateThread + CREATE_THREAD_DEBUG_INFO.lpStartAddress]
    mov     [eax + EventDataLog.address], ecx

    stdcall DbgAddEvent, EVENT_TYPE_LOG, NULL, eax, ebx

.endProc:
    mov     eax, DBG_CONTINUE
    ret
endp


proc CreateProcessDebugHandler uses ebx edi esi, session, pEvent
    mov     ebx, [session]
    mov     edi, [pEvent]
    cmp     [edi + DEBUG_EVENT.uCreateProcessInfo + CREATE_PROCESS_DEBUG_INFO.hFile], 0
    jz      @F
    invoke  CloseHandle, [edi + DEBUG_EVENT.uCreateProcessInfo + CREATE_PROCESS_DEBUG_INFO.hFile]
@@:
    mov     eax, [edi + DEBUG_EVENT.uCreateProcessInfo + CREATE_PROCESS_DEBUG_INFO.lpBaseOfImage]
    mov     [ebx + DbgSession.baseAddress], eax

    invoke  GetProcessHeap
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, sizeof.EventDataStart
    test    eax, eax
    jz      .endProc

    xchg    eax, esi
    mov     eax, [ebx + DbgSession.processId]
    mov     [esi + EventDataStart.PID], eax
    mov     eax, [ebx + DbgSession.mainThreadId]
    mov     [esi + EventDataStart.iDmain], eax

    stdcall StringCopy, [ebx + DbgSession.exePath], TRUE

    stdcall DbgAddEvent, EVENT_TYPE_START, eax, esi, ebx

.endProc:
    mov     eax, DBG_CONTINUE
    ret
endp


proc ExitThreadDebugHandler uses ebx, session, pEvent
    mov     ebx, [session]

    mov     edx, [pEvent]
    stdcall ThreadRemove, ebx, [edx + DEBUG_EVENT.dwThreadId]

    invoke  GetProcessHeap
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, sizeof.EventDataLog
    test    eax, eax
    jz      .endProc

    mov     edx, [pEvent]
    mov     [eax + EventDataLog.type], EVENT_LOG_TYPE_EXIT_THREAD

    mov     ecx, [edx + DEBUG_EVENT.dwThreadId]
    mov     [eax + EventDataLog.threadId], ecx

    mov     ecx, [edx + DEBUG_EVENT.uExitThread + EXIT_THREAD_DEBUG_INFO.dwExitCode]
    mov     [eax + EventDataLog.value], ecx

    stdcall DbgAddEvent, EVENT_TYPE_LOG, NULL, eax, ebx

.endProc:
    mov     eax, DBG_CONTINUE
    ret
endp


proc ExitProcessDebugHandler, session, pEvent
    mov     ecx, [pEvent]
    mov     edx, [ecx + DEBUG_EVENT.uExitProcess + EXIT_PROCESS_DEBUG_INFO.dwExitCode]
    mov     ecx, [session]
    mov     [ecx + DbgSession.exitCode], edx
    mov     [ecx + DbgSession.hasExitCode], TRUE

    invoke  GetProcessHeap
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, sizeof.EventDataExit
    test    eax, eax
    jz      .endProc

    mov     edx, [session]
    mov     ecx, [edx + DbgSession.exitCode]
    mov     [eax + EventDataExit.retCode], ecx
    stdcall DbgAddEvent, EVENT_TYPE_EXIT, NULL, eax, [session]

.endProc:
    xor     eax, eax
    ret
endp


proc LoadDllDebugHandler uses ebx esi edi, session, pEvent
    local textPtr:DWORD
    local pathBuf[DBG_DLL_PATH_CHARS]:WORD

    mov     ebx, [session]
    mov     edi, [pEvent]
    mov     [textPtr], 0

    mov     esi, [edi + DEBUG_EVENT.uLoadDll + LOAD_DLL_DEBUG_INFO.hFile]
    test    esi, esi
    jz      .noFile
    cmp     esi, INVALID_HANDLE_VALUE
    je      .noFile

    lea     eax, [pathBuf]
    invoke  GetFinalPathNameByHandleW, esi, eax, DBG_DLL_PATH_CHARS, 0
    test    eax, eax
    jz      .closeFile
    cmp     eax, DBG_DLL_PATH_CHARS
    jae     .closeFile

    lea     edx, [pathBuf]
    cmp     dword [edx], 0x005C005C         ; '\\'
    jne     .copy
    cmp     dword [edx + 4], 0x005C003F     ; '?\'
    jne     .copy
    cmp     dword [edx + 8], 0x004E0055     ; 'UN'
    je      .copy
    add     edx, 8                          ; strip the \\?\ prefix
.copy:
    stdcall StringCopy, edx, TRUE
    mov     [textPtr], eax

.closeFile:
    invoke  CloseHandle, esi
.noFile:

    invoke  GetProcessHeap
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, sizeof.EventDataLog
    test    eax, eax
    jz      .freeText

    mov     esi, eax
    mov     [esi + EventDataLog.type], EVENT_LOG_TYPE_LOAD_DLL
    mov     ecx, [edi + DEBUG_EVENT.dwThreadId]
    mov     [esi + EventDataLog.threadId], ecx
    mov     ecx, [edi + DEBUG_EVENT.uLoadDll + LOAD_DLL_DEBUG_INFO.lpBaseOfDll]
    mov     [esi + EventDataLog.address], ecx

    stdcall DbgAddEvent, EVENT_TYPE_LOG, [textPtr], esi, ebx
    jmp     .endProc

.freeText:
    cmp     [textPtr], 0
    je      .endProc
    invoke  GetProcessHeap
    invoke  HeapFree, eax, 0, [textPtr]

.endProc:
    mov     eax, DBG_CONTINUE
    ret
endp


proc UnloadDllDebugHandler uses ebx, session, pEvent
    mov     ebx, [session]

    invoke  GetProcessHeap
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, sizeof.EventDataLog
    test    eax, eax
    jz      .endProc

    mov     edx, [pEvent]
    mov     [eax + EventDataLog.type], EVENT_LOG_TYPE_UNLOAD_DLL

    mov     ecx, [edx + DEBUG_EVENT.dwThreadId]
    mov     [eax + EventDataLog.threadId], ecx

    mov     ecx, [edx + DEBUG_EVENT.uUnloadDll + UNLOAD_DLL_DEBUG_INFO.lpBaseOfDll]
    mov     [eax + EventDataLog.address], ecx

    stdcall DbgAddEvent, EVENT_TYPE_LOG, NULL, eax, ebx

.endProc:
    mov     eax, DBG_CONTINUE
    ret
endp


proc OutputDebugStringHandler uses ebx esi edi, session, pEvent
    local bytesRead:DWORD
    local textPtr:DWORD
    local buffer[DBG_DEBUG_STRING_MAX + 2]:BYTE

    mov     ebx, [session]
    mov     edi, [pEvent]
    mov     [bytesRead], 0
    mov     [textPtr], 0

    movzx   esi, word [edi + DEBUG_EVENT.uDebugString + OUTPUT_DEBUG_STRING_INFO.nDebugStringLength]
    test    esi, esi
    jz      .endProc
    cmp     esi, DBG_DEBUG_STRING_MAX
    jbe     @F
    mov     esi, DBG_DEBUG_STRING_MAX
@@:
    lea     eax, [bytesRead]
    lea     ecx, [buffer]
    invoke  ReadProcessMemory, [ebx + DbgSession.processHandle], \
        [edi + DEBUG_EVENT.uDebugString + OUTPUT_DEBUG_STRING_INFO.lpDebugStringData], ecx, esi, eax
    test    eax, eax
    jnz     @F
    cmp     [bytesRead], 0
    je      .endProc
@@:
    mov     ecx, [bytesRead]
    lea     edx, [buffer]
    mov     word [edx + ecx], 0

    cmp     word [edi + DEBUG_EVENT.uDebugString + OUTPUT_DEBUG_STRING_INFO.fUnicode], 0
    jne     .unicode
    stdcall StringCopy, edx, FALSE
    jmp     .copied
.unicode:
    stdcall StringCopy, edx, TRUE
.copied:
    mov     [textPtr], eax
    test    eax, eax
    jz      .endProc
    stdcall TrimLineEnd, eax

    invoke  GetProcessHeap
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, sizeof.EventDataLog
    test    eax, eax
    jz      .freeText

    mov     esi, eax
    mov     [esi + EventDataLog.type], EVENT_LOG_TYPE_OUTPUT_DEBUG_STRING
    mov     ecx, [edi + DEBUG_EVENT.dwThreadId]
    mov     [esi + EventDataLog.threadId], ecx

    stdcall DbgAddEvent, EVENT_TYPE_LOG, [textPtr], esi, ebx
    jmp     .endProc

.freeText:
    invoke  GetProcessHeap
    invoke  HeapFree, eax, 0, [textPtr]

.endProc:
    mov     eax, DBG_CONTINUE
    ret
endp


proc TrimLineEnd uses edi, text
    mov     edi, [text]
    test    edi, edi
    jz      .endProc
    xor     eax, eax
    mov     ecx, 0x1000
    cld
    repne   scasw
    jnz     .endProc
    sub     edi, 2
.trim:
    cmp     edi, [text]
    jbe     .endProc
    movzx   eax, word [edi - 2]
    cmp     eax, 0Ah
    je      @F
    cmp     eax, 0Dh
    jne     .endProc
@@:
    sub     edi, 2
    mov     word [edi], 0
    jmp     .trim
.endProc:
    xor     eax, eax
    ret
endp


proc RipHandler uses ebx, session, pEvent
    mov     ebx, [session]

    invoke  GetProcessHeap
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, sizeof.EventDataError
    test    eax, eax
    jz      .endProc

    mov     [eax + EventDataError.status], EVENT_ERROR_STATUS_RIP
    mov     edx, [pEvent]
    mov     ecx, [edx + DEBUG_EVENT.uRipInfo + RIP_INFO.dwError]
    mov     [eax + EventDataError.win32Error], ecx

    stdcall DbgAddEvent, EVENT_TYPE_ERROR, NULL, eax, ebx

.endProc:
    mov     eax, DBG_CONTINUE
    ret
endp


proc DbgPostError uses ebx, session, status, win32Error
    invoke  GetProcessHeap
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, sizeof.EventDataError
    test    eax, eax
    jz      .endProc

    mov     ecx, [status]
    mov     [eax + EventDataError.status], ecx
    mov     ecx, [win32Error]
    mov     [eax + EventDataError.win32Error], ecx

    stdcall DbgAddEvent, EVENT_TYPE_ERROR, NULL, eax, [session]
.endProc:
    ret
endp


proc BpClearTemp uses ebx, session
    mov     ebx, [session]
    mov     eax, [ebx + DbgSession.tempBpAddr]
    test    eax, eax
    jz      .endProc
    stdcall BpWriteByte, ebx, eax, [ebx + DbgSession.tempBpOrig]
    mov     [ebx + DbgSession.tempBpAddr], 0
.endProc:
    xor     eax, eax
    ret
endp


; Skips the temporary breakpoint when a user breakpoint already sits at the address.
proc BpSetTemp uses ebx, session, address
    local   orig:DWORD
    local   bytesRead:DWORD

    mov     ebx, [session]
    stdcall BpClearTemp, ebx

    mov     eax, [address]
    test    eax, eax
    jz      .endProc
    stdcall BpFind, ebx, eax
    cmp     eax, -1
    jne     .endProc

    mov     [orig], 0
    mov     [bytesRead], 0
    lea     ecx, [bytesRead]
    lea     edx, [orig]
    invoke  ReadProcessMemory, [ebx + DbgSession.processHandle], [address], \
            edx, 1, ecx
    test    eax, eax
    jz      .endProc
    cmp     [bytesRead], 1
    jne     .endProc

    stdcall BpWriteInt3, ebx, [address]
    test    eax, eax
    jz      .endProc

    mov     eax, [address]
    mov     [ebx + DbgSession.tempBpAddr], eax
    mov     eax, [orig]
    mov     [ebx + DbgSession.tempBpOrig], eax
.endProc:
    xor     eax, eax
    ret
endp


proc BpFind uses ebx esi, session, address
    mov     ebx, [session]
    mov     ecx, [ebx + DbgSession.bpCount]
    lea     esi, [ebx + DbgSession.bps]
    mov     edx, [address]
    xor     eax, eax
.loop:
    cmp     eax, ecx
    jae     .none
    cmp     [esi + eax * 8], edx
    je      .found
    inc     eax
    jmp     .loop
.found:
    ret
.none:
    mov     eax, -1
    ret
endp


proc BpWriteByte uses ebx, session, address, value
    local   patch:DWORD
    local   bytesWritten:DWORD

    mov     ebx, [session]
    mov     eax, [value]
    mov     [patch], eax
    mov     [bytesWritten], 0
    lea     ecx, [bytesWritten]
    lea     edx, [patch]
    invoke  WriteProcessMemory, [ebx + DbgSession.processHandle], [address], \
            edx, 1, ecx
    test    eax, eax
    jz      .fail
    invoke  FlushInstructionCache, [ebx + DbgSession.processHandle], [address], 1
    mov     eax, TRUE
    ret
.fail:
    xor     eax, eax
    ret
endp


proc BpWriteInt3 uses ebx, session, address
    stdcall BpWriteByte, [session], [address], 0xCC
    ret
endp


proc BpMaskBuffer uses ebx esi edi, session, baseAddr, pBuf, count
    mov     ebx, [session]
    mov     ecx, [ebx + DbgSession.bpCount]
    lea     esi, [ebx + DbgSession.bps]
.loop:
    test    ecx, ecx
    jz      .endProc
    mov     eax, [esi]
    sub     eax, [baseAddr]
    cmp     eax, [count]
    jae     .next
    mov     edx, [esi + 4]
    mov     edi, [pBuf]
    mov     [edi + eax], dl
.next:
    add     esi, 8
    dec     ecx
    jmp     .loop
.endProc:
    xor     eax, eax
    ret
endp


proc ThreadSetEip uses esi, session, threadId, newEip
    local   ctx:DBG_CONTEXT

    stdcall ThreadFind, [session], [threadId]
    test    eax, eax
    jz      .fail
    mov     esi, eax

    mov     [ctx.ContextFlags], DBG_CONTEXT_CONTROL
    lea     ecx, [ctx]
    invoke  GetThreadContext, esi, ecx
    test    eax, eax
    jz      .fail

    mov     eax, [newEip]
    mov     [ctx.Eip], eax
    lea     ecx, [ctx]
    invoke  SetThreadContext, esi, ecx
    ret
.fail:
    xor     eax, eax
    ret
endp


proc ThreadClearTrap uses esi, session, threadId
    local   ctx:DBG_CONTEXT

    stdcall ThreadFind, [session], [threadId]
    test    eax, eax
    jz      .fail
    mov     esi, eax

    mov     [ctx.ContextFlags], DBG_CONTEXT_CONTROL
    lea     ecx, [ctx]
    invoke  GetThreadContext, esi, ecx
    test    eax, eax
    jz      .fail

    and     [ctx.EFlags], not TRAP_FLAG
    lea     ecx, [ctx]
    invoke  SetThreadContext, esi, ecx
    ret
.fail:
    xor     eax, eax
    ret
endp