proc CreateControls uses ebx esi edi, hwnd, hInstance
    mov     eax, TRUE

    ; Start button
    invoke CreateWindowExW, 0, buttonClass, startText, \
        WS_CHILD + WS_VISIBLE + WS_TABSTOP + BS_PUSHBUTTON, \
        10, 10, 100, 26, \
        [hwnd], IDC_START_BUTTON, [hInstance], NULL

    test    eax, eax
    jz      .fail
    mov     [hStartButton], eax

    ; Continue button
    invoke CreateWindowExW, 0, buttonClass, continueText, \
        WS_CHILD + WS_VISIBLE + WS_DISABLED + BS_PUSHBUTTON, \
        120, 10, 100, 26, \
        [hwnd], IDC_CONTINUE_BUTTON, [hInstance], NULL

    test    eax, eax
    jz      .fail
    mov     [hContinueButton], eax

    ; Pause button
    invoke CreateWindowExW, 0, buttonClass, pauseText, \
        WS_CHILD + WS_VISIBLE + WS_DISABLED + BS_PUSHBUTTON, \
        230, 10, 80, 26, \
        [hwnd], IDC_PAUSE_BUTTON, [hInstance], NULL

    test    eax, eax
    jz      .fail
    mov     [hPauseButton], eax

    ; Step button
    invoke CreateWindowExW, 0, buttonClass, stepText, \
        WS_CHILD + WS_VISIBLE + WS_DISABLED + BS_PUSHBUTTON, \
        320, 10, 70, 26, \
        [hwnd], IDC_STEP_BUTTON, [hInstance], NULL

    test    eax, eax
    jz      .fail
    mov     [hStepButton], eax

    ; Stop button
    invoke CreateWindowExW, 0, buttonClass, stopText, \
        WS_CHILD + WS_VISIBLE + WS_DISABLED + BS_PUSHBUTTON, \
        400, 10, 80, 26, \
        [hwnd], IDC_STOP_BUTTON, [hInstance], NULL

    test    eax, eax
    jz      .fail
    mov     [hStopButton], eax

    ; Disassembly panel
    invoke CreateWindowExW, WS_EX_CLIENTEDGE, listBoxClass, NULL, \
        WS_CHILD + WS_VISIBLE + WS_VSCROLL + WS_HSCROLL + \
        LBS_NOINTEGRALHEIGHT + LBS_NOTIFY, \
        10, 50, 540, 240, \
        [hwnd], IDC_DISASM_LIST, [hInstance], NULL

    test    eax, eax
    jz      .fail
    mov     [hDisasmList], eax

    ; Registers panel
    invoke CreateWindowExW, WS_EX_CLIENTEDGE, listBoxClass, NULL, \
        WS_CHILD + WS_VISIBLE + WS_VSCROLL + \
        LBS_NOINTEGRALHEIGHT, \
        560, 50, 220, 240, \
        [hwnd], IDC_REGISTERS_LIST, [hInstance], NULL

    test    eax, eax
    jz      .fail
    mov     [hRegistersList], eax

    ; Memory panel
    invoke CreateWindowExW, WS_EX_CLIENTEDGE, listBoxClass, NULL, \
        WS_CHILD + WS_VISIBLE + WS_VSCROLL + WS_HSCROLL + \
        LBS_NOINTEGRALHEIGHT, \
        10, 300, 380, 170, \
        [hwnd], IDC_MEMORY_LIST, [hInstance], NULL

    test    eax, eax
    jz      .fail
    mov     [hMemoryList], eax

    ; Stack panel
    invoke CreateWindowExW, WS_EX_CLIENTEDGE, listBoxClass, NULL, \
        WS_CHILD + WS_VISIBLE + WS_VSCROLL + \
        LBS_NOINTEGRALHEIGHT, \
        400, 300, 380, 170, \
        [hwnd], IDC_STACK_LIST, [hInstance], NULL

    test    eax, eax
    jz      .fail
    mov     [hStackList], eax

    ; Log panel
    invoke CreateWindowExW, WS_EX_CLIENTEDGE, listBoxClass, NULL, \
        WS_CHILD + WS_VISIBLE + WS_VSCROLL + WS_HSCROLL + \
        LBS_NOINTEGRALHEIGHT, \
        10, 480, 770, 110, \
        [hwnd], IDC_LOG_LIST, [hInstance], NULL

    test    eax, eax
    jz      .fail
    mov     [hLogList], eax

    ; Status bar
    invoke CreateWindowExW, 0, statusBarClass, NULL, \
        WS_CHILD + WS_VISIBLE + CCS_BOTTOM, \
        0, 0, 0, 0, \
        [hwnd], IDC_STATUS_BAR, [hInstance], NULL

    test    eax, eax
    jz      .fail
    mov     [hStatusBar], eax

    jmp     .done

.fail:
    xor     eax, eax

.done:
    ret
endp

proc LayoutControls uses ebx esi edi, hwnd, clientWidth, clientHeight
    local buttonTop:DWORD
    local listTop:DWORD
    local availableHeight:DWORD
    local upperHeight:DWORD
    local lowerTop:DWORD
    local lowerHeight:DWORD
    local logTop:DWORD
    local logHeight:DWORD
    local leftWidth:DWORD
    local rightX:DWORD
    local rightWidth:DWORD

    cmp     [clientWidth], 0
    jz      .done

    cmp     [clientHeight], 0
    jz      .done

    cmp     [hStartButton], 0
    je      .done

    cmp     [hDisasmList], 0
    je      .done

    cmp     [hStatusBar], 0
    je      .done

    ; Buttons
    mov     [buttonTop], 10

    ; Up panel
    mov     eax, [buttonTop]
    add     eax, 26
    add     eax, 10
    mov     [listTop], eax

    ; Height log
    mov     [logHeight], 110

    ; Available Height
    mov     eax, [clientHeight]
    sub     eax, [listTop]
    sub     eax, [logHeight]
    sub     eax, 30
    mov     [availableHeight], eax

    ; Upper 55% Height
    mov     eax, [availableHeight]
    imul    eax, 55
    mov     ecx, 100
    xor     edx, edx
    div     ecx
    mov     [upperHeight], eax

    ; Lower panel
    mov     eax, [availableHeight]
    sub     eax, [upperHeight]
    mov     [lowerHeight], eax

    ; Lower panel pos
    mov     eax, [listTop]
    add     eax, [upperHeight]
    add     eax, 10
    mov     [lowerTop], eax

    ; Log pos
    mov     eax, [lowerTop]
    add     eax, [lowerHeight]
    add     eax, 10
    mov     [logTop], eax

    ; Left width
    mov     eax, [clientWidth]
    sub     eax, 250
    mov     [leftWidth], eax

    ; Right pos
    mov     eax, [clientWidth]
    sub     eax, 220
    sub     eax, 10
    mov     [rightX], eax

    mov     [rightWidth], 220

    ; Buttons
    invoke MoveWindow, [hStartButton], 10, [buttonTop], 100, 26, TRUE
    invoke MoveWindow, [hContinueButton], 120, [buttonTop], 100, 26, TRUE
    invoke MoveWindow, [hPauseButton], 230, [buttonTop], 80, 26, TRUE
    invoke MoveWindow, [hStepButton], 320, [buttonTop], 70, 26, TRUE
    invoke MoveWindow, [hStopButton], 400, [buttonTop], 80, 26, TRUE

    ; Disassembler
    invoke MoveWindow, [hDisasmList], 10, [listTop], \
        [leftWidth], [upperHeight], TRUE

    ; Registers
    invoke MoveWindow, [hRegistersList], [rightX], [listTop], \
        [rightWidth], [upperHeight], TRUE

    ; Memory
    invoke MoveWindow, [hMemoryList], 10, [lowerTop], \
        [leftWidth], [lowerHeight], TRUE

    ; Stack
    invoke MoveWindow, [hStackList], [rightX], [lowerTop], \
        [rightWidth], [lowerHeight], TRUE

    ; Log
    invoke MoveWindow, [hLogList], 10, [logTop], \
        [clientWidth], [logHeight], TRUE

    ; Status bar
    invoke MoveWindow, [hStatusBar], 0, 0, \
        [clientWidth], [clientHeight], TRUE

.done:
    xor     eax, eax
    ret
endp

proc ShowOpenFileDialog uses ebx esi edi, hwnd
    local ofn:OPENFILENAME
    local filePath[MAX_PATH]:WORD

    ; Zeroed struct
    lea     edi, [ofn]
    mov     ecx, sizeof.OPENFILENAME
    xor     eax, eax
    rep     stosb

    mov     [ofn.lStructSize], sizeof.OPENFILENAME
    mov     eax, [hwnd]
    mov     [ofn.hwndOwner], eax

    mov     [ofn.lpstrFilter], exeFilter
    lea     eax, [filePath]
    mov     [ofn.lpstrFile], eax
    mov     [ofn.nMaxFile], MAX_PATH

    mov     [ofn.Flags], OFN_EXPLORER + OFN_FILEMUSTEXIST + \
        OFN_PATHMUSTEXIST + OFN_HIDEREADONLY

    lea     eax, [ofn]
    invoke  GetOpenFileNameW, eax
    test    eax, eax
    jz      .cancel

    ; TODO
    lea     eax, [filePath]
    invoke MessageBoxW, [hwnd], eax, NULL, MB_OK

.cancel:
    ret
endp