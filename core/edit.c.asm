
proc DbgWriteMemory uses ebx esi edi, session, address, pBuffer, byteCount
    local   buf[DBG_WRITE_MAX]:BYTE
    local   written:DWORD

    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    cmp     [ebx + DbgSession.stopped], 0
    je      .endProc
    cmp     [pBuffer], 0
    je      .endProc
    mov     ecx, [byteCount]
    test    ecx, ecx
    jz      .endProc
    cmp     ecx, DBG_WRITE_MAX
    ja      .endProc

    lea     edi, [buf]
    mov     esi, [pBuffer]
    cld
    rep     movsb

    mov     ecx, [ebx + DbgSession.bpCount]
    mov     esi, [ebx + DbgSession.bps]
.bpLoop:
    test    ecx, ecx
    jz      .write
    mov     eax, [esi]
    sub     eax, [address]
    cmp     eax, [byteCount]
    jae     .bpNext
    lea     edx, [buf]
    movzx   edi, byte [edx + eax]
    mov     [esi + 4], edi
    mov     byte [edx + eax], 0CCh
.bpNext:
    add     esi, 8
    dec     ecx
    jmp     .bpLoop

.write:
    mov     [written], 0
    lea     ecx, [written]
    lea     edx, [buf]
    invoke  WriteProcessMemory, [ebx + DbgSession.processHandle], [address], edx, [byteCount], ecx
    invoke  FlushInstructionCache, [ebx + DbgSession.processHandle], [address], [byteCount]
    mov     eax, [written]
.endProc:
    ret
endp


proc DbgSetRegisters uses ebx esi edi, session, pRegs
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

    mov     eax, [edi + DbgRegisters.rEax]
    mov     [ctx.Eax], eax
    mov     eax, [edi + DbgRegisters.rEcx]
    mov     [ctx.Ecx], eax
    mov     eax, [edi + DbgRegisters.rEdx]
    mov     [ctx.Edx], eax
    mov     eax, [edi + DbgRegisters.rEbx]
    mov     [ctx.Ebx], eax
    mov     eax, [edi + DbgRegisters.rEsp]
    mov     [ctx.Esp], eax
    mov     eax, [edi + DbgRegisters.rEbp]
    mov     [ctx.Ebp], eax
    mov     eax, [edi + DbgRegisters.rEsi]
    mov     [ctx.Esi], eax
    mov     eax, [edi + DbgRegisters.rEdi]
    mov     [ctx.Edi], eax
    mov     eax, [edi + DbgRegisters.rEip]
    mov     [ctx.Eip], eax

    mov     eax, [ctx.EFlags]
    and     eax, not DBG_EFLAGS_EDITABLE
    mov     ecx, [edi + DbgRegisters.rEflags]
    and     ecx, DBG_EFLAGS_EDITABLE
    or      eax, ecx
    mov     [ctx.EFlags], eax

    lea     ecx, [ctx]
    invoke  SetThreadContext, esi, ecx
    test    eax, eax
    jz      .fail
    mov     eax, TRUE
    jmp     .endProc

.fail:
    xor     eax, eax
.endProc:
    ret
endp