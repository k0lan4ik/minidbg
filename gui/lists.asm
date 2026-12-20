;  List view setup 

proc InitListView uses ebx esi edi, hList, pColumns
    local col[8]:DWORD

    invoke  SendMessageW, [hList], LVX_SETEXTSTYLE, 0, LVX_EX_STYLE
    mov     esi, [pColumns]
    mov     ebx, [esi]
    add     esi, 4
    xor     edi, edi
.next:
    mov     dword [col], LVX_CF_TEXT + LVX_CF_WIDTH
    mov     dword [col + 4], 0
    mov     eax, [esi + 4]
    mov     [col + 8], eax
    mov     eax, [esi]
    mov     [col + 12], eax
    lea     eax, [col]
    invoke  SendMessageW, [hList], LVX_INSERTCOLUMNW, edi, eax
    add     esi, 8
    inc     edi
    cmp     edi, ebx
    jb      .next
    xor     eax, eax
    ret
endp

proc SetStackColumns uses ebx esi
    local col[8]:DWORD

    mov     esi, stackHeadersRaw
    cmp     [stackMode], 0
    je      @F
    mov     esi, stackHeadersFrames
@@:
    xor     ebx, ebx
.next:
    mov     dword [col], LVX_CF_TEXT
    mov     eax, [esi + ebx * 4]
    mov     [col + 12], eax
    lea     eax, [col]
    invoke  SendMessageW, [hStackList], LVX_SETCOLUMNW, ebx, eax
    inc     ebx
    cmp     ebx, 3
    jb      .next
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

;  Selection 

proc GetSelectedCodeAddress
    stdcall GetListItemData, [hDisasmList]
    ret
endp

proc GetListItemData uses ebx, hList
    invoke  SendMessageW, [hList], LVX_GETNEXTITEM, -1, LVX_SELECTED
    cmp     eax, -1
    je      .none
    mov     ebx, eax
    mov     eax, [hList]
    cmp     eax, [hDisasmList]
    je      .code
    cmp     eax, [hMemoryList]
    je      .memory
    cmp     eax, [hStackList]
    jne     .none
    cmp     [stackMode], 0
    jne     .frame
    cmp     ebx, [stackRows]
    jae     .none
    mov     eax, [stackData]
    mov     eax, [eax + ebx * 4]
    ret
.frame:
    cmp     ebx, [frameCount]
    jae     .none
    imul    ebx, ebx, FRAME_ENTRY
    add     ebx, [framesData]
    mov     eax, [ebx]
    ret
.memory:
    cmp     ebx, MEM_ROWS
    jae     .none
    shl     ebx, 4
    add     ebx, [memCacheBase]
    mov     eax, ebx
    ret
.code:
    cmp     ebx, [codeCount]
    jae     .none
    imul    ebx, ebx, CE_SIZE
    add     ebx, [codeCache]
    mov     eax, [ebx + CE_ADDR]
    ret
.none:
    xor     eax, eax
    ret
endp

;  Text helpers 

proc HexBytes uses esi edi, outBuf, src, count
    mov     edi, [outBuf]
    mov     esi, [src]
    mov     ecx, [count]
.loop:
    test    ecx, ecx
    jz      .endProc
    movzx   eax, byte [esi]
    inc     esi
    mov     edx, eax
    shr     edx, 4
    movzx   edx, byte [hexDigits + edx]
    mov     [edi], dx
    and     eax, 15
    movzx   eax, byte [hexDigits + eax]
    mov     [edi + 2], ax
    mov     word [edi + 4], ' '
    add     edi, 6
    dec     ecx
    jmp     .loop
.endProc:
    mov     eax, edi
    ret
endp

proc AsciiBytes uses esi edi, outBuf, src, count
    mov     edi, [outBuf]
    mov     esi, [src]
    mov     ecx, [count]
.loop:
    test    ecx, ecx
    jz      .endProc
    movzx   eax, byte [esi]
    inc     esi
    cmp     eax, 20h
    jb      .dot
    cmp     eax, 7Eh
    jbe     .store
.dot:
    mov     eax, '.'
.store:
    mov     [edi], ax
    add     edi, 2
    dec     ecx
    jmp     .loop
.endProc:
    mov     eax, edi
    ret
endp

;  Cell text 

proc FormatCodeCell uses ebx esi edi, row, col, pOut
    mov     edi, [pOut]
    mov     word [edi], 0
    mov     eax, [row]
    cmp     eax, [codeCount]
    jae     .endProc
    imul    esi, eax, CE_SIZE
    add     esi, [codeCache]

    mov     eax, [col]
    test    eax, eax
    jz      .marker
    cmp     eax, 1
    jne     .notAddress
    mov     eax, [esi + CE_EPOCH]
    cmp     eax, [memEpoch]
    je      @F
    stdcall CodeVerifyEntry, esi
@@:
    cinvoke wsprintfW, edi, addrFormat, [esi + CE_ADDR]
    jmp     .endProc

.marker:
    mov     ebx, [esi + CE_ADDR]
    invoke  DbgIsBreakpoint, [dbgSession], ebx
    xor     ecx, ecx
    test    eax, eax
    jz      @F
    mov     ecx, 2
@@:
    cmp     ebx, [curEip]
    jne     @F
    or      ecx, 1
@@:
    test    ecx, 1
    jz      @F
    mov     word [edi], 27A4h               ; current instruction
    add     edi, 2
@@:
    test    ecx, 2
    jz      @F
    mov     word [edi], 25CFh               ; breakpoint
    add     edi, 2
@@:
    mov     word [edi], 0
    jmp     .endProc

.notAddress:
    cmp     eax, 2
    jne     .text
    mov     ebx, [esi + CE_LEN]
    cmp     ebx, 8
    jbe     @F
    mov     ebx, 8
@@:
    lea     eax, [esi + CE_BYTES]
    stdcall HexBytes, edi, eax, ebx
    cmp     dword [esi + CE_LEN], 8
    jbe     .trim
    mov     dword [eax], 002E002Eh
    mov     word [eax + 4], 0
    jmp     .endProc
.trim:
    mov     word [eax - 2], 0
    jmp     .endProc

.text:
    lea     esi, [esi + CE_TEXT]
    mov     ecx, CE_TEXT_CHARS
.copy:
    movzx   eax, byte [esi]
    test    eax, eax
    jz      .copied
    mov     [edi], ax
    inc     esi
    add     edi, 2
    dec     ecx
    jnz     .copy
.copied:
    mov     word [edi], 0

.endProc:
    xor     eax, eax
    ret
endp

proc FormatMemCell uses ebx esi edi, row, col, pOut
    mov     edi, [pOut]
    mov     word [edi], 0
    mov     ebx, [row]
    cmp     ebx, MEM_ROWS
    jae     .endProc
    shl     ebx, 4

    mov     eax, [col]
    test    eax, eax
    jnz     .data
    mov     eax, [memCacheBase]
    add     eax, ebx
    cinvoke wsprintfW, edi, addrFormat, eax
    jmp     .endProc

.data:
    mov     eax, ebx
    shr     eax, 8
    stdcall MemEnsureChunk, eax
    test    eax, eax
    jnz     .valid
    mov     dword [edi], 003F003Fh
    mov     word [edi + 4], 0
    jmp     .endProc

.valid:
    mov     esi, [memData]
    add     esi, ebx
    cmp     [col], 1
    jne     .ascii
    stdcall HexBytes, edi, esi, 16
    mov     word [eax - 2], 0
    jmp     .endProc
.ascii:
    stdcall AsciiBytes, edi, esi, 16
    mov     word [eax], 0

.endProc:
    xor     eax, eax
    ret
endp

proc FormatStackCell uses ebx esi edi, row, col, pOut
    mov     edi, [pOut]
    mov     word [edi], 0
    mov     ebx, [row]
    cmp     [stackMode], 0
    jne     .frames

    cmp     ebx, [stackRows]
    jae     .endProc
    mov     esi, [stackBase]
    lea     esi, [esi + ebx * 4]
    mov     eax, [col]
    test    eax, eax
    jz      .slot
    cmp     eax, 1
    je      .value
    stdcall FrameAnnotation, esi, edi
    jmp     .endProc
.slot:
    cinvoke wsprintfW, edi, addrFormat, esi
    jmp     .endProc
.value:
    mov     eax, [stackData]
    mov     edx, [eax + ebx * 4]
    cinvoke wsprintfW, edi, addrFormat, edx
    jmp     .endProc

.frames:
    cmp     ebx, [frameCount]
    jae     .endProc
    imul    esi, ebx, FRAME_ENTRY
    add     esi, [framesData]
    mov     eax, [col]
    test    eax, eax
    jz      .frameBase
    cmp     eax, 1
    je      .framePc
    stdcall FormatLocation, [esi], edi
    jmp     .endProc
.frameBase:
    cinvoke wsprintfW, edi, frameBaseFormat, ebx, [esi + 8]
    jmp     .endProc
.framePc:
    cinvoke wsprintfW, edi, addrFormat, [esi]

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
    imul    esi, ebx, FRAME_ENTRY
    add     esi, [framesData]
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

;  List notifications 

proc HandleListNotify uses ebx esi edi, pHdr
    local line[200]:WORD

    mov     esi, [pHdr]
    mov     ebx, [esi + 4]
    mov     eax, [esi + 8]
    cmp     eax, LVX_NOTIFY_GETDISPINFOW
    je      .dispInfo
    cmp     eax, LVX_NOTIFY_CACHEHINT
    je      .cacheHint
    cmp     eax, LVX_NOTIFY_CUSTOMDRAW
    je      .customDraw
    cmp     eax, LVX_NOTIFY_DBLCLK
    jne     .done
    cmp     ebx, IDC_DISASM_LIST
    jne     .dblMemory
    stdcall ToggleBreakpointAtSelection, 0
    jmp     .done
.dblMemory:
    cmp     ebx, IDC_MEMORY_LIST
    jne     .done
    stdcall EditBytesOf, [hMemoryList]
    jmp     .done

.dispInfo:
    test    dword [esi + 12], LVX_IF_TEXT
    jz      .done
    lea     edi, [line]
    mov     eax, [esi + 16]
    mov     ecx, [esi + 20]
    cmp     ebx, IDC_DISASM_LIST
    je      .cellCode
    cmp     ebx, IDC_MEMORY_LIST
    je      .cellMemory
    cmp     ebx, IDC_STACK_LIST
    jne     .done
    stdcall FormatStackCell, eax, ecx, edi
    jmp     .copyOut
.cellCode:
    stdcall FormatCodeCell, eax, ecx, edi
    jmp     .copyOut
.cellMemory:
    stdcall FormatMemCell, eax, ecx, edi

.copyOut:
    mov     edx, [esi + 32]
    mov     ecx, [esi + 36]
    test    edx, edx
    jz      .done
    dec     ecx
    js      .done
    lea     edi, [line]
.copy:
    mov     ax, [edi]
    test    ax, ax
    jz      .copyEnd
    test    ecx, ecx
    jz      .copyEnd
    mov     [edx], ax
    add     edi, 2
    add     edx, 2
    dec     ecx
    jmp     .copy
.copyEnd:
    mov     word [edx], 0
    jmp     .done

.customDraw:
    cmp     ebx, IDC_DISASM_LIST
    jne     .done
    mov     ecx, [esi + 12]
    mov     eax, CDRF_NOTIFYITEMDRAW
    cmp     ecx, CDDS_PREPAINT
    je      .ret
    cmp     ecx, CDDS_ITEMPREPAINT
    jne     .done
    test    dword [esi + 40], CDIS_SELECTED
    jnz     .done
    mov     eax, [esi + 36]
    cmp     eax, [codeCount]
    jae     .done
    imul    eax, eax, CE_SIZE
    add     eax, [codeCache]
    mov     edi, [eax + CE_ADDR]
    invoke  DbgIsBreakpoint, [dbgSession], edi
    mov     ebx, eax
    mov     ecx, COLOR_ROW_BP
    test    ebx, ebx
    jnz     @F
    xor     ecx, ecx
@@:
    cmp     edi, [curEip]
    jne     @F
    mov     ecx, COLOR_ROW_EIP
    test    ebx, ebx
    jz      @F
    mov     ecx, COLOR_ROW_EIP_BP
@@:
    test    ecx, ecx
    jz      .done
    mov     [esi + 52], ecx
    mov     eax, CDRF_NEWFONT
    jmp     .ret

.cacheHint:
    mov     ecx, [esi + 12]
    mov     edx, [esi + 16]
    cmp     ebx, IDC_DISASM_LIST
    je      .hintCode
    cmp     ebx, IDC_MEMORY_LIST
    jne     .done
    cmp     ecx, MEM_EDGE_ROWS
    jb      .hintMemory
    lea     eax, [edx + MEM_EDGE_ROWS]
    cmp     eax, MEM_ROWS
    jb      .done
.hintMemory:
    test    dword [extPending], PENDING_MEM
    jnz     .done
    or      dword [extPending], PENDING_MEM
    invoke  PostMessageW, [hMainWnd], WM_DBG_MEM, 0, 0
    jmp     .done

.hintCode:
    cmp     ecx, EXTEND_MARGIN
    jae     .hintDown
    cmp     [extUpFailed], 0
    jne     .hintDown
    test    dword [extPending], PENDING_UP
    jnz     .hintDown
    or      dword [extPending], PENDING_UP
    push    edx
    invoke  PostMessageW, [hMainWnd], WM_DBG_UP, 0, 0
    pop     edx
.hintDown:
    mov     eax, [codeCount]
    cmp     eax, EXTEND_MARGIN
    jbe     .done
    sub     eax, EXTEND_MARGIN
    cmp     edx, eax
    jb      .done
    test    dword [extPending], PENDING_DOWN
    jnz     .done
    or      dword [extPending], PENDING_DOWN
    invoke  PostMessageW, [hMainWnd], WM_DBG_DOWN, 0, 0

.done:
    xor     eax, eax
.ret:
    ret
endp
