include 'session.c.asm'


proc DbgWorkerThread uses ebx esi edi, lpParam
    local startupInfo:STARTUPINFO
    local processInfo:PROCESS_INFORMATION
    local debugEvent:DEBUG_EVENT

    mov     ebx, [lpParam]

    lea     edi, [startupInfo]
    mov     ecx, sizeof.STARTUPINFO
    xor     eax, eax
    rep     stosb
    mov     [startupInfo.cb], sizeof.STARTUPINFO

    lea     edi, [processInfo]
    mov     ecx, sizeof.PROCESS_INFORMATION
    xor     eax, eax
    rep     stosb

    stdcall DbgCheckPe, [ebx + DbgSession.exePath]
    test    eax, eax
    jnz     .checkOk
    stdcall DbgPostError, ebx, EVENT_ERROR_STATUS_START, DBG_ERROR_BAD_EXE_FORMAT
    jmp     .cleanup
.checkOk:

    lea     esi, [startupInfo]
    lea     edi, [processInfo]
    invoke  CreateProcessW, NULL, [ebx + DbgSession.exePath], NULL, NULL, FALSE, \
            DEBUG_ONLY_THIS_PROCESS, NULL, NULL, esi, edi
    test    eax, eax
    jnz     .started

    invoke  GetLastError
    stdcall DbgPostError, ebx, EVENT_ERROR_STATUS_START, eax
    jmp     .cleanup

.started:
    mov     eax, [processInfo.dwProcessId]
    mov     [ebx + DbgSession.processId], eax
    mov     eax, [processInfo.hProcess]
    mov     [ebx + DbgSession.processHandle], eax
    mov     eax, [processInfo.dwThreadId]
    mov     [ebx + DbgSession.mainThreadId], eax
    mov     eax, [processInfo.hThread]
    mov     [ebx + DbgSession.mainThreadHandle], eax
    stdcall ThreadAdd, ebx, [processInfo.dwThreadId], [processInfo.hThread]

    lea     edi, [debugEvent]
.debugLoop:
    stdcall DbgPollCommand, ebx

    invoke  WaitForDebugEvent, edi, DBG_POLL_MS
    test    eax, eax
    jnz     .gotEvent

    invoke  GetLastError
    cmp     eax, DBG_ERROR_SEM_TIMEOUT
    je      .debugLoop
    stdcall DbgPostError, ebx, EVENT_ERROR_STATUS_WAIT, eax
    jmp     .cleanup

.gotEvent:
    mov     eax, [edi]
    cmp     eax, EXCEPTION_DEBUG_EVENT
    jb      .unknown
    cmp     eax, RIP_EVENT
    ja      .unknown
    stdcall dword[.caseTable + eax * 4], ebx, edi
    jmp     .handled
.unknown:
    mov     eax, DBG_EXCEPTION_NOT_HANDLED
.handled:
    test    eax, eax                        ; 0 means the process has exited
    jz      .exited

    cmp     [ebx + DbgSession.hasPendingEvent], 0
    je      .doContinue
    mov     [ebx + DbgSession.continueStatus], eax
    stdcall DbgHandleStop, ebx, edi         ; returns the continue status
.doContinue:
    invoke  ContinueDebugEvent, [debugEvent.dwProcessId], [debugEvent.dwThreadId], eax
    jmp     .debugLoop

.exited:
    invoke  ContinueDebugEvent, [debugEvent.dwProcessId], [debugEvent.dwThreadId], DBG_CONTINUE

.cleanup:
    mov     eax, [ebx + DbgSession.processHandle]
    test    eax, eax
    jz      @F
    invoke  CloseHandle, eax
@@:
    mov     eax, [ebx + DbgSession.mainThreadHandle]
    test    eax, eax
    jz      @F
    invoke  CloseHandle, eax
@@:
    xor     eax, eax
    mov     [ebx + DbgSession.processHandle], eax
    mov     [ebx + DbgSession.mainThreadHandle], eax
    mov     [ebx + DbgSession.processId], eax
    mov     [ebx + DbgSession.mainThreadId], eax
    mov     [ebx + DbgSession.baseAddress], eax
    mov     [ebx + DbgSession.stopReason], eax
    mov     [ebx + DbgSession.stoppedThreadId], eax
    mov     [ebx + DbgSession.hasPendingEvent], eax
    mov     [ebx + DbgSession.stopped], eax
    mov     [ebx + DbgSession.command], eax
    mov     [ebx + DbgSession.pauseRequested], eax
    mov     [ebx + DbgSession.stepPending], eax
    mov     [ebx + DbgSession.stepThreadId], eax
    mov     [ebx + DbgSession.stepSilent], eax
    mov     [ebx + DbgSession.bpReinsert], eax
    mov     [ebx + DbgSession.bpCount], eax
    mov     [ebx + DbgSession.tempBpAddr], eax
    mov     [ebx + DbgSession.entryBpAddr], eax
    mov     [ebx + DbgSession.threadCount], eax

    cmp     [ebx + DbgSession.exePath], 0
    je      @F
    invoke  GetProcessHeap
    invoke  HeapFree, eax, 0, [ebx + DbgSession.exePath]
    mov     [ebx + DbgSession.exePath], 0
@@:
    mov     [ebx + DbgSession.state], DBG_STATE_IDLE
    xor     eax, eax
    ret

.caseTable:
    dd 0
    dd ExeptionDebugHandler
    dd CreateThreadDebugHandler
    dd CreateProcessDebugHandler
    dd ExitThreadDebugHandler
    dd ExitProcessDebugHandler
    dd LoadDllDebugHandler
    dd UnloadDllDebugHandler
    dd OutputDebugStringHandler
    dd RipHandler
endp


; Returns FALSE only for a PE file whose machine type is not i386.
; Unreadable or non-PE files return TRUE so CreateProcess reports the error.
proc DbgCheckPe uses ebx esi, exePath
    local   header[64]:BYTE
    local   peInfo[8]:BYTE
    local   bytesRead:DWORD

    mov     esi, TRUE
    invoke  CreateFileW, [exePath], GENERIC_READ, FILE_SHARE_READ, NULL, \
            OPEN_EXISTING, 0, NULL
    cmp     eax, INVALID_HANDLE_VALUE
    je      .endProc
    mov     ebx, eax

    lea     ecx, [header]
    lea     edx, [bytesRead]
    invoke  ReadFile, ebx, ecx, 64, edx, NULL
    test    eax, eax
    jz      .close
    cmp     [bytesRead], 64
    jne     .close
    cmp     word [header], 0x5A4D           ; 'MZ'
    jne     .close

    mov     eax, dword [header + 0x3C]      ; e_lfanew
    invoke  SetFilePointer, ebx, eax, NULL, 0
    cmp     eax, -1
    je      .close

    lea     ecx, [peInfo]
    lea     edx, [bytesRead]
    invoke  ReadFile, ebx, ecx, 6, edx, NULL
    test    eax, eax
    jz      .close
    cmp     [bytesRead], 6
    jne     .close
    cmp     dword [peInfo], 0x00004550      ; 'PE',0,0
    jne     .close
    cmp     word [peInfo + 4], 0x014C       ; IMAGE_FILE_MACHINE_I386
    je      .close
    xor     esi, esi

.close:
    invoke  CloseHandle, ebx
.endProc:
    mov     eax, esi
    ret
endp


proc DbgPollCommand uses ebx, session
    mov     ebx, [session]
    xor     eax, eax
    xchg    eax, [ebx + DbgSession.command]
    cmp     eax, DBG_CMD_STOP
    je      .stop
    cmp     eax, DBG_CMD_PAUSE
    je      .pause
    jmp     .endProc

.pause:
    mov     [ebx + DbgSession.pauseRequested], TRUE
    invoke  DebugBreakProcess, [ebx + DbgSession.processHandle]
    test    eax, eax
    jnz     .endProc
    mov     [ebx + DbgSession.pauseRequested], FALSE
    jmp     .endProc

.stop:
    invoke  TerminateProcess, [ebx + DbgSession.processHandle], 0

.endProc:
    xor     eax, eax
    ret
endp


; If the stopped thread sits on an active breakpoint, restores the original byte,
; sets TF and records where to put 0xCC back. silent = TRUE for Continue.
proc BpStepOver uses ebx esi edi, session, silent
    local   ctx:DBG_CONTEXT

    mov     ebx, [session]
    cmp     [ebx + DbgSession.bpCount], 0
    je      .no

    stdcall ThreadFind, ebx, [ebx + DbgSession.stoppedThreadId]
    test    eax, eax
    jz      .no
    mov     esi, eax

    mov     [ctx.ContextFlags], DBG_CONTEXT_CONTROL
    lea     ecx, [ctx]
    invoke  GetThreadContext, esi, ecx
    test    eax, eax
    jz      .no

    stdcall BpFind, ebx, [ctx.Eip]
    cmp     eax, -1
    je      .no
    mov     edi, [ebx + DbgSession.bps]
    lea     edi, [edi + eax * 8]

    stdcall BpWriteByte, ebx, [edi], [edi + 4]
    test    eax, eax
    jz      .no

    or      [ctx.EFlags], TRAP_FLAG
    lea     ecx, [ctx]
    invoke  SetThreadContext, esi, ecx
    test    eax, eax
    jnz     .ok
    stdcall BpWriteInt3, ebx, [edi]
    jmp     .no

.ok:
    mov     eax, [edi]
    mov     [ebx + DbgSession.bpReinsert], eax
    mov     eax, [ebx + DbgSession.stoppedThreadId]
    mov     [ebx + DbgSession.stepThreadId], eax
    mov     [ebx + DbgSession.stepPending], TRUE
    mov     eax, [silent]
    mov     [ebx + DbgSession.stepSilent], eax
    mov     eax, TRUE
    ret

.no:
    xor     eax, eax
    ret
endp


proc DbgHandleStop uses ebx esi edi, session, pEvent
    mov     ebx, [session]
    mov     edi, [pEvent]

    mov     [ebx + DbgSession.stopped], TRUE
    stdcall BpClearTemp, ebx

    stdcall DbgGetStopEip, ebx
    mov     esi, eax
    test    esi, esi
    jnz     .haveAddress
    cmp     dword [edi], EXCEPTION_DEBUG_EVENT
    jne     .haveAddress
    mov     esi, [edi + DEBUG_EVENT.uException + \
                  EXCEPTION_DEBUG_INFO.ExceptionRecord + EXCEPTION_RECORD.ExceptionAddress]
.haveAddress:
    invoke  GetProcessHeap
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, sizeof.EventDataPause
    test    eax, eax
    jz      .wait

    mov     ecx, [ebx + DbgSession.processId]
    mov     [eax + EventDataPause.PID], ecx
    mov     ecx, [ebx + DbgSession.stopReason]
    mov     [eax + EventDataPause.reasone], ecx
    mov     [eax + EventDataPause.address], esi
    stdcall DbgAddEvent, EVENT_TYPE_PAUSE, NULL, eax, ebx

.wait:
    xor     esi, esi
    xchg    esi, [ebx + DbgSession.command]
    test    esi, esi
    jnz     .gotCommand

    invoke  WaitForSingleObject, [ebx + DbgSession.commandEvent], INFINITE
    cmp     eax, WAIT_OBJECT_0
    jne     .stop
    jmp     .wait

.gotCommand:
    cmp     esi, DBG_CMD_STOP
    je      .stop
    cmp     esi, DBG_CMD_RESUME
    je      .continue
    cmp     esi, DBG_CMD_STEP
    je      .step
    cmp     esi, DBG_CMD_RUNTO
    je      .runTo
    jmp     .wait

.runTo:
    stdcall BpSetTemp, ebx, [ebx + DbgSession.commandArg]
    mov     esi, DBG_CMD_RESUME

.continue:
    stdcall BpStepOver, ebx, TRUE
    jmp     .release

.step:
    stdcall BpStepOver, ebx, FALSE
    test    eax, eax
    jnz     .release

    stdcall ThreadSetTrap, ebx, [ebx + DbgSession.stoppedThreadId]
    test    eax, eax
    jnz     .stepOk
    invoke  GetLastError
    stdcall DbgPostError, ebx, EVENT_ERROR_STATUS_CONTEXT, eax
    jmp     .wait

.stepOk:
    mov     [ebx + DbgSession.stepPending], TRUE
    mov     eax, [ebx + DbgSession.stoppedThreadId]
    mov     [ebx + DbgSession.stepThreadId], eax
    mov     [ebx + DbgSession.stepSilent], FALSE

.release:
    mov     [ebx + DbgSession.stopped], FALSE
    mov     [ebx + DbgSession.hasPendingEvent], FALSE
    invoke  GetProcessHeap
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, sizeof.EventDataResume
    test    eax, eax
    jz      .endProc
    mov     [eax + EventDataResume.metod], esi      ; esi: DBG_CMD_RESUME or DBG_CMD_STEP
    stdcall DbgAddEvent, EVENT_TYPE_RESUME, NULL, eax, ebx
    jmp     .endProc

.stop:
    mov     [ebx + DbgSession.stopped], FALSE
    mov     [ebx + DbgSession.hasPendingEvent], FALSE
    invoke  TerminateProcess, [ebx + DbgSession.processHandle], 0

.endProc:
    mov     eax, [ebx + DbgSession.continueStatus]
    ret
endp