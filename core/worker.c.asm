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

    lea     edi, [debugEvent]
.debugLoop:
    invoke  WaitForDebugEvent, edi, INFINITE
    test    eax, eax
    jz      .debugLoop

    mov     eax, [edi]
    stdcall dword[.caseTable + eax * 4], ebx, edi
    test    eax, eax
    jz      .endLoop

    invoke  ContinueDebugEvent, [debugEvent.dwProcessId], [debugEvent.dwThreadId], eax
    jmp     .debugLoop

.startFailed:
    invoke  GetProcessHeap
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, sizeof.EventDataError
    test    eax, eax
    jz      .endProc

    mov     [eax + EventDataError.status], EVENT_ERROR_STATUS_START
    push    eax
    invoke  GetLastError
    xchg    eax, edx
    pop     eax
    mov     [eax + EventDataError.win32Error], edx

    stdcall DbgAddEvent, EVENT_TYPE_ERROR, NULL, eax, ebx 
    jmp     .endProc

.endLoop:
    invoke  ContinueDebugEvent, [debugEvent.dwProcessId], [debugEvent.dwThreadId], DBG_CONTINUE
    mov     [ebx + DbgSession.state], DBG_STATE_IDLE
.endProc:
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