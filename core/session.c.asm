proc DbgAddEvent uses ebx edi esi, type, string, info, session
    push    0
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    invoke  WaitForSingleObject, [ebx + DbgSession.eventMutex], INFINITE
    cmp     eax, WAIT_OBJECT_0
    jne     .endProc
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
    jz      .endMutex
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
.endMutex:
    invoke  ReleaseMutex, [ebx + DbgSession.eventMutex]
.endProc:
    pop     eax
    ret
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

proc ExeptionDebugHandler uses ebx, session, pEvent
    mov     ebx, [session]
    mov     eax,  DBG_CONTINUE
    ret
endp

proc CreateThreadDebugHandler uses ebx, session, pEvent
    mov     ebx, [session]
    mov     eax,  DBG_CONTINUE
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
    mov     eax,  DBG_CONTINUE
    ret
endp

proc ExitThreadDebugHandler uses ebx, session, pEvent
    mov     ebx, [session]
    mov     eax,  DBG_CONTINUE
    ret
endp

proc ExitProcessDebugHandler, session, pEvent
    invoke  GetProcessHeap
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, sizeof.EventDataExit
    test    eax, eax
    jz      .endProc

    mov     ecx, [pEvent]
    mov     edx, [ecx + DEBUG_EVENT.uExitProcess + EXIT_PROCESS_DEBUG_INFO.dwExitCode]
    mov     [eax + EventDataExit.retCode], edx

    mov     ecx, [session]
    mov     [ecx + DbgSession.exitCode], edx
    mov     [ecx + DbgSession.hasExitCode], TRUE

    stdcall DbgAddEvent, EVENT_TYPE_EXIT, NULL, eax, [session] 

.endProc:
    xor     eax, eax
    ret
endp

proc LoadDllDebugHandler uses ebx, session, pEvent
    mov     ebx, [session]
    mov     eax,  DBG_CONTINUE
    ret
endp

proc UnloadDllDebugHandler uses ebx, session, pEvent
    mov     ebx, [session]
    mov     eax,  DBG_CONTINUE
    ret
endp

proc OutputDebugStringHandler uses ebx, session, pEvent
    mov     ebx, [session]
    mov     eax,  DBG_CONTINUE
    ret
endp

proc RipHandler uses ebx, session, pEvent
    mov     ebx, [session]
    mov     eax,  DBG_CONTINUE
    ret
endp