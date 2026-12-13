;  Model memory 

proc ModelInit uses ebx
    invoke  GetProcessHeap
    mov     ebx, eax

    invoke  HeapAlloc, ebx, 8, STAGE_LINES * CE_SIZE
    test    eax, eax
    jz      .fail
    mov     [stageBuf], eax

    invoke  HeapAlloc, ebx, 8, MEM_CACHE_BYTES + 32
    test    eax, eax
    jz      .fail
    mov     [memData], eax

    invoke  HeapAlloc, ebx, 8, MEM_CHUNKS * 4
    test    eax, eax
    jz      .fail
    mov     [chunkEpoch], eax

    invoke  HeapAlloc, ebx, 8, MEM_CHUNKS
    test    eax, eax
    jz      .fail
    mov     [chunkOk], eax

    invoke  HeapAlloc, ebx, 8, STACK_BYTES + 32
    test    eax, eax
    jz      .fail
    mov     [stackData], eax

    mov     eax, TRUE
    ret

.fail:
    xor     eax, eax
    ret
endp

proc BufGrow uses ebx esi edi, ppData, pCap, elemSize, needed
    mov     esi, [pCap]
    mov     ebx, [esi]
    cmp     ebx, [needed]
    jae     .ok

    test    ebx, ebx
    jnz     .double
    mov     ebx, BUF_MIN_CAP
.double:
    cmp     ebx, [needed]
    jae     .sized
    add     ebx, ebx
    jmp     .double

.sized:
    mov     edi, ebx
    imul    edi, [elemSize]
    invoke  GetProcessHeap
    mov     ecx, [ppData]
    mov     edx, [ecx]
    test    edx, edx
    jnz     .realloc
    invoke  HeapAlloc, eax, 8, edi                  ; HEAP_ZERO_MEMORY
    jmp     .allocated
.realloc:
    invoke  HeapReAlloc, eax, 8, edx, edi
.allocated:
    test    eax, eax
    jz      .fail
    mov     ecx, [ppData]
    mov     [ecx], eax
    mov     [esi], ebx
.ok:
    mov     eax, TRUE
    ret

.fail:
    xor     eax, eax
    ret
endp


proc FreeBlock uses ebx, ppData
    mov     ebx, [ppData]
    mov     ecx, [ebx]
    test    ecx, ecx
    jz      .endProc
    mov     dword [ebx], 0
    push    ecx
    invoke  GetProcessHeap
    pop     ecx
    invoke  HeapFree, eax, 0, ecx
.endProc:
    xor     eax, eax
    ret
endp


proc ModelFree
    stdcall FreeBlock, codeCache
    stdcall FreeBlock, stageBuf
    stdcall FreeBlock, memData
    stdcall FreeBlock, chunkEpoch
    stdcall FreeBlock, chunkOk
    stdcall FreeBlock, stackData
    stdcall FreeBlock, framesData
    stdcall FreeBlock, modulesData
    xor     eax, eax
    mov     [codeCount], eax
    mov     [codeCap], eax
    mov     [stackRows], eax
    mov     [frameCount], eax
    mov     [frameCap], eax
    mov     [moduleCount], eax
    mov     [moduleCap], eax
    ret
endp

proc ResetModel uses esi
    xor     esi, esi
    mov     [codeCount], esi
    mov     [extUpFailed], esi
    mov     [extPending], esi
    mov     [stackRows], esi
    mov     [frameCount], esi
    inc     dword [memEpoch]
    invoke  SendMessageW, [hDisasmList], LVX_SETITEMCOUNT, esi, esi
    invoke  SendMessageW, [hMemoryList], LVX_SETITEMCOUNT, esi, esi
    invoke  SendMessageW, [hStackList], LVX_SETITEMCOUNT, esi, esi
    mov     eax, esi
    ret
endp

proc ReadDword, address, pValue
    invoke  DbgReadMemory, [dbgSession], [address], [pValue], 4
    cmp     eax, 4
    sete    al
    movzx   eax, al
    ret
endp

;  Instruction decoding 

proc DecodeInsn uses ebx esi edi, pCode, avail, pText
    mov     edi, [pText]
    mov     ecx, 32
    xor     eax, eax
    cld
    rep     stosd

    cmp     [DisasmStart], 0
    je      .endProc

    mov     ecx, [avail]
    cmp     ecx, 16
    jae     @F
    mov     ecx, 16
@@:
    stdcall [DisasmStart], [pCode], ecx, [pText]
    cld
    mov     ecx, [pText]
    mov     word [ecx + 126], 0
    cmp     eax, 15
    jbe     .endProc
    xor     eax, eax

.endProc:
    ret
endp

proc DecodeLen, pCode, avail
    local text[64]:WORD

    lea     eax, [text]
    stdcall DecodeInsn, [pCode], [avail], eax
    ret
endp

proc FindBackBase uses ebx esi edi, target
    local buf[BACK_BYTES + 48]:BYTE
    local winLen:DWORD
    local bestK:DWORD
    local bestCnt:DWORD
    local curK:DWORD

    mov     [winLen], BACK_BYTES

.tryRead:
    lea     edi, [buf]
    mov     ecx, (BACK_BYTES + 48) / 4
    xor     eax, eax
    cld
    rep     stosd

    mov     eax, [target]
    sub     eax, [winLen]
    jc      .shrink
    lea     edx, [buf]
    invoke  DbgReadMemory, [dbgSession], eax, edx, [winLen]
    cmp     eax, [winLen]
    je      .haveWindow
.shrink:
    shr     [winLen], 1
    cmp     [winLen], 16
    jae     .tryRead
    xor     eax, eax
    ret

.haveWindow:
    mov     [bestCnt], 0
    mov     [bestK], -1
    mov     [curK], 0

.kLoop:
    mov     esi, [curK]
    xor     ebx, ebx
.walk:
    cmp     esi, [winLen]
    jae     .walked
    lea     eax, [buf]
    add     eax, esi
    mov     ecx, [winLen]
    sub     ecx, esi
    stdcall DecodeLen, eax, ecx
    test    eax, eax
    jz      .nextK
    add     esi, eax
    inc     ebx
    jmp     .walk
.walked:
    cmp     esi, [winLen]
    jne     .nextK
    cmp     ebx, [bestCnt]
    jbe     .nextK
    mov     [bestCnt], ebx
    mov     eax, [curK]
    mov     [bestK], eax
.nextK:
    inc     dword [curK]
    cmp     dword [curK], 16
    jb      .kLoop

    cmp     [bestK], -1
    je      .none

    mov     eax, [bestCnt]
    dec     eax
    cmp     eax, BACK_SKIP
    jbe     @F
    mov     eax, BACK_SKIP
@@:
    mov     ebx, eax
    mov     esi, [bestK]
.skip:
    test    ebx, ebx
    jz      .result
    lea     eax, [buf]
    add     eax, esi
    mov     ecx, [winLen]
    sub     ecx, esi
    stdcall DecodeLen, eax, ecx
    add     esi, eax
    dec     ebx
    jmp     .skip

.result:
    mov     eax, [target]
    sub     eax, [winLen]
    add     eax, esi
    ret

.none:
    xor     eax, eax
    ret
endp

proc DecodeRegion uses ebx esi edi, startAddr, stopAddr, maxLines, pDest
    local chunk[CODE_CHUNK + 48]:BYTE
    local text[64]:WORD
    local addr:DWORD
    local got:DWORD
    local pos:DWORD
    local lines:DWORD
    local insLen:DWORD
    local dest:DWORD

    mov     eax, [startAddr]
    mov     [addr], eax
    mov     eax, [pDest]
    mov     [dest], eax
    mov     [lines], 0

.chunkLoop:
    mov     eax, [lines]
    cmp     eax, [maxLines]
    jae     .done
    cmp     [stopAddr], 0
    je      @F
    mov     eax, [addr]
    cmp     eax, [stopAddr]
    jae     .done
@@:
    lea     edi, [chunk]
    mov     ecx, (CODE_CHUNK + 48) / 4
    xor     eax, eax
    cld
    rep     stosd
    lea     edx, [chunk]
    invoke  DbgReadMemory, [dbgSession], [addr], edx, CODE_CHUNK
    mov     [got], eax
    test    eax, eax
    jz      .done
    mov     [pos], 0

.insnLoop:
    mov     eax, [lines]
    cmp     eax, [maxLines]
    jae     .done
    cmp     [stopAddr], 0
    je      @F
    mov     eax, [addr]
    cmp     eax, [stopAddr]
    jae     .done
@@:
    mov     ecx, [got]
    sub     ecx, [pos]
    jbe     .chunkLoop
    cmp     ecx, 16
    jae     .decode
    cmp     [got], CODE_CHUNK
    je      .chunkLoop
.decode:
    lea     eax, [chunk]
    add     eax, [pos]
    lea     edx, [text]
    stdcall DecodeInsn, eax, ecx, edx
    mov     [insLen], eax
    test    eax, eax
    jnz     .haveLen
    lea     eax, [chunk]
    add     eax, [pos]
    movzx   eax, byte [eax]
    lea     edx, [text]
    cinvoke wsprintfW, edx, dbFormat, eax
    mov     [insLen], 1
.haveLen:
    cmp     [stopAddr], 0
    je      @F
    mov     eax, [addr]
    add     eax, [insLen]
    cmp     eax, [stopAddr]
    ja      .fail
@@:
    mov     edi, [dest]
    mov     eax, [addr]
    mov     [edi + CE_ADDR], eax
    mov     eax, [insLen]
    mov     [edi + CE_LEN], eax
    mov     eax, [memEpoch]
    mov     [edi + CE_EPOCH], eax
    xor     eax, eax
    mov     [edi + CE_BYTES], eax
    mov     [edi + CE_BYTES + 4], eax
    mov     [edi + CE_BYTES + 8], eax
    mov     [edi + CE_BYTES + 12], eax
    lea     esi, [chunk]
    add     esi, [pos]
    lea     edi, [edi + CE_BYTES]
    mov     ecx, [insLen]
    cld
    rep     movsb
    lea     esi, [text]
    mov     edi, [dest]
    lea     edi, [edi + CE_TEXT]
    mov     ecx, CE_TEXT_CHARS
.narrow:
    mov     ax, [esi]
    test    ax, ax
    jz      .narrowEnd
    mov     [edi], al
    add     esi, 2
    inc     edi
    dec     ecx
    jnz     .narrow
.narrowEnd:
    mov     byte [edi], 0
    mov     eax, [dest]
    add     eax, CE_SIZE
    mov     [dest], eax
    inc     dword [lines]
    mov     eax, [insLen]
    add     [addr], eax
    add     [pos], eax
    jmp     .insnLoop

.fail:
    mov     [lines], 0
.done:
    mov     eax, [lines]
    ret
endp

;  Disassembly cache 

proc CodeFindIndex uses esi, address
    mov     esi, [codeCache]
    mov     ecx, [codeCount]
    xor     edx, edx
    mov     eax, [address]
.loop:
    cmp     edx, ecx
    jae     .none
    cmp     [esi + CE_ADDR], eax
    je      .found
    add     esi, CE_SIZE
    inc     edx
    jmp     .loop
.found:
    mov     eax, edx
    ret
.none:
    mov     eax, -1
    ret
endp

proc CodeRebuild, address
    mov     [codeCount], 0
    mov     [extUpFailed], 0
    stdcall BufGrow, codeCache, codeCap, CE_SIZE, CODE_INIT_LINES
    test    eax, eax
    jz      .endProc
    stdcall DecodeRegion, [address], 0, CODE_INIT_LINES, [codeCache]
    mov     [codeCount], eax
    test    eax, eax
    jz      .endProc
    stdcall CodeExtendUp
.endProc:
    xor     eax, eax
    ret
endp

proc CodeExtendUp uses ebx esi edi
    local k:DWORD

    cmp     [codeCount], 0
    je      .none
    mov     eax, [codeCache]
    mov     ebx, [eax + CE_ADDR]
    stdcall FindBackBase, ebx
    test    eax, eax
    jz      .none
    stdcall DecodeRegion, eax, ebx, STAGE_LINES, [stageBuf]
    test    eax, eax
    jz      .none
    mov     [k], eax

    mov     ecx, CODE_CACHE_LINES
    sub     ecx, [k]
    cmp     [codeCount], ecx
    jbe     @F
    mov     [codeCount], ecx
@@:
    mov     eax, [codeCount]
    add     eax, [k]
    stdcall BufGrow, codeCache, codeCap, CE_SIZE, eax
    test    eax, eax
    jz      .none
    mov     ecx, [codeCount]
    imul    ecx, CE_SIZE / 4
    mov     esi, [codeCache]
    mov     eax, [k]
    imul    eax, CE_SIZE
    lea     edi, [esi + eax]
    lea     esi, [esi + ecx * 4 - 4]
    lea     edi, [edi + ecx * 4 - 4]
    std
    rep     movsd
    cld

    mov     esi, [stageBuf]
    mov     edi, [codeCache]
    mov     ecx, [k]
    imul    ecx, CE_SIZE / 4
    rep     movsd

    mov     eax, [k]
    add     [codeCount], eax
    ret

.none:
    mov     [extUpFailed], 1
    xor     eax, eax
    ret
endp

proc CodeExtendDown
    cmp     [codeCount], 0
    je      .none
    mov     eax, [codeCount]
    add     eax, CODE_DOWN_LINES
    cmp     eax, CODE_CACHE_LINES
    ja      .full
    stdcall BufGrow, codeCache, codeCap, CE_SIZE, eax
    test    eax, eax
    jz      .none

    mov     eax, [codeCount]
    dec     eax
    imul    eax, CE_SIZE
    add     eax, [codeCache]
    mov     ecx, [eax + CE_ADDR]
    add     ecx, [eax + CE_LEN]
    mov     edx, [codeCount]
    imul    edx, CE_SIZE
    add     edx, [codeCache]
    stdcall DecodeRegion, ecx, 0, CODE_DOWN_LINES, edx
    add     [codeCount], eax
    ret

.full:
    mov     eax, -1
    ret

.none:
    xor     eax, eax
    ret
endp

proc CodeVerifyEntry uses ebx esi edi, pEntry
    local cur[16]:BYTE

    mov     esi, [pEntry]
    mov     eax, [memEpoch]
    mov     [esi + CE_EPOCH], eax

    lea     edi, [cur]
    invoke  DbgReadMemory, [dbgSession], [esi + CE_ADDR], edi, [esi + CE_LEN]
    cmp     eax, [esi + CE_LEN]
    jne     .changed

    mov     ecx, [esi + CE_LEN]
    lea     esi, [esi + CE_BYTES]
    cld
    repe    cmpsb
    je      .same

.changed:
    test    dword [extPending], PENDING_REBUILD
    jnz     .same
    or      dword [extPending], PENDING_REBUILD
    invoke  PostMessageW, [hMainWnd], WM_DBG_REBUILD, 0, 0

.same:
    xor     eax, eax
    ret
endp

;  Disassembly view 

proc DisasmShowAt uses ebx esi, address, ctx
    stdcall CodeFindIndex, [address]
    cmp     eax, -1
    jne     .have
    stdcall CodeRebuild, [address]
    stdcall CodeFindIndex, [address]
    cmp     eax, -1
    jne     .have
    invoke  SendMessageW, [hDisasmList], LVX_SETITEMCOUNT, [codeCount], 0
    jmp     .endProc

.have:
    mov     ebx, eax
    invoke  SendMessageW, [hDisasmList], LVX_GETITEMCOUNT, 0, 0
    cmp     eax, [codeCount]
    je      @F
    invoke  SendMessageW, [hDisasmList], LVX_SETITEMCOUNT, [codeCount], 0
@@:
    invoke  SendMessageW, [hDisasmList], LVX_GETTOPINDEX, 0, 0
    mov     esi, eax
    invoke  SendMessageW, [hDisasmList], LVX_GETCOUNTPERPAGE, 0, 0
    add     eax, esi
    dec     eax
    cmp     ebx, esi
    jb      .scroll
    cmp     ebx, eax
    jbe     .redraw
.scroll:
    mov     esi, ebx
    sub     esi, [ctx]
    jns     @F
    xor     esi, esi
@@:
    invoke  SendMessageW, [hDisasmList], WM_SETREDRAW, FALSE, 0
    stdcall ListSetTop, [hDisasmList], esi
    invoke  SendMessageW, [hDisasmList], WM_SETREDRAW, TRUE, 0
.redraw:
    invoke  InvalidateRect, [hDisasmList], NULL, FALSE

.endProc:
    xor     eax, eax
    ret
endp

proc DisasmExtendUp uses ebx esi
    local selAddr:DWORD

    and     dword [extPending], not PENDING_UP
    cmp     [curUiState], DBG_UI_PAUSED
    jne     .endProc
    cmp     [codeCount], 0
    je      .endProc
    cmp     [extUpFailed], 0
    jne     .endProc
    invoke  SendMessageW, [hDisasmList], LVX_GETTOPINDEX, 0, 0
    cmp     eax, EXTEND_MARGIN
    jae     .endProc
    mov     ebx, eax

    stdcall GetListItemData, [hDisasmList]
    mov     [selAddr], eax

    stdcall CodeExtendUp
    test    eax, eax
    jz      .endProc
    mov     esi, eax

    invoke  SendMessageW, [hDisasmList], WM_SETREDRAW, FALSE, 0
    invoke  SendMessageW, [hDisasmList], LVX_SETITEMCOUNT, [codeCount], LVX_NOINVALIDATEALL + LVX_NOSCROLL
    lea     eax, [ebx + esi]
    stdcall ListSetTop, [hDisasmList], eax

    mov     eax, -1
    cmp     [selAddr], 0
    je      @F
    stdcall CodeFindIndex, [selAddr]
@@:
    stdcall ListSelect, [hDisasmList], eax
    invoke  SendMessageW, [hDisasmList], WM_SETREDRAW, TRUE, 0
    invoke  InvalidateRect, [hDisasmList], NULL, FALSE

.endProc:
    xor     eax, eax
    ret
endp

proc DisasmExtendDown uses ebx
    and     dword [extPending], not PENDING_DOWN
    cmp     [curUiState], DBG_UI_PAUSED
    jne     .endProc
    cmp     [codeCount], 0
    je      .endProc

    invoke  SendMessageW, [hDisasmList], LVX_GETTOPINDEX, 0, 0
    mov     ebx, eax
    invoke  SendMessageW, [hDisasmList], LVX_GETCOUNTPERPAGE, 0, 0
    add     eax, ebx
    add     eax, EXTEND_MARGIN
    cmp     eax, [codeCount]
    jb      .endProc

    stdcall CodeExtendDown
    cmp     eax, -1
    je      .rebuild
    test    eax, eax
    jz      .endProc
    invoke  SendMessageW, [hDisasmList], LVX_SETITEMCOUNT, [codeCount], LVX_NOINVALIDATEALL + LVX_NOSCROLL
    jmp     .endProc

.rebuild:
    cmp     ebx, [codeCount]
    jae     .endProc
    imul    eax, ebx, CE_SIZE
    add     eax, [codeCache]
    mov     ebx, [eax + CE_ADDR]
    mov     [codeCount], 0
    stdcall DisasmShowAt, ebx, 0

.endProc:
    xor     eax, eax
    ret
endp

proc DisasmRebuildView uses ebx esi
    local selAddr:DWORD

    and     dword [extPending], not PENDING_REBUILD
    cmp     [curUiState], DBG_UI_PAUSED
    jne     .endProc
    cmp     [codeCount], 0
    je      .endProc

    invoke  SendMessageW, [hDisasmList], LVX_GETTOPINDEX, 0, 0
    cmp     eax, [codeCount]
    jae     .endProc
    imul    ebx, eax, CE_SIZE
    add     ebx, [codeCache]
    mov     ebx, [ebx + CE_ADDR]

    stdcall GetListItemData, [hDisasmList]
    mov     [selAddr], eax

    mov     [codeCount], 0
    stdcall DisasmShowAt, ebx, 0

    cmp     [selAddr], 0
    je      .endProc
    stdcall CodeFindIndex, [selAddr]
    cmp     eax, -1
    je      .endProc
    stdcall ListSelect, [hDisasmList], eax

.endProc:
    xor     eax, eax
    ret
endp

;  Memory view 

proc MemEnsureChunk uses ebx esi, chunkIndex
    mov     ebx, [chunkIndex]
    mov     eax, [chunkEpoch]
    mov     ecx, [eax + ebx * 4]
    cmp     ecx, [memEpoch]
    je      .cached

    mov     esi, ebx
    shl     esi, 8
    mov     eax, [memData]
    add     eax, esi
    mov     ecx, [memCacheBase]
    add     ecx, esi
    invoke  DbgReadMemory, [dbgSession], ecx, eax, MEM_CHUNK
    xor     ecx, ecx
    cmp     eax, MEM_CHUNK
    sete    cl
    mov     eax, [chunkOk]
    mov     [eax + ebx], cl
    mov     eax, [chunkEpoch]
    mov     ecx, [memEpoch]
    mov     [eax + ebx * 4], ecx

.cached:
    mov     eax, [chunkOk]
    movzx   eax, byte [eax + ebx]
    ret
endp

proc MemoryShow uses ebx esi, address
    mov     ebx, [address]
    cmp     ebx, MEM_PRE_BYTES
    jb      @F
    sub     ebx, MEM_PRE_BYTES
@@:
    mov     [memCacheBase], ebx
    mov     esi, [address]
    sub     esi, ebx
    shr     esi, 4
    inc     dword [memEpoch]
    invoke  SendMessageW, [hMemoryList], LVX_SETITEMCOUNT, MEM_ROWS, 0
    stdcall ListSetTop, [hMemoryList], esi
    invoke  InvalidateRect, [hMemoryList], NULL, FALSE
    xor     eax, eax
    ret
endp

proc MemoryMaybeRecenter uses ebx esi
    and     dword [extPending], not PENDING_MEM
    cmp     [curUiState], DBG_UI_PAUSED
    jne     .endProc
    invoke  SendMessageW, [hMemoryList], LVX_GETITEMCOUNT, 0, 0
    test    eax, eax
    jz      .endProc
    invoke  SendMessageW, [hMemoryList], LVX_GETTOPINDEX, 0, 0
    mov     ebx, eax
    invoke  SendMessageW, [hMemoryList], LVX_GETCOUNTPERPAGE, 0, 0
    mov     esi, eax

    cmp     ebx, MEM_EDGE_ROWS
    jae     .checkBottom
    cmp     [memCacheBase], 0
    je      .endProc
    jmp     .recenter
.checkBottom:
    lea     eax, [ebx + esi + MEM_EDGE_ROWS]
    cmp     eax, MEM_ROWS
    jb      .endProc

.recenter:
    shl     ebx, 4
    add     ebx, [memCacheBase]
    mov     [memBase], ebx
    stdcall MemoryShow, ebx

.endProc:
    xor     eax, eax
    ret
endp

;  Stack and call frames 

proc StackLoad uses ebx, espValue
    mov     eax, [espValue]
    mov     [stackBase], eax
    mov     ebx, STACK_BYTES
.try:
    invoke  DbgReadMemory, [dbgSession], [espValue], [stackData], ebx
    cmp     eax, 4
    jae     .got
    shr     ebx, 1
    cmp     ebx, 64
    jae     .try
    xor     eax, eax
.got:
    shr     eax, 2
    mov     [stackRows], eax
    cmp     [stackMode], 0
    je      @F
    mov     eax, [frameCount]
@@:
    invoke  SendMessageW, [hStackList], LVX_SETITEMCOUNT, eax, 0
    invoke  InvalidateRect, [hStackList], NULL, FALSE
    xor     eax, eax
    ret
endp

proc BuildFrames uses ebx esi edi, pRegs
    local code[4]:BYTE
    local slot:DWORD
    local ebpv:DWORD
    local espv:DWORD
    local tmp:DWORD

    mov     esi, [pRegs]
    mov     eax, [esi + DbgRegisters.rEsp]
    mov     [espv], eax

    mov     [frameCount], 0
    stdcall BufGrow, framesData, frameCap, FRAME_ENTRY, 1
    test    eax, eax
    jz      .done
    mov     edi, [framesData]
    mov     eax, [esi + DbgRegisters.rEip]
    mov     [edi], eax
    mov     dword [edi + 4], 0
    mov     eax, [esi + DbgRegisters.rEbp]
    mov     [edi + 8], eax
    mov     [frameCount], 1

    mov     dword [code], 0
    lea     edx, [code]
    invoke  DbgReadMemory, [dbgSession], [esi + DbgRegisters.rEip], edx, 2
    movzx   eax, byte [code]
    cmp     eax, 55h
    je      .atEntry
    cmp     eax, 0C3h
    je      .atEntry
    cmp     eax, 0C2h
    je      .atEntry
    cmp     eax, 8Bh
    jne     @F
    cmp     byte [code + 1], 0ECh
    je      .afterPush
@@:
    cmp     eax, 89h
    jne     .normal
    cmp     byte [code + 1], 0E5h
    je      .afterPush

.normal:
    mov     eax, [esi + DbgRegisters.rEbp]
    cmp     eax, [espv]
    jb      .done
    lea     ecx, [eax + 4]
    mov     [slot], ecx
    lea     edx, [tmp]
    stdcall ReadDword, eax, edx
    test    eax, eax
    jz      .done
    mov     eax, [tmp]
    mov     [ebpv], eax
    jmp     .loop

.atEntry:
    mov     eax, [espv]
    mov     [slot], eax
    mov     eax, [esi + DbgRegisters.rEbp]
    mov     [ebpv], eax
    jmp     .loop

.afterPush:
    mov     eax, [espv]
    add     eax, 4
    mov     [slot], eax
    lea     edx, [tmp]
    stdcall ReadDword, [espv], edx
    test    eax, eax
    jz      .done
    mov     eax, [tmp]
    mov     [ebpv], eax

.loop:
    mov     eax, [frameCount]
    cmp     eax, FRAME_LIMIT
    jae     .done
    inc     eax
    stdcall BufGrow, framesData, frameCap, FRAME_ENTRY, eax
    test    eax, eax
    jz      .done
    mov     eax, [slot]
    cmp     eax, [espv]
    jb      .done
    test    eax, 3
    jnz     .done
    lea     edx, [tmp]
    stdcall ReadDword, eax, edx
    test    eax, eax
    jz      .done
    mov     eax, [tmp]
    test    eax, eax
    jz      .done

    imul    edi, [frameCount], FRAME_ENTRY
    add     edi, [framesData]
    mov     [edi], eax
    mov     eax, [slot]
    mov     [edi + 4], eax
    mov     eax, [ebpv]
    mov     [edi + 8], eax
    inc     dword [frameCount]

    mov     ebx, [ebpv]
    mov     eax, [slot]
    add     eax, 4
    cmp     ebx, eax
    jb      .done
    test    ebx, 3
    jnz     .done
    mov     eax, ebx
    sub     eax, [espv]
    cmp     eax, STACK_WALK_LIMIT
    ja      .done
    lea     edx, [tmp]
    stdcall ReadDword, ebx, edx
    test    eax, eax
    jz      .done
    mov     eax, [tmp]
    cmp     eax, ebx
    jbe     .done
    lea     ecx, [ebx + 4]
    mov     [slot], ecx
    mov     [ebpv], eax
    jmp     .loop

.done:
    xor     eax, eax
    ret
endp

;  Modules 

proc ModulesStart, pPath
    mov     [moduleCount], 0
    stdcall ModuleAdd, 0, [pPath]
    ret
endp

proc ModuleAdd uses ebx esi edi, base, pPath
    mov     eax, [moduleCount]
    cmp     eax, MOD_LIMIT
    jae     .endProc
    inc     eax
    stdcall BufGrow, modulesData, moduleCap, MOD_SIZE, eax
    test    eax, eax
    jz      .endProc
    imul    edi, [moduleCount], MOD_SIZE
    add     edi, [modulesData]
    mov     eax, [base]
    mov     [edi], eax
    mov     dword [edi + 4], 0

    mov     esi, [pPath]
    mov     ebx, esi
.scan:
    movzx   eax, word [esi]
    test    eax, eax
    jz      .scanEnd
    cmp     eax, '\'
    je      .sep
    cmp     eax, '/'
    jne     .scanNext
.sep:
    lea     ebx, [esi + 2]
.scanNext:
    add     esi, 2
    jmp     .scan
.scanEnd:
    lea     edi, [edi + 8]
    mov     ecx, 23
.copy:
    movzx   eax, word [ebx]
    test    eax, eax
    jz      .copied
    mov     [edi], ax
    add     ebx, 2
    add     edi, 2
    dec     ecx
    jnz     .copy
.copied:
    mov     word [edi], 0
    inc     dword [moduleCount]
.endProc:
    xor     eax, eax
    ret
endp

proc ModuleRemove uses esi edi, base
    mov     esi, [modulesData]
    xor     edx, edx
.find:
    cmp     edx, [moduleCount]
    jae     .endProc
    mov     eax, [base]
    cmp     [esi], eax
    je      .found
    add     esi, MOD_SIZE
    inc     edx
    jmp     .find
.found:
    dec     dword [moduleCount]
    mov     ecx, [moduleCount]
    cmp     edx, ecx
    je      .endProc
    imul    eax, ecx, MOD_SIZE
    add     eax, [modulesData]
    mov     edi, esi
    mov     esi, eax
    mov     ecx, MOD_SIZE / 4
    cld
    rep     movsd
.endProc:
    xor     eax, eax
    ret
endp

proc ModuleLoadSize uses ebx esi edi, pEntry
    local hdr[256]:DWORD

    mov     esi, [pEntry]
    mov     dword [esi + 4], 1
    lea     edi, [hdr]
    invoke  DbgReadMemory, [dbgSession], [esi], edi, 1024
    cmp     eax, 1024
    jb      .endProc
    cmp     word [hdr], 5A4Dh
    jne     .endProc
    mov     eax, [hdr + 3Ch]
    cmp     eax, 1024 - 96
    ja      .endProc
    lea     ebx, [hdr]
    add     ebx, eax
    cmp     dword [ebx], 4550h
    jne     .endProc
    mov     eax, [ebx + 50h]
    test    eax, eax
    jz      .endProc
    mov     [esi + 4], eax
.endProc:
    xor     eax, eax
    ret
endp

proc ModuleFind uses ebx esi, address
    xor     ebx, ebx
    mov     esi, [modulesData]
.next:
    cmp     ebx, [moduleCount]
    jae     .none
    cmp     dword [esi], 0
    jne     .haveBase
    invoke  DbgGetBaseAddress, [dbgSession]
    test    eax, eax
    jz      .skip
    mov     [esi], eax
.haveBase:
    mov     eax, [address]
    sub     eax, [esi]
    jb      .skip
    cmp     dword [esi + 4], 0
    jne     .sizeKnown
    stdcall ModuleLoadSize, esi
.sizeKnown:
    mov     eax, [address]
    sub     eax, [esi]
    cmp     eax, [esi + 4]
    jb      .found
.skip:
    add     esi, MOD_SIZE
    inc     ebx
    jmp     .next
.found:
    mov     eax, esi
    ret
.none:
    xor     eax, eax
    ret
endp

proc FormatLocation uses ebx, pc, pOut
    stdcall ModuleFind, [pc]
    test    eax, eax
    jz      .none
    mov     ebx, eax
    mov     ecx, [pc]
    sub     ecx, [ebx]
    lea     edx, [ebx + 8]
    cinvoke wsprintfW, [pOut], locFormat, edx, ecx
    jmp     .endProc
.none:
    cinvoke wsprintfW, [pOut], unknownLoc
.endProc:
    xor     eax, eax
    ret
endp
