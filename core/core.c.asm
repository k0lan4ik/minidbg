format PE GUI 4.0 DLL
entry DllEntryPoint

include 'win32w.inc'
include 'session.h.asm'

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
    cmp     eax, NULL
    je      .exitError
    
    mov     [ebx + DbgSession.eventSlots], eax
    mov     [ebx + DbgSession.eventCapacity], DBG_EVENT_QUEUE_CAPACITY
    mov     [ebx + DbgSession.eventHead], 0
    mov     [ebx + DbgSession.eventTail], 0
    mov     [ebx + DbgSession.eventCount], 0

    jmp     .exitProc
.exitError:
    invoke  HeapFree, esi, NULL, ebx
    xor     ebx, ebx 
.exitProc:
    xchg    ebx, eax
    ret
endp

proc DbgDestroy uses ebx, session
    mov     ebx, [session]
    test    ebx, ebx
    jz      .exitProc
    invoke  GetProcessHeap
    push    eax
    invoke  HeapFree, eax, NULL, [ebx + DbgSession.eventSlots]
    pop     eax
    invoke  HeapFree, eax, NULL, ebx

.exitProc:
    ret
endp

proc DbgStart uses ebx edi esi, session, exePath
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
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, esi
    test    eax, eax
    jz      .exitProc

    mov     ecx, edi
    mov     esi, [exePath]
    mov     edi, eax
    rep movsw

    mov     [ebx + DbgSession.exePath], eax

    lea     eax, [ebx + DbgSession.workerThreadId]
    invoke  CreateThread, NULL, 0, DbgWorkerThread, ebx, 0, eax
    test    eax, eax
    jz      .errorProc
    mov     [ebx + DbgSession.workerThreadHandle], eax
    mov     [ebx + DbgSession.state], DBG_STATE_ACTIVE
    mov     eax, TRUE
    jmp     .exitProc

.errorProc:    
    invoke  GetProcessHeap
    invoke  HeapFree, eax, NULL, [ebx + DbgSession.exePath]
    mov     [ebx + DbgSession.exePath], NULL
    xor     eax, eax
.exitProc:
    ret
endp

proc DbgPollEvent uses ebx, session
    mov     ebx, [session]
    xor     eax, eax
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
    lea     eax, [edx + eax]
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
        DbgPollEvent, 'DbgPollEvent'

section '.idata' data import readable writeable

library kernel32, 'kernel32.dll'
include 'api/KERNEL32.INC'

section '.reloc' fixups data readable discardable