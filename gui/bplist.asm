
proc ShowBreakpointsDialog, cmd
    cmp     [curUiState], DBG_UI_PAUSED
    jne     .endProc
    invoke  DialogBoxParamW, [wc.hInstance], IDD_BREAKPOINTS, [hMainWnd], BpDlgProc, 0
    cmp     eax, 1
    jne     .endProc
    stdcall DisasmGoto, [bpGotoAddr]
.endProc:
    xor     eax, eax
    ret
endp


proc ToggleBreakEntry, cmd
    xor     dword [optBreakEntry], 1
    stdcall UpdateViewMenu, [hMainWnd]
    xor     eax, eax
    ret
endp


; Hardware breakpoint on the address of the selected row (the disassembly or the memory list)
; or on EIP. The type depends on the list: execute for the code, write for the data.
proc HwBreakpointAction uses ebx, cmd
    cmp     [curUiState], DBG_UI_PAUSED
    jne     .endProc
    invoke  GetFocus
    mov     ebx, eax
    mov     ecx, DBG_BP_HW_EXEC
    mov     edx, 1
    cmp     ebx, [hDisasmList]
    je      .selected
    mov     ecx, DBG_BP_HW_WRITE
    mov     edx, 4
    cmp     ebx, [hMemoryList]
    jne     .noList
.selected:
    push    ecx
    push    edx
    stdcall GetListItemData, ebx
    pop     edx
    pop     ecx
    test    eax, eax
    jnz     .open
.noList:
    mov     ecx, DBG_BP_HW_EXEC
    mov     edx, 1
    mov     eax, [curEip]
.open:
    stdcall AddHwBreakpoint, [hMainWnd], eax, ecx, edx
    invoke  InvalidateRect, [hDisasmList], NULL, FALSE
.endProc:
    xor     eax, eax
    ret
endp


;  list helpers 

proc ListAddRow uses edi, hList, row, pText
    local   item[9]:DWORD

    lea     edi, [item]
    mov     ecx, 9
    xor     eax, eax
    cld
    rep     stosd
    mov     dword [item], LVX_IF_TEXT
    mov     eax, [row]
    mov     [item + 4], eax
    mov     eax, [pText]
    mov     [item + 20], eax
    lea     eax, [item]
    invoke  SendMessageW, [hList], LVX_INSERTITEMW, 0, eax
    ret
endp


proc ListSetCell uses edi, hList, row, col, pText
    local   item[9]:DWORD

    lea     edi, [item]
    mov     ecx, 9
    xor     eax, eax
    cld
    rep     stosd
    mov     eax, [col]
    mov     [item + 8], eax
    mov     eax, [pText]
    mov     [item + 20], eax
    lea     eax, [item]
    invoke  SendMessageW, [hList], LVX_SETITEMTEXTW, [row], eax
    ret
endp


;  the breakpoints dialog 

; Fills the list with the breakpoints of the core: address, type, size and place.
; bpInfoData keeps the entries in the order of the rows.
proc FillBreakpointList uses ebx esi edi, hList
    local   text[16]:WORD
    local   loc[48]:WORD

    invoke  SendMessageW, [hList], LVX_DELETEALLITEMS, 0, 0
    mov     [bpInfoCount], 0
    invoke  DbgGetBreakpointCount, [dbgSession]
    test    eax, eax
    jz      .done
    stdcall BufGrow, bpInfoData, bpInfoCap, BP_INFO_SIZE, eax
    test    eax, eax
    jz      .done
    invoke  DbgGetBreakpoints, [dbgSession], [bpInfoData], [bpInfoCap]
    mov     [bpInfoCount], eax

    xor     ebx, ebx
.next:
    cmp     ebx, [bpInfoCount]
    jae     .done
    imul    edi, ebx, BP_INFO_SIZE
    add     edi, [bpInfoData]
    mov     esi, [edi + DbgBreakpointInfo.bpiAddress]

    lea     eax, [text]
    cinvoke wsprintfW, eax, addrFormat, esi
    lea     eax, [text]
    stdcall ListAddRow, [hList], ebx, eax

    mov     eax, [edi + DbgBreakpointInfo.bpiKind]
    mov     eax, [bpKindTable + eax * 4]
    stdcall ListSetCell, [hList], ebx, 1, eax

    cmp     [edi + DbgBreakpointInfo.bpiKind], DBG_BP_SOFTWARE
    je      @F
    lea     eax, [text]
    cinvoke wsprintfW, eax, sizeFormat, [edi + DbgBreakpointInfo.bpiSize]
    lea     eax, [text]
    stdcall ListSetCell, [hList], ebx, 2, eax
@@:
    lea     eax, [loc]
    stdcall FormatLocation, esi, eax
    lea     eax, [loc]
    stdcall ListSetCell, [hList], ebx, 3, eax

    inc     ebx
    jmp     .next
.done:
    xor     eax, eax
    ret
endp


; The index of the selected row, -1 if there is none.
proc BpSelectedIndex, hList
    invoke  SendMessageW, [hList], LVX_GETNEXTITEM, -1, LVX_SELECTED
    cmp     eax, [bpInfoCount]
    jb      @F
    mov     eax, -1
@@:
    ret
endp


proc BpRemoveEntry uses ebx, index
    imul    ebx, [index], BP_INFO_SIZE
    add     ebx, [bpInfoData]
    cmp     [ebx + DbgBreakpointInfo.bpiKind], DBG_BP_SOFTWARE
    jne     .hardware
    invoke  DbgToggleBreakpoint, [dbgSession], [ebx + DbgBreakpointInfo.bpiAddress]
    jmp     .endProc
.hardware:
    invoke  DbgRemoveHwBreakpoint, [dbgSession], [ebx + DbgBreakpointInfo.bpiAddress], \
            [ebx + DbgBreakpointInfo.bpiKind]
.endProc:
    xor     eax, eax
    ret
endp


proc BpDlgProc uses ebx esi, hwnd, uMsg, wParam, lParam
    cmp     [uMsg], WM_INITDIALOG
    je      .init
    cmp     [uMsg], WM_COMMAND
    je      .command
    cmp     [uMsg], WM_NOTIFY
    je      .notify
    xor     eax, eax
    jmp     .endProc

.init:
    invoke  GetDlgItem, [hwnd], IDC_BP_LIST
    mov     ebx, eax
    stdcall InitListView, ebx, columnsBp
    stdcall FillBreakpointList, ebx
    stdcall ListSelect, ebx, 0
    mov     eax, TRUE
    jmp     .endProc

.notify:
    mov     ecx, [lParam]
    cmp     dword [ecx + 4], IDC_BP_LIST
    jne     .ignore
    cmp     dword [ecx + 8], LVX_NOTIFY_DBLCLK
    je      .goto
.ignore:
    xor     eax, eax
    jmp     .endProc

.command:
    mov     eax, [wParam]
    and     eax, 0FFFFh
    cmp     eax, IDOK                       ; Go to
    je      .goto
    cmp     eax, IDC_BP_REMOVE
    je      .remove
    cmp     eax, IDC_BP_CLEAR
    je      .clear
    cmp     eax, IDC_BP_ADDHW
    je      .addHw
    cmp     eax, IDCANCEL
    je      .close
    xor     eax, eax
    jmp     .endProc

.goto:
    invoke  GetDlgItem, [hwnd], IDC_BP_LIST
    stdcall BpSelectedIndex, eax
    cmp     eax, -1
    je      .handled
    imul    eax, eax, BP_INFO_SIZE
    add     eax, [bpInfoData]
    mov     eax, [eax + DbgBreakpointInfo.bpiAddress]
    mov     [bpGotoAddr], eax
    invoke  EndDialog, [hwnd], 1
    jmp     .handled

.remove:
    invoke  GetDlgItem, [hwnd], IDC_BP_LIST
    mov     ebx, eax
    stdcall BpSelectedIndex, ebx
    mov     esi, eax
    cmp     esi, -1
    je      .handled
    stdcall BpRemoveEntry, esi
    stdcall FillBreakpointList, ebx
    mov     eax, [bpInfoCount]
    test    eax, eax
    jz      .refreshMain
    dec     eax
    cmp     esi, eax
    jbe     @F
    mov     esi, eax
@@:
    stdcall ListSelect, ebx, esi
    jmp     .refreshMain

.clear:
    xor     esi, esi
.clearLoop:
    cmp     esi, [bpInfoCount]
    jae     .cleared
    stdcall BpRemoveEntry, esi
    inc     esi
    jmp     .clearLoop
.cleared:
    invoke  GetDlgItem, [hwnd], IDC_BP_LIST
    stdcall FillBreakpointList, eax
    jmp     .refreshMain

.addHw:
    stdcall AddHwBreakpoint, [hwnd], [curEip], DBG_BP_HW_WRITE, 4
    invoke  GetDlgItem, [hwnd], IDC_BP_LIST
    stdcall FillBreakpointList, eax

.refreshMain:
    invoke  InvalidateRect, [hDisasmList], NULL, FALSE
    jmp     .handled

.close:
    invoke  EndDialog, [hwnd], 0
.handled:
    mov     eax, TRUE
.endProc:
    ret
endp


;  the hardware breakpoint dialog 

; Asks for the address, the type and the size and sets the breakpoint. Returns TRUE if it is set.
proc AddHwBreakpoint, hParent, address, kind, size
    mov     eax, [address]
    mov     [hwDlgAddr], eax
    mov     eax, [kind]
    mov     [hwDlgKind], eax
    mov     eax, [size]
    mov     [hwDlgSize], eax
    invoke  DialogBoxParamW, [wc.hInstance], IDD_HWBP, [hParent], HwDlgProc, 0
    cmp     eax, 1
    jne     .cancel
    invoke  DbgSetHwBreakpoint, [dbgSession], [hwDlgAddr], [hwDlgKind], [hwDlgSize]
    test    eax, eax
    jnz     .endProc
    invoke  MessageBoxW, [hParent], hwFailedText, windowTitle, MB_OK + MB_ICONERROR
.cancel:
    xor     eax, eax
.endProc:
    ret
endp


proc HwDlgProc uses ebx, hwnd, uMsg, wParam, lParam
    local   buf[16]:WORD
    local   value:DWORD

    cmp     [uMsg], WM_INITDIALOG
    je      .init
    cmp     [uMsg], WM_COMMAND
    je      .command
    xor     eax, eax
    jmp     .endProc

.init:
    invoke  SendDlgItemMessageW, [hwnd], IDC_HW_ADDR, EDITX_LIMITTEXT, 8, 0
    stdcall InstallHexFilter, [hwnd], IDC_HW_ADDR
    lea     ebx, [buf]
    cinvoke wsprintfW, ebx, addrFormat, [hwDlgAddr]
    invoke  SetDlgItemTextW, [hwnd], IDC_HW_ADDR, ebx
    invoke  SendDlgItemMessageW, [hwnd], IDC_HW_ADDR, EM_SETSEL, 0, -1

    mov     eax, [hwDlgKind]
    add     eax, IDC_HW_EXEC - DBG_BP_HW_EXEC
    invoke  CheckRadioButton, [hwnd], IDC_HW_EXEC, IDC_HW_ACCESS, eax
    mov     eax, IDC_HW_SIZE4
    cmp     [hwDlgSize], 4
    je      @F
    mov     eax, IDC_HW_SIZE2
    cmp     [hwDlgSize], 2
    je      @F
    mov     eax, IDC_HW_SIZE1
@@:
    invoke  CheckRadioButton, [hwnd], IDC_HW_SIZE1, IDC_HW_SIZE4, eax
    mov     eax, TRUE
    jmp     .endProc

.command:
    mov     eax, [wParam]
    and     eax, 0FFFFh
    cmp     eax, IDOK
    je      .ok
    cmp     eax, IDCANCEL
    je      .cancel
    xor     eax, eax
    jmp     .endProc

.ok:
    lea     ebx, [buf]
    invoke  GetDlgItemTextW, [hwnd], IDC_HW_ADDR, ebx, 16
    lea     ecx, [value]
    stdcall ParseHex, ebx, ecx
    test    eax, eax
    jnz     @F
    invoke  MessageBoxW, [hwnd], invalidAddressText, windowTitle, MB_OK + MB_ICONWARNING
    mov     eax, TRUE
    jmp     .endProc
@@:
    mov     ebx, DBG_BP_HW_EXEC
    invoke  IsDlgButtonChecked, [hwnd], IDC_HW_WRITE
    cmp     eax, BST_CHECKED
    jne     @F
    mov     ebx, DBG_BP_HW_WRITE
@@:
    invoke  IsDlgButtonChecked, [hwnd], IDC_HW_ACCESS
    cmp     eax, BST_CHECKED
    jne     @F
    mov     ebx, DBG_BP_HW_ACCESS
@@:
    mov     [hwDlgKind], ebx

    mov     ebx, 1                          ; an execution breakpoint is 1 byte
    cmp     [hwDlgKind], DBG_BP_HW_EXEC
    je      .sizeDone
    invoke  IsDlgButtonChecked, [hwnd], IDC_HW_SIZE2
    cmp     eax, BST_CHECKED
    jne     @F
    mov     ebx, 2
@@:
    invoke  IsDlgButtonChecked, [hwnd], IDC_HW_SIZE4
    cmp     eax, BST_CHECKED
    jne     .sizeDone
    mov     ebx, 4
.sizeDone:
    mov     [hwDlgSize], ebx

    lea     eax, [ebx - 1]
    test    eax, [value]
    jz      .aligned
    invoke  MessageBoxW, [hwnd], hwAlignText, windowTitle, MB_OK + MB_ICONWARNING
    mov     eax, TRUE
    jmp     .endProc
.aligned:
    mov     eax, [value]
    mov     [hwDlgAddr], eax
    invoke  EndDialog, [hwnd], 1
    mov     eax, TRUE
    jmp     .endProc

.cancel:
    invoke  EndDialog, [hwnd], 0
    mov     eax, TRUE
.endProc:
    ret
endp