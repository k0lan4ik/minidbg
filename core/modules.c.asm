; Adds a module. pPath may be 0. Size and entry point come from the PE header in the target.
proc DbgModuleAdd uses ebx esi edi, session, base, pPath
    local   hdr[256]:DWORD
    local   bytesRead:DWORD

    mov     ebx, [session]
    mov     eax, [ebx + DbgSession.moduleCount]
    inc     eax
    cmp     eax, [ebx + DbgSession.moduleCap]
    jbe     .haveRoom

    mov     esi, [ebx + DbgSession.moduleCap]
    add     esi, esi
    cmp     esi, DBG_MODULE_MIN_CAP
    jae     @F
    mov     esi, DBG_MODULE_MIN_CAP
@@:
    imul    edi, esi, sizeof.DbgModule
    invoke  GetProcessHeap
    cmp     [ebx + DbgSession.modules], 0
    jne     .realloc
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, edi
    jmp     .allocated
.realloc:
    invoke  HeapReAlloc, eax, HEAP_ZERO_MEMORY, [ebx + DbgSession.modules], edi
.allocated:
    test    eax, eax
    jz      .endProc
    mov     [ebx + DbgSession.modules], eax
    mov     [ebx + DbgSession.moduleCap], esi

.haveRoom:
    imul    edi, [ebx + DbgSession.moduleCount], sizeof.DbgModule
    add     edi, [ebx + DbgSession.modules]
    push    edi
    mov     ecx, sizeof.DbgModule / 4
    xor     eax, eax
    cld
    rep     stosd
    pop     edi
    mov     eax, [base]
    mov     [edi + DbgModule.modBase], eax

    mov     esi, [pPath]
    test    esi, esi
    jz      .header
    mov     ecx, esi
.scan:
    movzx   eax, word [esi]
    test    eax, eax
    jz      .scanEnd
    cmp     eax, '\'
    je      .sep
    cmp     eax, '/'
    jne     .scanNext
.sep:
    lea     ecx, [esi + 2]
.scanNext:
    add     esi, 2
    jmp     .scan
.scanEnd:
    mov     esi, ecx
    lea     ecx, [edi + DbgModule.modName]
    mov     edx, DBG_MODULE_NAME_CHARS - 1
.copy:
    movzx   eax, word [esi]
    test    eax, eax
    jz      .header
    mov     [ecx], ax
    add     esi, 2
    add     ecx, 2
    dec     edx
    jnz     .copy

.header:
    mov     [bytesRead], 0
    lea     ecx, [bytesRead]
    lea     edx, [hdr]
    invoke  ReadProcessMemory, [ebx + DbgSession.processHandle], [base], edx, 1024, ecx
    cmp     [bytesRead], 64
    jb      .store
    cmp     word [hdr], 5A4Dh               ; 'MZ'
    jne     .store
    mov     eax, [hdr + 3Ch]                ; e_lfanew
    cmp     eax, 1024 - 58h
    ja      .store
    lea     ecx, [eax + 58h]
    cmp     ecx, [bytesRead]
    ja      .store
    lea     esi, [hdr]
    add     esi, eax
    cmp     dword [esi], 00004550h          ; 'PE',0,0
    jne     .store
    mov     eax, [esi + 50h]                ; SizeOfImage
    mov     [edi + DbgModule.modSize], eax
    mov     eax, [esi + 28h]                ; AddressOfEntryPoint
    test    eax, eax
    jz      .store
    add     eax, [base]
    mov     [edi + DbgModule.modEntry], eax

.store:
    inc     [ebx + DbgSession.moduleCount]
.endProc:
    xor     eax, eax
    ret
endp


; Removes the module loaded at base. The order of the others stays the same.
proc DbgModuleRemove uses ebx esi edi, session, base
    mov     ebx, [session]
    mov     esi, [ebx + DbgSession.modules]
    mov     ecx, [ebx + DbgSession.moduleCount]
    xor     edx, edx
.find:
    cmp     edx, ecx
    jae     .endProc
    mov     eax, [base]
    cmp     [esi + DbgModule.modBase], eax
    je      .found
    add     esi, sizeof.DbgModule
    inc     edx
    jmp     .find
.found:
    dec     [ebx + DbgSession.moduleCount]
    sub     ecx, edx
    dec     ecx                             ; entries after the removed one
    jz      .endProc
    imul    ecx, ecx, sizeof.DbgModule / 4
    mov     edi, esi
    add     esi, sizeof.DbgModule
    cld
    rep     movsd
.endProc:
    xor     eax, eax
    ret
endp


proc DbgModulesFree uses ebx, session
    mov     ebx, [session]
    xor     eax, eax
    xchg    eax, [ebx + DbgSession.modules]
    mov     [ebx + DbgSession.moduleCount], 0
    mov     [ebx + DbgSession.moduleCap], 0
    test    eax, eax
    jz      .endProc
    push    eax
    invoke  GetProcessHeap
    pop     ecx
    invoke  HeapFree, eax, 0, ecx
.endProc:
    xor     eax, eax
    ret
endp


; Finds the module that contains address and copies it to pInfo (a DbgModule, may be 0).
proc DbgFindModule uses ebx esi edi, session, address, pInfo
    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    cmp     [ebx + DbgSession.stopped], 0
    je      .endProc

    mov     esi, [ebx + DbgSession.modules]
    mov     ecx, [ebx + DbgSession.moduleCount]
.next:
    test    ecx, ecx
    jz      .none
    mov     eax, [address]
    sub     eax, [esi + DbgModule.modBase]
    jb      .skip
    cmp     eax, [esi + DbgModule.modSize]
    jb      .found
.skip:
    add     esi, sizeof.DbgModule
    dec     ecx
    jmp     .next
.found:
    mov     edi, [pInfo]
    test    edi, edi
    jz      .yes
    mov     ecx, sizeof.DbgModule / 4
    cld
    rep     movsd
.yes:
    mov     eax, TRUE
    jmp     .endProc
.none:
    xor     eax, eax
.endProc:
    ret
endp


proc DbgGetModuleCount uses ebx, session
    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    cmp     [ebx + DbgSession.stopped], 0
    je      .endProc
    mov     eax, [ebx + DbgSession.moduleCount]
.endProc:
    ret
endp


proc DbgGetModule uses ebx esi edi, session, index, pInfo
    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    cmp     [ebx + DbgSession.stopped], 0
    je      .endProc
    mov     edi, [pInfo]
    test    edi, edi
    jz      .endProc
    mov     ecx, [index]
    cmp     ecx, [ebx + DbgSession.moduleCount]
    jae     .endProc

    imul    esi, ecx, sizeof.DbgModule
    add     esi, [ebx + DbgSession.modules]
    mov     ecx, sizeof.DbgModule / 4
    cld
    rep     movsd
    mov     eax, TRUE
.endProc:
    ret
endp
