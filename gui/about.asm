;  About dialog 

proc ActionAbout, cmd
    invoke  DialogBoxParamW, [wc.hInstance], IDD_ABOUT, [hMainWnd], AboutDlgProc, 0
    xor     eax, eax
    ret
endp


proc AboutDlgProc uses ebx, hwnd, uMsg, wParam, lParam
    local   buf[48]:WORD
    local   lf[92]:BYTE                     ; LOGFONTW

    cmp     [uMsg], WM_INITDIALOG
    je      .init
    cmp     [uMsg], WM_COMMAND
    je      .command
    cmp     [uMsg], WM_CTLCOLORSTATIC
    je      .color
    cmp     [uMsg], WM_SETCURSOR
    je      .cursor
    cmp     [uMsg], WM_DESTROY
    je      .destroy
.noMsg:
    xor     eax, eax
    jmp     .endProc

.init:
    invoke  SendDlgItemMessageW, [hwnd], IDC_ABOUT_ICON, STM_SETICON, [wc.hIcon], 0

    invoke  DbgGetApiVersion
    movzx   ecx, ax                         ; minor
    shr     eax, 16                         ; major
    lea     ebx, [buf]
    cinvoke wsprintfW, ebx, apiFormat, eax, ecx
    invoke  SetDlgItemTextW, [hwnd], IDC_ABOUT_API, ebx

    invoke  SetDlgItemTextW, [hwnd], IDC_ABOUT_LINK, githubUrl
    invoke  GetDlgItem, [hwnd], IDC_ABOUT_LINK
    mov     ebx, eax
    invoke  SendMessageW, ebx, WM_GETFONT, 0, 0
    test    eax, eax
    jnz     @F
    invoke  GetStockObject, DEFAULT_GUI_FONT
@@:
    lea     ecx, [lf]
    invoke  GetObjectW, eax, 92, ecx
    mov     byte [lf + 21], 1               ; lfUnderline
    lea     ecx, [lf]
    invoke  CreateFontIndirectW, ecx
    mov     [aboutLinkFont], eax
    invoke  SendMessageW, ebx, WM_SETFONT, eax, TRUE
    mov     eax, TRUE
    jmp     .endProc

.color:
    invoke  GetDlgItem, [hwnd], IDC_ABOUT_LINK
    cmp     eax, [lParam]
    jne     .noMsg
    invoke  SetTextColor, [wParam], 00CC6600h       ; the link color, RGB(0, 102, 204)
    invoke  SetBkMode, [wParam], TRANSPARENT
    invoke  GetSysColorBrush, COLOR_BTNFACE
    jmp     .endProc

.cursor:
    invoke  GetDlgItem, [hwnd], IDC_ABOUT_LINK
    cmp     eax, [wParam]
    jne     .noMsg
    invoke  LoadCursorW, NULL, 32649                ; IDC_HAND
    invoke  SetCursor, eax
    invoke  SetWindowLongW, [hwnd], 0, TRUE         ; DWL_MSGRESULT
    mov     eax, TRUE
    jmp     .endProc

.command:
    mov     eax, [wParam]
    mov     ecx, eax
    shr     ecx, 16                                 ; notification code
    and     eax, 0FFFFh
    cmp     eax, IDOK
    je      .close
    cmp     eax, IDCANCEL
    je      .close
    cmp     eax, IDC_ABOUT_LINK
    jne     .noMsg
    test    ecx, ecx                                ; STN_CLICKED
    jnz     .noMsg
    invoke  ShellExecuteW, [hwnd], openVerb, githubUrl, NULL, NULL, SW_SHOWNORMAL
    mov     eax, TRUE
    jmp     .endProc

.close:
    invoke  EndDialog, [hwnd], 0
    mov     eax, TRUE
    jmp     .endProc

.destroy:
    xor     eax, eax
    xchg    eax, [aboutLinkFont]
    test    eax, eax
    jz      .noMsg
    invoke  DeleteObject, eax
    jmp     .noMsg

.endProc:
    ret
endp