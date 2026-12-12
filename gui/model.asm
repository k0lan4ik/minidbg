proc ModelInit uses ebx
    invoke  GetProcessHeap
    mov     ebx, eax

    invoke  HeapAlloc, ebx, 8, CODE_CACHE_LINES * CE_SIZE
    test    eax, eax
    jz      .fail
    mov     [codeCache], eax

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


proc ResetModel
    mov     [codeCount], 0
    mov     [extUpFailed], 0
    mov     [extPending], 0
    mov     [stackRows], 0
    inc     dword [memEpoch]
    invoke  SendMessageW, [hDisasmList], LVX_SETITEMCOUNT, 0, 0
    invoke  SendMessageW, [hMemoryList], LVX_SETITEMCOUNT, 0, 0
    invoke  SendMessageW, [hStackList], LVX_SETITEMCOUNT, 0, 0
    xor     eax, eax
    ret
endp


proc InitListView uses edi, hList, colWidth
    local col[8]:DWORD

    invoke  SendMessageW, [hList], LVX_SETEXTSTYLE, 0, LVX_EX_STYLE
    lea     edi, [col]
    mov     ecx, 8
    xor     eax, eax
    cld
    rep     stosd
    mov     dword [col], 2
    mov     eax, [colWidth]
    mov     [col + 8], eax
    lea     eax, [col]
    invoke  SendMessageW, [hList], LVX_INSERTCOLUMNW, 0, eax
    xor     eax, eax
    ret
endp


proc ListSelect uses edi, hList, idx
    local item[12]:DWORD

    lea     edi, [item]
    mov     ecx, 12
    xor     eax, eax
    cld
    rep     stosd

    mov     dword [item + 16], LVX_SELECTED
    lea     eax, [item]
    invoke  SendMessageW, [hList], LVX_SETITEMSTATE, -1, eax

    cmp     [idx], 0
    jl      .endProc
    mov     dword [item + 12], LVX_SELECTED + LVX_FOCUSED
    mov     dword [item + 16], LVX_SELECTED + LVX_FOCUSED
    lea     eax, [item]
    invoke  SendMessageW, [hList], LVX_SETITEMSTATE, [idx], eax

.endProc:
    xor     eax, eax
    ret
endp


proc ListSetTop uses ebx esi, hList, idx
    invoke  SendMessageW, [hList], LVX_GETITEMCOUNT, 0, 0
    test    eax, eax
    jz      .endProc
    mov     esi, eax

    mov     eax, [idx]
    cmp     eax, esi
    jb      @F
    lea     eax, [esi - 1]
    mov     [idx], eax
@@:
    invoke  SendMessageW, [hList], LVX_GETCOUNTPERPAGE, 0, 0
    mov     ebx, [idx]
    add     ebx, eax
    dec     ebx
    cmp     ebx, esi
    jb      @F
    lea     ebx, [esi - 1]
@@:
    invoke  SendMessageW, [hList], LVX_ENSUREVISIBLE, ebx, FALSE
    invoke  SendMessageW, [hList], LVX_ENSUREVISIBLE, [idx], FALSE

.endProc:
    xor     eax, eax
    ret
endp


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
    mov     ecx, 32
    rep     movsd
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
    jb      .redraw
.scroll:
    mov     eax, ebx
    sub     eax, [ctx]
    jns     @F
    xor     eax, eax
@@:
    stdcall ListSetTop, [hDisasmList], eax
.redraw:
    invoke  InvalidateRect, [hDisasmList], NULL, FALSE

.endProc:
    xor     eax, eax
    ret
endp


proc DisasmExtendUp uses ebx esi
    local selAddr:DWORD

    and     dword [extPending], 0FFFFFFFEh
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
    and     dword [extPending], 0FFFFFFFDh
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


proc MemoryMaybeRecenter uses ebx esi
    and     dword [extPending], 0FFFFFFFBh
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


proc FormatStackRow uses ebx esi edi, idx, pOut
    local ann[96]:WORD

    cmp     [stackMode], 0
    je      .raw
    stdcall FormatFrameRow, [idx], [pOut]
    jmp     .done

.raw:
    mov     edi, [pOut]
    mov     word [edi], 0
    mov     ebx, [idx]
    cmp     ebx, [stackRows]
    jae     .done
    mov     esi, [stackBase]
    lea     esi, [esi + ebx * 4]
    lea     ecx, [ann]
    stdcall FrameAnnotation, esi, ecx
    mov     eax, [stackData]
    mov     edx, [eax + ebx * 4]
    lea     ecx, [ann]
    cinvoke wsprintfW, edi, stackFormat, esi, edx, ecx

.done:
    xor     eax, eax
    ret
endp


proc FormatFrameRow uses ebx esi edi, idx, pOut
    local loc[48]:WORD

    mov     edi, [pOut]
    mov     word [edi], 0
    mov     ebx, [idx]
    cmp     ebx, [frameCount]
    jae     .endProc
    imul    esi, ebx, 12
    add     esi, frames
    lea     eax, [loc]
    stdcall FormatLocation, [esi], eax
    lea     eax, [loc]
    cinvoke wsprintfW, edi, frameFormat, ebx, [esi], [esi + 8], eax
.endProc:
    xor     eax, eax
    ret
endp


proc FrameAnnotation uses ebx esi edi, slotAddr, pOut
    local loc[48]:WORD

    mov     edi, [pOut]
    mov     word [edi], 0
    xor     ebx, ebx
.next:
    cmp     ebx, [frameCount]
    jae     .endProc
    imul    esi, ebx, 12
    add     esi, frames
    mov     eax, [slotAddr]
    cmp     [esi + 8], eax
    je      .base
    test    ebx, ebx
    jz      .skip
    cmp     [esi + 4], eax
    jne     .skip
    lea     eax, [loc]
    stdcall FormatLocation, [esi], eax
    lea     eax, [loc]
    cinvoke wsprintfW, edi, annRet, ebx, eax
    jmp     .endProc
.base:
    cinvoke wsprintfW, edi, annBase, ebx
    jmp     .endProc
.skip:
    inc     ebx
    jmp     .next
.endProc:
    xor     eax, eax
    ret
endp


proc ReadDword, address, pValue
    invoke  DbgReadMemory, [dbgSession], [address], [pValue], 4
    cmp     eax, 4
    sete    al
    movzx   eax, al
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

    mov     edi, frames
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
    cmp     [frameCount], FRAME_MAX
    jae     .done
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

    imul    edi, [frameCount], 12
    add     edi, frames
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


proc ModulesStart, pPath
    mov     [moduleCount], 0
    stdcall ModuleAdd, 0, [pPath]
    ret
endp


proc ModuleAdd uses ebx esi edi, base, pPath
    mov     eax, [moduleCount]
    cmp     eax, MOD_MAX
    jae     .endProc
    imul    edi, eax, MOD_SIZE
    add     edi, modules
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
    mov     esi, modules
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
    add     eax, modules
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
    mov     esi, modules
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


proc ToggleStackMode
    xor     dword [stackMode], 1
    stdcall UpdateViewMenu, [hMainWnd]
    cmp     [curUiState], DBG_UI_PAUSED
    jne     .endProc
    mov     eax, [stackRows]
    cmp     [stackMode], 0
    je      @F
    mov     eax, [frameCount]
@@:
    invoke  SendMessageW, [hStackList], LVX_SETITEMCOUNT, eax, 0
    invoke  InvalidateRect, [hStackList], NULL, FALSE
.endProc:
    xor     eax, eax
    ret
endp


proc FormatMemRow uses ebx esi edi, idx, pOut
    mov     edi, [pOut]
    mov     word [edi], 0
    mov     ebx, [idx]
    cmp     ebx, MEM_ROWS
    jae     .endProc
    shl     ebx, 4
    mov     eax, [memCacheBase]
    add     eax, ebx
    cinvoke wsprintfW, edi, dumpAddrFormat, eax
    lea     edi, [edi + eax * 2]

    mov     eax, ebx
    shr     eax, 8
    stdcall MemEnsureChunk, eax
    test    eax, eax
    jnz     .ok
    mov     dword [edi], 003F003Fh
    mov     word [edi + 4], 0
    jmp     .endProc

.ok:
    mov     esi, [memData]
    add     esi, ebx
    stdcall HexBytes, edi, esi, 16
    mov     edi, eax
    mov     word [edi], ' '
    add     edi, 2
    stdcall AsciiBytes, edi, esi, 16
    mov     word [eax], 0

.endProc:
    xor     eax, eax
    ret
endp


proc FormatCodeRow uses ebx esi edi, idx, pOut
    mov     edi, [pOut]
    mov     word [edi], 0
    mov     eax, [idx]
    cmp     eax, [codeCount]
    jae     .endProc
    imul    esi, eax, CE_SIZE
    add     esi, [codeCache]
    mov     eax, [esi + CE_EPOCH]
    cmp     eax, [memEpoch]
    je      @F
    stdcall CodeVerifyEntry, esi
@@:

    invoke  DbgIsBreakpoint, [dbgSession], [esi + CE_ADDR]
    mov     ebx, eax
    xor     edx, edx
    mov     ecx, [esi + CE_ADDR]
    cmp     ecx, [curEip]
    jne     @F
    mov     edx, 2
@@:
    test    ebx, ebx
    jz      @F
    inc     edx
@@:
    mov     edx, [codeFormatTable + edx * 4]
    cinvoke wsprintfW, edi, edx, [esi + CE_ADDR]
    lea     edi, [edi + eax * 2]

    mov     ebx, [esi + CE_LEN]
    cmp     ebx, 8
    jbe     @F
    mov     ebx, 8
@@:
    lea     eax, [esi + CE_BYTES]
    stdcall HexBytes, edi, eax, ebx
    mov     edi, eax

    mov     ecx, 8
    sub     ecx, ebx
    lea     ecx, [ecx + ecx * 2]
    mov     eax, ' '
.pad:
    test    ecx, ecx
    jz      .padDone
    mov     [edi], ax
    add     edi, 2
    dec     ecx
    jmp     .pad
.padDone:

    lea     esi, [esi + CE_TEXT]
    mov     ecx, 63
.copy:
    mov     ax, [esi]
    test    ax, ax
    jz      .copied
    mov     [edi], ax
    add     esi, 2
    add     edi, 2
    dec     ecx
    jnz     .copy
.copied:
    mov     word [edi], 0

.endProc:
    xor     eax, eax
    ret
endp


proc HandleListNotify uses ebx esi edi, pHdr
    local line[200]:WORD

    mov     esi, [pHdr]
    mov     ebx, [esi + 4]
    mov     eax, [esi + 8]
    cmp     eax, LVX_NOTIFY_GETDISPINFOW
    je      .dispInfo
    cmp     eax, LVX_NOTIFY_CACHEHINT
    je      .cacheHint
    cmp     eax, LVX_NOTIFY_DBLCLK
    jne     .endProc
    cmp     ebx, IDC_DISASM_LIST
    jne     .endProc
    stdcall ToggleBreakpointAtSelection
    jmp     .endProc

.dispInfo:
    test    dword [esi + 12], 1
    jz      .endProc
    cmp     dword [esi + 20], 0
    jne     .endProc
    lea     edi, [line]
    mov     eax, [esi + 16]
    cmp     ebx, IDC_DISASM_LIST
    je      .rowCode
    cmp     ebx, IDC_MEMORY_LIST
    je      .rowMemory
    cmp     ebx, IDC_STACK_LIST
    jne     .endProc
    stdcall FormatStackRow, eax, edi
    jmp     .copyOut
.rowCode:
    stdcall FormatCodeRow, eax, edi
    jmp     .copyOut
.rowMemory:
    stdcall FormatMemRow, eax, edi

.copyOut:
    mov     edx, [esi + 32]
    mov     ecx, [esi + 36]
    test    edx, edx
    jz      .endProc
    test    ecx, ecx
    jz      .endProc
    dec     ecx
    lea     edi, [line]
.copyLoop:
    mov     ax, [edi]
    test    ax, ax
    jz      .copyEnd
    test    ecx, ecx
    jz      .copyEnd
    mov     [edx], ax
    add     edi, 2
    add     edx, 2
    dec     ecx
    jmp     .copyLoop
.copyEnd:
    mov     word [edx], 0
    jmp     .endProc

.cacheHint:
    mov     ecx, [esi + 12]
    mov     edx, [esi + 16]
    cmp     ebx, IDC_DISASM_LIST
    je      .hintCode
    cmp     ebx, IDC_MEMORY_LIST
    jne     .endProc
    cmp     ecx, MEM_EDGE_ROWS
    jb      .hintMemory
    lea     eax, [edx + MEM_EDGE_ROWS]
    cmp     eax, MEM_ROWS
    jb      .endProc
.hintMemory:
    test    dword [extPending], 4
    jnz     .endProc
    or      dword [extPending], 4
    invoke  PostMessageW, [hMainWnd], WM_DBG_MEM, 0, 0
    jmp     .endProc

.hintCode:
    cmp     ecx, EXTEND_MARGIN
    jae     .hintDown
    cmp     [extUpFailed], 0
    jne     .hintDown
    test    dword [extPending], 1
    jnz     .hintDown
    or      dword [extPending], 1
    push    edx
    invoke  PostMessageW, [hMainWnd], WM_DBG_UP, 0, 0
    pop     edx
.hintDown:
    mov     eax, [codeCount]
    cmp     eax, EXTEND_MARGIN
    jbe     .endProc
    sub     eax, EXTEND_MARGIN
    cmp     edx, eax
    jb      .endProc
    test    dword [extPending], 2
    jnz     .endProc
    or      dword [extPending], 2
    invoke  PostMessageW, [hMainWnd], WM_DBG_DOWN, 0, 0

.endProc:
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
    test    dword [extPending], 8
    jnz     .same
    or      dword [extPending], 8
    invoke  PostMessageW, [hMainWnd], WM_DBG_REBUILD, 0, 0

.same:
    xor     eax, eax
    ret
endp


proc DisasmRebuildView uses ebx esi
    local selAddr:DWORD

    and     dword [extPending], 0FFFFFFF7h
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