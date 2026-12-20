proc BpListAdd uses ebx esi edi, session, address, orig
    mov     ebx, [session]
    mov     eax, [ebx + DbgSession.bpCount]
    inc     eax
    cmp     eax, [ebx + DbgSession.bpCap]
    jbe     .room

    mov     esi, [ebx + DbgSession.bpCap]
    add     esi, esi
    cmp     esi, DBG_BP_MIN_CAP
    jae     @F
    mov     esi, DBG_BP_MIN_CAP
@@:
    lea     edi, [esi * 8]
    invoke  GetProcessHeap
    cmp     [ebx + DbgSession.bps], 0
    jne     .realloc
    invoke  HeapAlloc, eax, HEAP_ZERO_MEMORY, edi
    jmp     .allocated
.realloc:
    invoke  HeapReAlloc, eax, HEAP_ZERO_MEMORY, [ebx + DbgSession.bps], edi
.allocated:
    test    eax, eax
    jz      .fail
    mov     [ebx + DbgSession.bps], eax
    mov     [ebx + DbgSession.bpCap], esi

.room:
    mov     ecx, [ebx + DbgSession.bpCount]
    mov     edx, [ebx + DbgSession.bps]
    lea     edx, [edx + ecx * 8]
    mov     eax, [address]
    mov     [edx], eax
    mov     eax, [orig]
    mov     [edx + 4], eax
    inc     [ebx + DbgSession.bpCount]
    mov     eax, TRUE
    ret
.fail:
    xor     eax, eax
    ret
endp


proc BpListRemove uses ebx, session, index
    mov     ebx, [session]
    dec     [ebx + DbgSession.bpCount]
    mov     ecx, [ebx + DbgSession.bpCount]
    mov     edx, [ebx + DbgSession.bps]
    mov     eax, [index]
    cmp     eax, ecx
    je      .endProc
    lea     eax, [edx + eax * 8]
    lea     edx, [edx + ecx * 8]
    mov     ecx, [edx]
    mov     [eax], ecx
    mov     ecx, [edx + 4]
    mov     [eax + 4], ecx
.endProc:
    xor     eax, eax
    ret
endp


proc BpListFree uses ebx, session
    mov     ebx, [session]
    xor     eax, eax
    xchg    eax, [ebx + DbgSession.bps]
    mov     [ebx + DbgSession.bpCount], 0
    mov     [ebx + DbgSession.bpCap], 0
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


; Returns the index of the software breakpoint at address, or -1.
proc BpFind uses ebx esi, session, address
    mov     ebx, [session]
    mov     ecx, [ebx + DbgSession.bpCount]
    mov     esi, [ebx + DbgSession.bps]
    mov     edx, [address]
    xor     eax, eax
.loop:
    cmp     eax, ecx
    jae     .none
    cmp     [esi + eax * 8], edx
    je      .found
    inc     eax
    jmp     .loop
.found:
    ret
.none:
    mov     eax, -1
    ret
endp


proc BpMaskBuffer uses ebx esi edi, session, baseAddr, pBuf, count
    mov     ebx, [session]
    mov     ecx, [ebx + DbgSession.bpCount]
    mov     esi, [ebx + DbgSession.bps]
.loop:
    test    ecx, ecx
    jz      .temp
    mov     eax, [esi]
    sub     eax, [baseAddr]
    cmp     eax, [count]
    jae     .next
    mov     edx, [esi + 4]
    mov     edi, [pBuf]
    mov     [edi + eax], dl
.next:
    add     esi, 8
    dec     ecx
    jmp     .loop

.temp:
    mov     eax, [ebx + DbgSession.tempBpAddr]
    test    eax, eax
    jz      .entry
    sub     eax, [baseAddr]
    cmp     eax, [count]
    jae     .entry
    mov     edx, [ebx + DbgSession.tempBpOrig]
    mov     edi, [pBuf]
    mov     [edi + eax], dl

.entry:
    mov     eax, [ebx + DbgSession.entryBpAddr]
    test    eax, eax
    jz      .endProc
    sub     eax, [baseAddr]
    cmp     eax, [count]
    jae     .endProc
    mov     edx, [ebx + DbgSession.entryBpOrig]
    mov     edi, [pBuf]
    mov     [edi + eax], dl

.endProc:
    xor     eax, eax
    ret
endp


proc BpSetEntry uses ebx, session
    local   orig:DWORD
    local   bytesRead:DWORD
    local   entry:DWORD

    xor     eax, eax
    mov     ebx, [session]
    cmp     [ebx + DbgSession.moduleCount], 0
    je      .endProc
    mov     ecx, [ebx + DbgSession.modules]
    mov     eax, [ecx + DbgModule.modEntry]
    mov     [entry], eax
    test    eax, eax
    jz      .none

    stdcall BpFind, ebx, eax
    cmp     eax, -1
    jne     .ok

    mov     [orig], 0
    mov     [bytesRead], 0
    lea     ecx, [bytesRead]
    lea     edx, [orig]
    invoke  ReadProcessMemory, [ebx + DbgSession.processHandle], [entry], edx, 1, ecx
    test    eax, eax
    jz      .none
    cmp     [bytesRead], 1
    jne     .none
    stdcall BpWriteInt3, ebx, [entry]
    test    eax, eax
    jz      .none
    mov     eax, [entry]
    mov     [ebx + DbgSession.entryBpAddr], eax
    mov     eax, [orig]
    mov     [ebx + DbgSession.entryBpOrig], eax
.ok:
    mov     eax, TRUE
    jmp     .endProc
.none:
    xor     eax, eax
.endProc:
    ret
endp


proc BpClearEntry uses ebx, session
    mov     ebx, [session]
    mov     eax, [ebx + DbgSession.entryBpAddr]
    test    eax, eax
    jz      .endProc
    stdcall BpWriteByte, ebx, eax, [ebx + DbgSession.entryBpOrig]
    mov     [ebx + DbgSession.entryBpAddr], 0
.endProc:
    xor     eax, eax
    ret
endp


;  Hardware breakpoints 

proc HwAnyActive, session
    mov     edx, [session]
    mov     eax, [edx + DbgSession.hwKind]
    or      eax, [edx + DbgSession.hwKind + 4]
    or      eax, [edx + DbgSession.hwKind + 8]
    or      eax, [edx + DbgSession.hwKind + 12]
    ret
endp


; DR7 for the slots in use: the enable bit, the access type (execute 0, write 1, read/write 3)
; and the length (1 byte 0, 2 bytes 1, 4 bytes 3).
proc HwBuildDr7 uses ebx esi edi, session
    mov     ebx, [session]
    xor     eax, eax
    xor     esi, esi
.slot:
    cmp     esi, DBG_MAX_HW_BREAKPOINTS
    jae     .endProc
    mov     edx, [ebx + DbgSession.hwKind + esi * 4]
    test    edx, edx
    jz      .next

    lea     ecx, [esi * 2]
    mov     edi, 1
    shl     edi, cl
    or      eax, edi

    xor     edi, edi
    cmp     edx, DBG_BP_HW_WRITE
    jne     @F
    mov     edi, 1
@@:
    cmp     edx, DBG_BP_HW_ACCESS
    jne     @F
    mov     edi, 3
@@:
    lea     ecx, [esi * 4 + 16]
    shl     edi, cl
    or      eax, edi

    mov     edx, [ebx + DbgSession.hwSize + esi * 4]
    xor     edi, edi
    cmp     edx, 2
    jne     @F
    mov     edi, 1
@@:
    cmp     edx, 4
    jne     @F
    mov     edi, 3
@@:
    lea     ecx, [esi * 4 + 18]
    shl     edi, cl
    or      eax, edi
.next:
    inc     esi
    jmp     .slot
.endProc:
    ret
endp


proc HwApplyToThread uses ebx, session, hThread
    local   ctx:DBG_CONTEXT

    mov     ebx, [session]
    mov     dword [ctx.ContextFlags], DBG_CONTEXT_DEBUG_REGISTERS
    lea     ecx, [ctx]
    invoke  GetThreadContext, [hThread], ecx
    test    eax, eax
    jz      .fail

    mov     eax, [ebx + DbgSession.hwAddr]
    mov     [ctx.Dr0], eax
    mov     eax, [ebx + DbgSession.hwAddr + 4]
    mov     [ctx.Dr1], eax
    mov     eax, [ebx + DbgSession.hwAddr + 8]
    mov     [ctx.Dr2], eax
    mov     eax, [ebx + DbgSession.hwAddr + 12]
    mov     [ctx.Dr3], eax
    mov     [ctx.Dr6], 0
    stdcall HwBuildDr7, ebx
    mov     [ctx.Dr7], eax

    lea     ecx, [ctx]
    invoke  SetThreadContext, [hThread], ecx
    test    eax, eax
    jz      .fail
    mov     eax, TRUE
    ret
.fail:
    xor     eax, eax
    ret
endp


; Writes the slots into all known threads. Returns the number of threads that were updated.
proc HwApplyAll uses ebx esi edi, session
    local   updated:DWORD

    mov     [updated], 0
    mov     ebx, [session]
    xor     edi, edi
.next:
    cmp     edi, [ebx + DbgSession.threadCount]
    jae     .endProc
    lea     esi, [ebx + DbgSession.threads + edi * 8]
    stdcall HwApplyToThread, ebx, [esi + 4]
    test    eax, eax
    jz      @F
    inc     dword [updated]
@@:
    inc     edi
    jmp     .next
.endProc:
    mov     eax, [updated]
    ret
endp


; For a thread that has just been created.
proc HwApplyNewThread, session, hThread
    stdcall HwAnyActive, [session]
    test    eax, eax
    jz      .endProc
    stdcall HwApplyToThread, [session], [hThread]
.endProc:
    ret
endp


; Called on a single-step exception. If a hardware breakpoint caused it, clears DR6, sets RF for an
; execution breakpoint (otherwise the instruction would fault again) and returns slot + 1, else 0.
proc HwCheckHit uses ebx esi, session, threadId
    local   ctx:DBG_CONTEXT

    mov     ebx, [session]
    stdcall HwAnyActive, ebx
    test    eax, eax
    jz      .none

    stdcall ThreadFind, ebx, [threadId]
    test    eax, eax
    jz      .none
    mov     esi, eax

    mov     [ctx.ContextFlags], DBG_CONTEXT_DEBUG_REGISTERS or DBG_CONTEXT_CONTROL
    lea     ecx, [ctx]
    invoke  GetThreadContext, esi, ecx
    test    eax, eax
    jz      .none

    mov     eax, [ctx.Dr6]
    and     eax, 0Fh
    jz      .none
    bsf     ecx, eax
    cmp     [ebx + DbgSession.hwKind + ecx * 4], 0
    je      .none

    push    ecx
    mov     [ctx.Dr6], 0
    cmp     [ebx + DbgSession.hwKind + ecx * 4], DBG_BP_HW_EXEC
    jne     @F
    or      [ctx.EFlags], DBG_RESUME_FLAG
@@:
    lea     ecx, [ctx]
    invoke  SetThreadContext, esi, ecx
    pop     eax
    inc     eax
    ret
.none:
    xor     eax, eax
    ret
endp


; Sets a hardware breakpoint in a free slot.
proc DbgSetHwBreakpoint uses ebx esi edi, session, address, kind, size
    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    cmp     [ebx + DbgSession.stopped], 0
    je      .endProc

    mov     eax, [kind]
    cmp     eax, DBG_BP_HW_EXEC
    jb      .fail
    cmp     eax, DBG_BP_HW_ACCESS
    ja      .fail
    cmp     eax, DBG_BP_HW_EXEC
    jne     .sizeCheck
    mov     [size], 1                       ; an execution breakpoint is always 1 byte
.sizeCheck:
    mov     ecx, [size]
    cmp     ecx, 1
    je      .sizeOk
    cmp     ecx, 2
    je      .sizeOk
    cmp     ecx, 4
    jne     .fail
.sizeOk:
    lea     edx, [ecx - 1]
    mov     eax, [address]
    test    eax, edx
    jnz     .fail

    xor     esi, esi
    mov     edi, -1
.scan:
    cmp     esi, DBG_MAX_HW_BREAKPOINTS
    jae     .scanDone
    mov     edx, [ebx + DbgSession.hwKind + esi * 4]
    test    edx, edx
    jnz     .used
    cmp     edi, -1
    jne     .next
    mov     edi, esi
    jmp     .next
.used:
    cmp     edx, [kind]
    jne     .next
    mov     eax, [ebx + DbgSession.hwAddr + esi * 4]
    cmp     eax, [address]
    je      .ok
.next:
    inc     esi
    jmp     .scan
.scanDone:
    cmp     edi, -1
    je      .fail

    mov     eax, [kind]
    mov     [ebx + DbgSession.hwKind + edi * 4], eax
    mov     eax, [address]
    mov     [ebx + DbgSession.hwAddr + edi * 4], eax
    mov     eax, [size]
    mov     [ebx + DbgSession.hwSize + edi * 4], eax
    stdcall HwApplyAll, ebx
    test    eax, eax
    jnz     .ok
    mov     dword [ebx + DbgSession.hwKind + edi * 4], 0
    jmp     .fail
.ok:
    mov     eax, TRUE
    jmp     .endProc
.fail:
    xor     eax, eax
.endProc:
    ret
endp


proc DbgRemoveHwBreakpoint uses ebx esi, session, address, kind
    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    cmp     [ebx + DbgSession.stopped], 0
    je      .endProc

    xor     esi, esi
.scan:
    cmp     esi, DBG_MAX_HW_BREAKPOINTS
    jae     .none
    mov     edx, [ebx + DbgSession.hwKind + esi * 4]
    cmp     edx, [kind]
    jne     .next
    mov     eax, [ebx + DbgSession.hwAddr + esi * 4]
    cmp     eax, [address]
    je      .found
.next:
    inc     esi
    jmp     .scan
.found:
    mov     dword [ebx + DbgSession.hwKind + esi * 4], 0
    mov     dword [ebx + DbgSession.hwAddr + esi * 4], 0
    mov     dword [ebx + DbgSession.hwSize + esi * 4], 0
    stdcall HwApplyAll, ebx
    mov     eax, TRUE
    jmp     .endProc
.none:
    xor     eax, eax
.endProc:
    ret
endp


;  Listing and options 

proc DbgGetBreakpointCount uses ebx, session
    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    mov     eax, [ebx + DbgSession.bpCount]
    cmp     [ebx + DbgSession.hwKind], 0
    je      @F
    inc     eax
@@:
    cmp     [ebx + DbgSession.hwKind + 4], 0
    je      @F
    inc     eax
@@:
    cmp     [ebx + DbgSession.hwKind + 8], 0
    je      @F
    inc     eax
@@:
    cmp     [ebx + DbgSession.hwKind + 12], 0
    je      .endProc
    inc     eax
.endProc:
    ret
endp


; Fills an array of DbgBreakpointInfo: the software breakpoints first, then the hardware ones.
; Returns the number of entries written (at most maxCount).
proc DbgGetBreakpoints uses ebx esi edi, session, pInfo, maxCount
    local   count:DWORD

    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    mov     edi, [pInfo]
    test    edi, edi
    jz      .endProc

    mov     [count], 0
    mov     esi, [ebx + DbgSession.bps]
    mov     ecx, [ebx + DbgSession.bpCount]
.software:
    test    ecx, ecx
    jz      .hardware
    mov     eax, [count]
    cmp     eax, [maxCount]
    jae     .done
    mov     edx, [esi]
    mov     [edi + DbgBreakpointInfo.bpiAddress], edx
    mov     [edi + DbgBreakpointInfo.bpiKind], DBG_BP_SOFTWARE
    mov     [edi + DbgBreakpointInfo.bpiSize], 1
    add     edi, sizeof.DbgBreakpointInfo
    add     esi, 8
    inc     dword [count]
    dec     ecx
    jmp     .software

.hardware:
    xor     ecx, ecx
.hwLoop:
    cmp     ecx, DBG_MAX_HW_BREAKPOINTS
    jae     .done
    mov     edx, [ebx + DbgSession.hwKind + ecx * 4]
    test    edx, edx
    jz      .hwNext
    mov     eax, [count]
    cmp     eax, [maxCount]
    jae     .done
    mov     [edi + DbgBreakpointInfo.bpiKind], edx
    mov     eax, [ebx + DbgSession.hwAddr + ecx * 4]
    mov     [edi + DbgBreakpointInfo.bpiAddress], eax
    mov     eax, [ebx + DbgSession.hwSize + ecx * 4]
    mov     [edi + DbgBreakpointInfo.bpiSize], eax
    add     edi, sizeof.DbgBreakpointInfo
    inc     dword [count]
.hwNext:
    inc     ecx
    jmp     .hwLoop

.done:
    mov     eax, [count]
.endProc:
    ret
endp


proc DbgSetOptions uses ebx, session, options
    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    mov     eax, [options]
    mov     [ebx + DbgSession.options], eax
    mov     eax, TRUE
.endProc:
    ret
endp


; Sets or removes a software breakpoint (int3) at the address.
proc DbgToggleBreakpoint uses ebx esi, session, bpAddress
    local   orig:DWORD
    local   bytesRead:DWORD

    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    cmp     [ebx + DbgSession.stopped], 0
    je      .endProc

    stdcall BpFind, ebx, [bpAddress]
    cmp     eax, -1
    je      .add

    mov     esi, eax
    mov     ecx, [ebx + DbgSession.bps]
    stdcall BpWriteByte, ebx, [bpAddress], [ecx + esi * 8 + 4]
    stdcall BpListRemove, ebx, esi
    mov     eax, TRUE
    jmp     .endProc

.add:
    mov     [orig], 0
    mov     [bytesRead], 0
    lea     ecx, [bytesRead]
    lea     edx, [orig]
    invoke  ReadProcessMemory, [ebx + DbgSession.processHandle], [bpAddress], \
            edx, 1, ecx
    test    eax, eax
    jz      .fail
    cmp     [bytesRead], 1
    jne     .fail

    stdcall BpListAdd, ebx, [bpAddress], [orig]
    test    eax, eax
    jz      .fail
    stdcall BpWriteInt3, ebx, [bpAddress]
    test    eax, eax
    jnz     .added
    mov     eax, [ebx + DbgSession.bpCount]
    dec     eax
    stdcall BpListRemove, ebx, eax                  ; 0xCC could not be written
    jmp     .fail
.added:
    mov     eax, TRUE
    jmp     .endProc

.fail:
    xor     eax, eax
.endProc:
    ret
endp


; TRUE if a software breakpoint or a hardware execution breakpoint is set at the address.
proc DbgIsBreakpoint uses ebx, session, address
    xor     eax, eax
    mov     ebx, [session]
    test    ebx, ebx
    jz      .endProc
    stdcall BpFind, ebx, [address]
    cmp     eax, -1
    jne     .yes
    xor     ecx, ecx
.hardware:
    cmp     ecx, DBG_MAX_HW_BREAKPOINTS
    jae     .no
    cmp     [ebx + DbgSession.hwKind + ecx * 4], DBG_BP_HW_EXEC
    jne     .next
    mov     eax, [ebx + DbgSession.hwAddr + ecx * 4]
    cmp     eax, [address]
    je      .yes
.next:
    inc     ecx
    jmp     .hardware
.yes:
    mov     eax, TRUE
    jmp     .endProc
.no:
    xor     eax, eax
.endProc:
    ret
endp