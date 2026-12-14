; Reads a dword at address from the stack copy. base is the address of the first byte of the copy.
proc DbgStackRead, base, buf, len, address, pValue
    mov     eax, [address]
    sub     eax, [base]
    jb      .fail
    mov     edx, [len]
    sub     edx, 4
    jb      .fail
    cmp     eax, edx
    ja      .fail
    mov     ecx, [buf]
    mov     ecx, [ecx + eax]
    mov     edx, [pValue]
    mov     [edx], ecx
    mov     eax, TRUE
    ret
.fail:
    xor     eax, eax
    ret
endp


; Fills pFrames (an array of DbgFrame) and returns the number of frames.
; Frame 0 is the current instruction. The others are return addresses found
; through the EBP chain. The function knows the usual prologue (push ebp / mov ebp, esp).
proc DbgGetStackFrames uses ebx esi edi, session, pFrames, maxFrames
    local   ctx:DBG_CONTEXT
    local   code[4]:BYTE
    local   bytesRead:DWORD
    local   buf:DWORD
    local   bufLen:DWORD
    local   heap:DWORD
    local   espv:DWORD
    local   ebpv:DWORD
    local   slot:DWORD
    local   count:DWORD
    local   tmp:DWORD

    mov     ebx, [session]
    test    ebx, ebx
    jz      .retZero
    cmp     [ebx + DbgSession.stopped], 0
    je      .retZero
    cmp     [pFrames], 0
    je      .retZero
    cmp     [maxFrames], 0
    je      .retZero

    stdcall ThreadFind, ebx, [ebx + DbgSession.stoppedThreadId]
    test    eax, eax
    jz      .retZero
    mov     [ctx.ContextFlags], DBG_CONTEXT_FULL
    lea     ecx, [ctx]
    invoke  GetThreadContext, eax, ecx
    test    eax, eax
    jz      .retZero

    mov     edi, [pFrames]
    mov     eax, [ctx.Eip]
    mov     [edi + DbgFrame.frPc], eax
    mov     [edi + DbgFrame.frSlot], 0
    mov     eax, [ctx.Ebp]
    mov     [edi + DbgFrame.frBp], eax
    mov     [count], 1
    mov     eax, [ctx.Esp]
    mov     [espv], eax

    mov     dword [code], 0
    mov     [bytesRead], 0
    lea     ecx, [bytesRead]
    lea     edx, [code]
    invoke  ReadProcessMemory, [ebx + DbgSession.processHandle], [ctx.Eip], edx, 2, ecx
    lea     edx, [code]
    stdcall BpMaskBuffer, ebx, [ctx.Eip], edx, [bytesRead]

    invoke  GetProcessHeap
    mov     [heap], eax
    invoke  HeapAlloc, eax, 0, DBG_STACK_WALK_BYTES
    test    eax, eax
    jz      .finish
    mov     [buf], eax

    mov     esi, DBG_STACK_WALK_BYTES
.readTry:
    mov     [bytesRead], 0
    lea     ecx, [bytesRead]
    invoke  ReadProcessMemory, [ebx + DbgSession.processHandle], [espv], [buf], esi, ecx
    mov     eax, [bytesRead]
    cmp     eax, 4
    jae     .readOk
    shr     esi, 1
    cmp     esi, 256
    jae     .readTry
    jmp     .freeBuf
.readOk:
    mov     [bufLen], eax

    movzx   eax, byte [code]
    cmp     eax, 55h                        ; push ebp
    je      .atEntry
    cmp     eax, 0C3h                       ; ret
    je      .atEntry
    cmp     eax, 0C2h                       ; ret n
    je      .atEntry
    cmp     eax, 8Bh                        ; mov ebp, esp
    jne     @F
    cmp     byte [code + 1], 0ECh
    je      .afterPush
@@:
    cmp     eax, 89h                        ; mov ebp, esp (other encoding)
    jne     .normal
    cmp     byte [code + 1], 0E5h
    je      .afterPush

.normal:
    mov     eax, [ctx.Ebp]
    cmp     eax, [espv]
    jb      .freeBuf
    lea     ecx, [eax + 4]
    mov     [slot], ecx
    lea     edx, [tmp]
    stdcall DbgStackRead, [espv], [buf], [bufLen], eax, edx
    test    eax, eax
    jz      .freeBuf
    mov     eax, [tmp]
    mov     [ebpv], eax
    jmp     .loop

.atEntry:
    mov     eax, [espv]
    mov     [slot], eax
    mov     eax, [ctx.Ebp]
    mov     [ebpv], eax
    jmp     .loop

.afterPush:
    mov     eax, [espv]
    add     eax, 4
    mov     [slot], eax
    lea     edx, [tmp]
    stdcall DbgStackRead, [espv], [buf], [bufLen], [espv], edx
    test    eax, eax
    jz      .freeBuf
    mov     eax, [tmp]
    mov     [ebpv], eax

.loop:
    mov     eax, [count]
    cmp     eax, [maxFrames]
    jae     .freeBuf
    mov     eax, [slot]
    cmp     eax, [espv]
    jb      .freeBuf
    test    eax, 3
    jnz     .freeBuf
    lea     edx, [tmp]
    stdcall DbgStackRead, [espv], [buf], [bufLen], eax, edx
    test    eax, eax
    jz      .freeBuf
    mov     eax, [tmp]
    test    eax, eax
    jz      .freeBuf

    imul    edi, [count], sizeof.DbgFrame
    add     edi, [pFrames]
    mov     [edi + DbgFrame.frPc], eax
    mov     eax, [slot]
    mov     [edi + DbgFrame.frSlot], eax
    mov     eax, [ebpv]
    mov     [edi + DbgFrame.frBp], eax
    inc     dword [count]

    mov     ecx, [ebpv]
    mov     eax, [slot]
    add     eax, 4
    cmp     ecx, eax
    jb      .freeBuf
    test    ecx, 3
    jnz     .freeBuf
    lea     edx, [tmp]
    stdcall DbgStackRead, [espv], [buf], [bufLen], ecx, edx
    test    eax, eax
    jz      .freeBuf
    mov     eax, [tmp]
    mov     ecx, [ebpv]
    cmp     eax, ecx
    jbe     .freeBuf
    lea     edx, [ecx + 4]
    mov     [slot], edx
    mov     [ebpv], eax
    jmp     .loop

.freeBuf:
    invoke  HeapFree, [heap], 0, [buf]
.finish:
    mov     eax, [count]
    ret

.retZero:
    xor     eax, eax
    ret
endp
