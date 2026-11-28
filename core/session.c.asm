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


proc OutputDebugStringProcces, info

    ret    
endp