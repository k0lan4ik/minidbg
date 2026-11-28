format PE GUI 4.0 DLL
entry DllEntryPoint

include 'win32w.inc'
include 'session.h.asm'
include 'core.h.asm'

DBG_API_VERSION = 00000001h

section '.data' data readable writeable

    moduleHandle dd 0


section '.text' code readable executable

proc DllEntryPoint hinstDLL, fdwReason, lpvReserved
    cmp     dword [fdwReason], DLL_PROCESS_ATTACH
    jne     .done

    mov     eax, [hinstDLL]
    mov     [moduleHandle], eax

.done:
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
    cmp     eax, NULL 
    je      .exitProc
    mov     ebx, eax
    mov     [ebx + DbgSession.structSize], sizeof.DbgSession
    mov     [ebx + DbgSession.state], DBG_STATE_IDLE
    invoke  HeapAlloc, esi, HEAP_ZERO_MEMORY, sizeof.EventSlot * DBG_EVENT_QUEUE_CAPACITY 
    test    eax, eax
    jz      .exitError
    
    mov     [ebx + DbgSession.eventSlots], eax
    mov     [ebx + DbgSession.eventCapacity], DBG_EVENT_QUEUE_CAPACITY

    invoke  CreateMutexW, NULL, FALSE, NULL
    test    eax, eax
    jz      .exitError
    mov     [ebx + DbgSession.eventMutex], eax

    jmp     .exitProc
.exitError:
    invoke  HeapFree, esi, NULL, ebx
    xor     ebx, ebx 
.exitProc:
    xchg    ebx, eax
    ret
endp

proc DbgDestroy uses ebx edi, session
    local   procHeap:DWORD

    mov     ebx, [session]
    test    ebx, ebx
    jz      .exitProc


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

    invoke  HeapFree, [procHeap], NULL, ebx

.exitProc:
    ret
endp

proc DbgStart uses ebx edi esi, session, exePath
    local   procHeap:DWORD

    mov     ebx, [session]
    xor     eax, eax
    test    ebx, ebx
    jz      .exitProc
    cmp     [ebx + DbgSession.state], DBG_STATE_IDLE
    jnz     .exitProc
    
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

    lea     eax, [ebx + DbgSession.workerThreadId]
    mov     [ebx + DbgSession.state], DBG_STATE_ACTIVE
    invoke  CreateThread, NULL, 0, DbgWorkerThread, ebx, 0, eax
    test    eax, eax
    jz      .errorProc
    mov     [ebx + DbgSession.workerThreadHandle], eax
    
    invoke  HeapAlloc, [procHeap], HEAP_ZERO_MEMORY, sizeof.EventSlot
    mov     [ebx + DbgSession.eventLastPoll], eax
    test    eax, eax
    jz      .errorProcEvent
    

    mov     eax, TRUE
    jmp     .exitProc

.errorProcEvent:
    invoke  HeapFree, [procHeap], NULL, [ebx + DbgSession.eventLastPoll]
    mov     [ebx + DbgSession.eventLastPoll], NULL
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

    mov     ebx, [session]
    xor     edi, edi
    invoke  WaitForSingleObject, [ebx + DbgSession.eventMutex], INFINITE
    cmp     eax, WAIT_OBJECT_0
    jne     .endProc
    cmp     [ebx + DbgSession.eventCount], 0
    jz      .endProc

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
.endProc:
    invoke  ReleaseMutex, [ebx + DbgSession.eventMutex]
    xchg    eax, edi
    ret
endp

include 'worker.c.asm'


section '.edata' export data readable

    export 'miniDbgCore.dll', \
        DbgGetApiVersion, 'DbgGetApiVersion', \
        DbgCreate, 'DbgCreate', \
        DbgDestroy, 'DbgDestroy', \
        DbgStart, 'DbgStart', \
        DbgPollEvent, 'DbgPollEvent'

section '.idata' data import readable writeable

library kernel32, 'kernel32.dll'
include 'api/KERNEL32.INC'

section '.reloc' fixups data readable discardable