include 'debug.h.asm'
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

    lea     esi, [startupInfo]
    lea     edi, [processInfo]
    invoke CreateProcessW, NULL, [ebx + DbgSession.exePath], NULL, NULL, FALSE, \
        DEBUG_ONLY_THIS_PROCESS, NULL, NULL, esi, edi

    test    eax, eax
    jz      .startFailed
    
    mov     eax, [processInfo.dwProcessId]
    mov     [ebx + DbgSession.processId], eax    
    
    mov     eax, [processInfo.hProcess]
    mov     [ebx + DbgSession.processHandle], eax

    mov     eax, [processInfo.dwThreadId]
    mov     [ebx + DbgSession.mainThreadId], eax

    mov     eax, [processInfo.hThread]
    mov     [ebx + DbgSession.mainThreadHandle], eax

    ; TODO: DbgQueueEvent

    lea     edi, [debugEvent]
.debugLoop:
    invoke  WaitForDebugEvent, edi, INFINITE
    test    eax, eax
    jz      .debugLoop



    invoke  ContinueDebugEvent, [debugEvent.dwProcessId], [debugEvent.dwThreadId], DBG_CONTINUE
    jmp     .debugLoop
    jmp     .endProc

.startFailed:
    ; Отправляем событие Error
    ; TODO: DbgQueueEvent

.endProc:
    xor     eax, eax
    ret

endp