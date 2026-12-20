;  Editing registers and memory 

; The register of the selected row of the registers list: 0..15 a register, REG_COUNT the
; FLAGS row, -1 nothing or a separator. The index is kept in the item data of the row.
proc SelectedRegister
    invoke  SendMessageW, [hRegistersList], LB_GETCURSEL, 0, 0
    cmp     eax, -1
    je      .endProc
    invoke  SendMessageW, [hRegistersList], LB_GETITEMDATA, eax, 0
.endProc:
    ret
endp


; Double click on a register in the registers list.
proc EditSelectedRegister uses ebx esi edi
    local regs:DbgRegisters

    cmp     [curUiState], DBG_UI_PAUSED
    jne     .endProc
    stdcall SelectedRegister
    cmp     eax, REG_COUNT                  ; the FLAGS row edits EFL
    jne     @F
    mov     eax, REG_INDEX_EFL
@@:
    cmp     eax, EDITABLE_REGS              ; also rejects -1 and the segment registers
    jae     .endProc
    mov     [regEditIndex], eax

    lea     edi, [regs]
    invoke  DbgGetRegisters, [dbgSession], edi
    test    eax, eax
    jz      .endProc

    mov     eax, [regEditIndex]
    mov     edx, [regTable + eax * 8 + 4]
    mov     ecx, [edi + edx]
    mov     [regEditValue], ecx

    invoke  DialogBoxParamW, [wc.hInstance], IDD_EDIT_REG, [hMainWnd], EditRegDlgProc, 0
    cmp     eax, 1
    jne     .endProc

    mov     eax, [regEditIndex]
    mov     edx, [regTable + eax * 8 + 4]
    mov     ecx, [regEditValue]
    mov     [edi + edx], ecx
    invoke  DbgSetRegisters, [dbgSession], edi
    test    eax, eax
    jz      .failed

    xor     eax, eax                        ; a changed EIP moves the disassembly view
    cmp     [regEditIndex], REG_INDEX_EIP
    sete    al
    stdcall RefreshPanels, eax
    jmp     .endProc

.failed:
    invoke  MessageBoxW, [hMainWnd], registerFailedText, windowTitle, MB_OK + MB_ICONERROR
.endProc:
    xor     eax, eax
    ret
endp


proc EditRegDlgProc uses ebx, hwnd, uMsg, wParam, lParam
    local buf[40]:WORD
    local value:DWORD

    cmp     [uMsg], WM_INITDIALOG
    je      .init
    cmp     [uMsg], WM_COMMAND
    je      .command
    xor     eax, eax
    jmp     .endProc

.init:
    mov     eax, [regEditIndex]
    invoke  SetDlgItemTextW, [hwnd], IDC_EDIT_LABEL, [regTable + eax * 8]
    invoke  SendDlgItemMessageW, [hwnd], IDC_EDIT_VALUE, EDITX_LIMITTEXT, 8, 0
    stdcall InstallHexFilter, [hwnd], IDC_EDIT_VALUE
    lea     ebx, [buf]
    cinvoke wsprintfW, ebx, addrFormat, [regEditValue]
    invoke  SetDlgItemTextW, [hwnd], IDC_EDIT_VALUE, ebx
    invoke  SendDlgItemMessageW, [hwnd], IDC_EDIT_VALUE, EM_SETSEL, 0, -1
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
    invoke  GetDlgItemTextW, [hwnd], IDC_EDIT_VALUE, ebx, 40
    lea     ecx, [value]
    stdcall ParseHex, ebx, ecx
    test    eax, eax
    jnz     .valid
    invoke  MessageBoxW, [hwnd], invalidValueText, windowTitle, MB_OK + MB_ICONWARNING
    mov     eax, TRUE
    jmp     .endProc
.valid:
    mov     eax, [value]
    mov     [regEditValue], eax
    invoke  EndDialog, [hwnd], 1
    mov     eax, TRUE
    jmp     .endProc

.cancel:
    invoke  EndDialog, [hwnd], 0
    mov     eax, TRUE
.endProc:
    ret
endp


; Edit bytes of the selected row of the disassembly list (one instruction)
; or of the memory list (16 bytes). Also called for a double click on the memory list.
proc EditBytesOf uses ebx, hList
    cmp     [curUiState], DBG_UI_PAUSED
    jne     .endProc
    mov     eax, [hList]
    cmp     eax, [hDisasmList]
    je      .list
    cmp     eax, [hMemoryList]
    jne     .endProc
.list:
    stdcall GetListItemData, [hList]
    test    eax, eax
    jz      .endProc
    mov     [editAddr], eax
    mov     [editLen], 16

    mov     eax, [hList]
    cmp     eax, [hDisasmList]
    jne     .read
    stdcall CodeFindIndex, [editAddr]
    cmp     eax, -1
    je      .endProc
    imul    eax, eax, CE_SIZE
    add     eax, [codeCache]
    mov     ecx, [eax + CE_LEN]
    mov     [editLen], ecx

.read:
    invoke  DbgReadMemory, [dbgSession], [editAddr], editBytes, [editLen]
    cmp     eax, [editLen]
    jne     .endProc

    invoke  DialogBoxParamW, [wc.hInstance], IDD_EDIT_BYTES, [hMainWnd], EditBytesDlgProc, 0
    cmp     eax, 1
    jne     .endProc

    invoke  DbgWriteMemory, [dbgSession], [editAddr], editBytes, [editLen]
    cmp     eax, [editLen]
    jne     .failed
    stdcall RefreshPanels, 0
    jmp     .endProc

.failed:
    invoke  MessageBoxW, [hMainWnd], writeFailedText, windowTitle, MB_OK + MB_ICONERROR
.endProc:
    xor     eax, eax
    ret
endp


; The command from the context menu works on the list that has the focus.
proc EditBytesAction, cmd
    invoke  GetFocus
    stdcall EditBytesOf, eax
    xor     eax, eax
    ret
endp


proc EditBytesDlgProc uses ebx esi edi, hwnd, uMsg, wParam, lParam
    local addrBuf[16]:WORD
    local hexBuf[EDIT_HEX_CHARS]:WORD
    local value:DWORD

    cmp     [uMsg], WM_INITDIALOG
    je      .init
    cmp     [uMsg], WM_COMMAND
    je      .command
    xor     eax, eax
    jmp     .endProc

.init:
    invoke  SendDlgItemMessageW, [hwnd], IDC_EDIT_ADDR, EDITX_LIMITTEXT, 8, 0
    invoke  SendDlgItemMessageW, [hwnd], IDC_EDIT_HEX, EDITX_LIMITTEXT, EDIT_MAX_BYTES * 3 - 1, 0
    stdcall InstallHexFilter, [hwnd], IDC_EDIT_ADDR
    stdcall InstallHexFilter, [hwnd], IDC_EDIT_HEX
    lea     ebx, [addrBuf]
    cinvoke wsprintfW, ebx, addrFormat, [editAddr]
    invoke  SetDlgItemTextW, [hwnd], IDC_EDIT_ADDR, ebx

    lea     edi, [hexBuf]
    mov     word [edi], 0
    cmp     [editLen], 0
    je      @F
    stdcall HexBytes, edi, editBytes, [editLen]
    mov     word [eax - 2], 0               ; remove the last space
@@:
    invoke  SetDlgItemTextW, [hwnd], IDC_EDIT_HEX, edi
    invoke  SendDlgItemMessageW, [hwnd], IDC_EDIT_HEX, EM_SETSEL, 0, -1
    invoke  GetDlgItem, [hwnd], IDC_EDIT_HEX
    invoke  SetFocus, eax
    xor     eax, eax                        ; the focus is set here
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
    lea     ebx, [addrBuf]
    invoke  GetDlgItemTextW, [hwnd], IDC_EDIT_ADDR, ebx, 16
    lea     ecx, [value]
    stdcall ParseHex, ebx, ecx
    test    eax, eax
    jnz     @F
    invoke  MessageBoxW, [hwnd], invalidAddressText, windowTitle, MB_OK + MB_ICONWARNING
    mov     eax, TRUE
    jmp     .endProc
@@:
    lea     edi, [hexBuf]
    invoke  GetDlgItemTextW, [hwnd], IDC_EDIT_HEX, edi, EDIT_HEX_CHARS
    stdcall ParseByteList, edi, editBytes, EDIT_MAX_BYTES
    test    eax, eax
    jnz     .valid
    invoke  MessageBoxW, [hwnd], invalidBytesText, windowTitle, MB_OK + MB_ICONWARNING
    mov     eax, TRUE
    jmp     .endProc
.valid:
    mov     [editLen], eax
    mov     eax, [value]
    mov     [editAddr], eax
    invoke  EndDialog, [hwnd], 1
    mov     eax, TRUE
    jmp     .endProc

.cancel:
    invoke  EndDialog, [hwnd], 0
    mov     eax, TRUE
.endProc:
    ret
endp


; Parses "AA 0F 3" into bytes. Returns the number of bytes, 0 for an empty or invalid text.
proc ParseByteList uses ebx esi edi, pText, pOut, maxCount
    mov     esi, [pText]
    mov     edi, [pOut]
    xor     ebx, ebx
.skip:
    movzx   eax, word [esi]
    cmp     eax, ' '
    jne     .token
    add     esi, 2
    jmp     .skip
.token:
    test    eax, eax
    jz      .end
    xor     ecx, ecx
    xor     edx, edx
.digit:
    movzx   eax, word [esi]
    cmp     eax, '0'
    jb      .tokenEnd
    cmp     eax, '9'
    jbe     .num
    or      eax, 20h
    cmp     eax, 'a'
    jb      .tokenEnd
    cmp     eax, 'f'
    ja      .tokenEnd
    sub     eax, 'a' - 10
    jmp     .acc
.num:
    sub     eax, '0'
.acc:
    inc     ecx
    cmp     ecx, 2
    ja      .bad
    shl     edx, 4
    or      edx, eax
    add     esi, 2
    jmp     .digit
.tokenEnd:
    test    ecx, ecx
    jz      .bad
    movzx   eax, word [esi]
    test    eax, eax
    jz      @F
    cmp     eax, ' '
    jne     .bad
@@:
    cmp     ebx, [maxCount]
    jae     .bad
    mov     [edi + ebx], dl
    inc     ebx
    jmp     .skip
.end:
    mov     eax, ebx
    ret
.bad:
    xor     eax, eax
    ret
endp


;  Input filter of the edit fields 

; The edit fields accept only hex digits. The field with the bytes also accepts spaces.
; Pasted text is not filtered here; it is checked when OK is pressed.
proc HexFilterProc, hwnd, uMsg, wParam, lParam
    cmp     [uMsg], WM_CHAR
    jne     .pass
    mov     eax, [wParam]
    cmp     eax, 20h
    jb      .pass                           ; Backspace, Ctrl+C, Ctrl+V and the other controls
    je      .space
    cmp     eax, '0'
    jb      .reject
    cmp     eax, '9'
    jbe     .pass
    or      eax, 20h
    cmp     eax, 'a'
    jb      .reject
    cmp     eax, 'f'
    jbe     .pass
.reject:
    invoke  MessageBeep, 0
    xor     eax, eax
    ret
.space:
    invoke  GetDlgCtrlID, [hwnd]
    cmp     eax, IDC_EDIT_HEX
    jne     .reject
.pass:
    invoke  CallWindowProcW, [editOldProc], [hwnd], [uMsg], [wParam], [lParam]
    ret
endp

proc InstallHexFilter, hDlg, id
    invoke  GetDlgItem, [hDlg], [id]
    invoke  SetWindowLongW, eax, EDITX_GWL_WNDPROC, HexFilterProc
    mov     [editOldProc], eax
    xor     eax, eax
    ret
endp


;  Registers: menu, follow, flags 

proc RegEditAction, cmd
    stdcall EditSelectedRegister
    xor     eax, eax
    ret
endp

proc RegFollowDisasmAction, cmd
    stdcall RegisterFollow, TRUE
    xor     eax, eax
    ret
endp

proc RegFollowMemoryAction, cmd
    stdcall RegisterFollow, FALSE
    xor     eax, eax
    ret
endp

; Goes to the address that the selected register holds (EAX..EIP).
proc RegisterFollow uses ebx edi, toDisasm
    local regs:DbgRegisters

    cmp     [curUiState], DBG_UI_PAUSED
    jne     .endProc
    stdcall SelectedRegister
    cmp     eax, REG_INDEX_EIP
    ja      .endProc                        ; also rejects -1
    mov     ebx, eax
    lea     edi, [regs]
    invoke  DbgGetRegisters, [dbgSession], edi
    test    eax, eax
    jz      .endProc
    mov     edx, [regTable + ebx * 8 + 4]
    mov     eax, [edi + edx]
    test    eax, eax
    jz      .endProc
    cmp     [toDisasm], 0
    je      .memory
    stdcall DisasmGoto, eax
    jmp     .endProc
.memory:
    stdcall MemoryGoto, eax
.endProc:
    xor     eax, eax
    ret
endp

; Flips one flag of EFLAGS. index is the position in flagBits.
proc ToggleFlag uses edi, index
    local regs:DbgRegisters

    cmp     [curUiState], DBG_UI_PAUSED
    jne     .endProc
    lea     edi, [regs]
    invoke  DbgGetRegisters, [dbgSession], edi
    test    eax, eax
    jz      .endProc
    mov     ecx, [index]
    movzx   ecx, byte [flagBits + ecx]
    mov     eax, 1
    shl     eax, cl
    xor     [edi + DbgRegisters.rEflags], eax
    invoke  DbgSetRegisters, [dbgSession], edi
    test    eax, eax
    jz      .endProc
    stdcall RefreshPanels, 0
.endProc:
    xor     eax, eax
    ret
endp

; Context menu of the registers list. A general register gets Edit and Follow,
; the FLAGS row gets one checked item per flag.
proc ShowRegisterMenu uses ebx esi edi, hwnd, lParam
    local pt:POINT
    local ptc:POINT
    local regs:DbgRegisters

    cmp     [curUiState], DBG_UI_PAUSED
    jne     .none

    mov     eax, [lParam]
    cmp     eax, -1
    jne     .coords
    lea     eax, [pt]
    invoke  GetCursorPos, eax
    jmp     .gotPoint
.coords:
    movsx   ecx, ax
    mov     [pt.x], ecx
    sar     eax, 16
    mov     [pt.y], eax

.gotPoint:
    mov     eax, [pt.x]
    mov     [ptc.x], eax
    mov     eax, [pt.y]
    mov     [ptc.y], eax
    lea     eax, [ptc]
    invoke  ScreenToClient, [hRegistersList], eax
    mov     eax, [ptc.y]
    shl     eax, 16
    mov     ecx, [ptc.x]
    and     ecx, 0FFFFh
    or      eax, ecx
    invoke  SendMessageW, [hRegistersList], LB_ITEMFROMPOINT, 0, eax
    test    eax, 0FFFF0000h                 ; the point is below the last item
    jnz     .none
    movzx   esi, ax
    invoke  SendMessageW, [hRegistersList], LB_SETCURSEL, esi, 0
    invoke  SetFocus, [hRegistersList]
    stdcall SelectedRegister
    mov     esi, eax
    cmp     esi, -1                         ; a separator
    je      .none

    invoke  CreatePopupMenu
    test    eax, eax
    jz      .none
    mov     ebx, eax

    cmp     esi, REG_COUNT
    je      .flags
    cmp     esi, REG_INDEX_EIP
    jbe     .general
    cmp     esi, REG_INDEX_EFL
    je      .editOnly
    jmp     .destroy                        ; segment registers

.general:
    mov     edi, regMenuTable
    jmp     .addLoop
.editOnly:
    mov     edi, regEditMenuTable
.addLoop:
    mov     eax, [edi]
    test    eax, eax
    jz      .show
    invoke  AppendMenuW, ebx, MF_STRING, eax, [edi + 4]
    add     edi, 8
    jmp     .addLoop

.flags:
    lea     edi, [regs]
    invoke  DbgGetRegisters, [dbgSession], edi
    test    eax, eax
    jz      .destroy
    xor     esi, esi
.flagLoop:
    movzx   ecx, byte [flagBits + esi]
    mov     edx, [regs.rEflags]
    shr     edx, cl
    and     edx, 1
    mov     eax, MF_STRING
    test    edx, edx
    jz      @F
    or      eax, MF_CHECKED
@@:
    cmp     esi, FLAG_TF_INDEX              ; TF and IF cannot be changed
    je      .gray
    cmp     esi, FLAG_IF_INDEX
    jne     .addFlag
.gray:
    or      eax, MF_GRAYED
.addFlag:
    lea     edx, [esi + IDM_REG_FLAG_FIRST]
    invoke  AppendMenuW, ebx, eax, edx, [flagMenuTable + esi * 4]
    inc     esi
    cmp     esi, FLAG_COUNT
    jb      .flagLoop
    invoke  AppendMenuW, ebx, MF_SEPARATOR, 0, 0
    invoke  AppendMenuW, ebx, MF_STRING, IDM_REG_EDIT, ctxRegEditEfl

.show:
    invoke  TrackPopupMenu, ebx, TPM_RIGHTBUTTON, [pt.x], [pt.y], 0, [hwnd], NULL
.destroy:
    invoke  DestroyMenu, ebx
.none:
    mov     eax, TRUE
    ret
endp