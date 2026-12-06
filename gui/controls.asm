proc CreateControls uses ebx esi edi, hwnd, hInstance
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
        WS_CHILD + WS_VISIBLE + WS_VSCROLL + LBS_NOINTEGRALHEIGHT, \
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
        WS_CHILD + WS_VISIBLE + WS_VSCROLL + LBS_NOINTEGRALHEIGHT, \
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

    mov     eax, TRUE
    ret

.fail:
    xor     eax, eax
    ret
endp


proc ApplyFonts uses ebx
    invoke  GetStockObject, 11          
    mov     ebx, eax
    invoke  SendMessageW, [hDisasmList], WM_SETFONT, ebx, TRUE
    invoke  SendMessageW, [hRegistersList], WM_SETFONT, ebx, TRUE
    invoke  SendMessageW, [hMemoryList], WM_SETFONT, ebx, TRUE
    invoke  SendMessageW, [hStackList], WM_SETFONT, ebx, TRUE
    xor     eax, eax
    ret
endp


proc LayoutControls uses ebx esi edi, hwnd, clientWidth, clientHeight
    local rc:RECT
    local statusHeight:DWORD
    local listTop:DWORD
    local logHeight:DWORD
    local availableHeight:DWORD
    local upperHeight:DWORD
    local lowerTop:DWORD
    local lowerHeight:DWORD
    local logTop:DWORD
    local leftWidth:DWORD
    local rightX:DWORD
    local logWidth:DWORD

    cmp     [clientWidth], 0
    je      .done
    cmp     [clientHeight], 0
    je      .done
    cmp     [hStartButton], 0
    je      .done
    cmp     [hDisasmList], 0
    je      .done
    cmp     [hStatusBar], 0
    je      .done

    invoke  SendMessageW, [hStatusBar], WM_SIZE, 0, 0
    lea     eax, [rc]
    invoke  GetWindowRect, [hStatusBar], eax
    mov     eax, [rc.bottom]
    sub     eax, [rc.top]
    mov     [statusHeight], eax

    mov     [listTop], 46        
    mov     [logHeight], 110

    mov     eax, [clientHeight]
    sub     eax, [statusHeight]
    sub     eax, [listTop]
    sub     eax, [logHeight]
    sub     eax, 30                    
    cmp     eax, MIN_PANELS_HEIGHT
    jge     @F
    mov     eax, MIN_PANELS_HEIGHT
@@:
    mov     [availableHeight], eax

    imul    eax, 55
    mov     ecx, 100
    xor     edx, edx
    div     ecx
    mov     [upperHeight], eax

    mov     eax, [availableHeight]
    sub     eax, [upperHeight]
    mov     [lowerHeight], eax

    mov     eax, [listTop]
    add     eax, [upperHeight]
    add     eax, 10
    mov     [lowerTop], eax

    mov     eax, [lowerTop]
    add     eax, [lowerHeight]
    add     eax, 10
    mov     [logTop], eax

    mov     eax, [clientWidth]
    sub     eax, 250
    cmp     eax, MIN_PANEL_WIDTH
    jge     @F
    mov     eax, MIN_PANEL_WIDTH
@@:
    mov     [leftWidth], eax

    add     eax, 20
    mov     [rightX], eax               

    mov     eax, [clientWidth]
    sub     eax, 20
    cmp     eax, MIN_PANEL_WIDTH
    jge     @F
    mov     eax, MIN_PANEL_WIDTH
@@:
    mov     [logWidth], eax

    invoke  MoveWindow, [hStartButton], 10, 10, 100, 26, TRUE
    invoke  MoveWindow, [hContinueButton], 120, 10, 100, 26, TRUE
    invoke  MoveWindow, [hPauseButton], 230, 10, 80, 26, TRUE
    invoke  MoveWindow, [hStepButton], 320, 10, 70, 26, TRUE
    invoke  MoveWindow, [hStopButton], 400, 10, 80, 26, TRUE

    invoke  MoveWindow, [hDisasmList], 10, [listTop], \
            [leftWidth], [upperHeight], TRUE
    invoke  MoveWindow, [hRegistersList], [rightX], [listTop], \
            220, [upperHeight], TRUE
    invoke  MoveWindow, [hMemoryList], 10, [lowerTop], \
            [leftWidth], [lowerHeight], TRUE
    invoke  MoveWindow, [hStackList], [rightX], [lowerTop], \
            220, [lowerHeight], TRUE
    invoke  MoveWindow, [hLogList], 10, [logTop], \
            [logWidth], [logHeight], TRUE

.done:
    xor     eax, eax
    ret
endp

proc SetDebugState uses ebx, uiState
    xor     ebx, ebx
    cmp     [uiState], DBG_UI_IDLE
    sete    bl
    invoke  EnableWindow, [hStartButton], ebx

    xor     ebx, ebx
    cmp     [uiState], DBG_UI_PAUSED
    sete    bl
    invoke  EnableWindow, [hContinueButton], ebx

    xor     ebx, ebx
    cmp     [uiState], DBG_UI_RUNNING
    sete    bl
    invoke  EnableWindow, [hPauseButton], ebx

    xor     ebx, ebx
    cmp     [uiState], DBG_UI_PAUSED
    sete    bl
    invoke  EnableWindow, [hStepButton], ebx

    xor     ebx, ebx
    cmp     [uiState], DBG_UI_IDLE
    setne   bl
    invoke  EnableWindow, [hStopButton], ebx

    mov     eax, [uiState]
    mov     ecx, readyText
    cmp     eax, DBG_UI_RUNNING
    jne     @F
    mov     ecx, runningText
@@:
    cmp     eax, DBG_UI_PAUSED
    jne     @F
    mov     ecx, pausedText
@@:
    invoke  SendMessageW, [hStatusBar], 0x040B, 0, ecx

    xor     eax, eax
    ret
endp


proc ShowOpenFileDialog uses ebx esi edi, hwnd
    local ofn:OPENFILENAME
    local filePath[MAX_PATH]:WORD

    lea     edi, [ofn]
    mov     ecx, sizeof.OPENFILENAME
    xor     eax, eax
    rep     stosb

    mov     word [filePath], 0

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

    lea     eax, [filePath]
    invoke  DbgStart, [dbgSession], eax
    test    eax, eax
    jz      .startFailed

    stdcall SetDebugState, DBG_UI_RUNNING
    invoke  SetTimer, [hwnd], TIMER_ID, 100, TimerDebug
    jmp     .cancel

.startFailed:
    invoke  MessageBoxW, [hwnd], errorStartText, windowTitle, \
            MB_OK + MB_ICONERROR

.cancel:
    xor     eax, eax
    ret
endp


proc TimerDebug uses ebx, hwnd, uMsg, idEvent, dwTime
    mov     ebx, [dbgSession]
    test    ebx, ebx
    jz      .done

.next:
    invoke  DbgPollEvent, ebx
    test    eax, eax
    jz      .done

    stdcall LogEvent, eax
    jmp     .next

.done:
    xor     eax, eax
    ret
endp


proc LogEvent uses ebx esi edi, slot
    local buffer[1100]:WORD
    local uiState:DWORD
    local refresh:DWORD

    mov     [uiState], -1               
    mov     [refresh], 0                
    mov     esi, [slot]
    lea     edi, [buffer]

    mov     ebx, [esi + EventSlot.eventData]
    test    ebx, ebx
    jnz     @F
    mov     ebx, zeroData
@@:
    mov     ecx, [esi + EventSlot.eventText]
    test    ecx, ecx
    jnz     @F
    mov     ecx, emptyText
@@:
    mov     eax, [esi + EventSlot.eventType]

    cmp     eax, EVENT_TYPE_START
    je      .start
    cmp     eax, EVENT_TYPE_PAUSE
    je      .pause
    cmp     eax, EVENT_TYPE_RESUME
    je      .resume
    cmp     eax, EVENT_TYPE_EXIT
    je      .exit
    cmp     eax, EVENT_TYPE_LOG
    je      .log
    cmp     eax, EVENT_TYPE_ERROR
    je      .error
    jmp     .done

.start:
    mov     [uiState], DBG_UI_RUNNING
    cinvoke wsprintfW, edi, startFormat, ecx, \
            [ebx + EventDataStart.PID], [ebx + EventDataStart.iDmain]
    jmp     .add

.pause:
    mov     [uiState], DBG_UI_PAUSED
    mov     [refresh], 1
    mov     eax, [ebx + EventDataPause.reasone]
    cmp     eax, 5                    
    jbe     @F
    xor     eax, eax
@@:
    mov     edx, [pauseReasonTable + eax * 4]
    cinvoke wsprintfW, edi, pauseFormat, edx, \
            [ebx + EventDataPause.PID], [ebx + EventDataPause.address]
    jmp     .add

.resume:
    mov     [uiState], DBG_UI_RUNNING
    mov     [refresh], 2
    mov     edx, resumeContinueFormat
    cmp     [ebx + EventDataResume.metod], EVENT_RESUME_STEP
    jne     @F
    mov     [refresh], 0               
    mov     edx, resumeStepFormat
@@:
    cinvoke wsprintfW, edi, edx
    jmp     .add

.exit:
    mov     [uiState], DBG_UI_IDLE
    mov     [refresh], 2
    cinvoke wsprintfW, edi, exitFormat, [ebx + EventDataExit.retCode]
    jmp     .add

.log:
    mov     eax, [ebx + EventDataLog.type]
    cmp     eax, EVENT_LOG_TYPE_LOAD_DLL
    je      .logLoadDll
    cmp     eax, EVENT_LOG_TYPE_UNLOAD_DLL
    je      .logUnloadDll
    cmp     eax, EVENT_LOG_TYPE_CREATE_THREAD
    je      .logCreateThread
    cmp     eax, EVENT_LOG_TYPE_EXIT_THREAD
    je      .logExitThread
    cmp     eax, EVENT_LOG_TYPE_OUTPUT_DEBUG_STRING
    je      .logDebugString
    cmp     eax, EVENT_LOG_TYPE_EXCEPTION
    je      .logException
    cinvoke wsprintfW, edi, logUnknownFormat, eax
    jmp     .add

.logLoadDll:
    cinvoke wsprintfW, edi, loadDllFormat, ecx, [ebx + EventDataLog.address]
    jmp     .add
.logUnloadDll:
    cinvoke wsprintfW, edi, unloadDllFormat, [ebx + EventDataLog.address]
    jmp     .add
.logCreateThread:
    cinvoke wsprintfW, edi, createThreadFormat, \
            [ebx + EventDataLog.threadId], [ebx + EventDataLog.address]
    jmp     .add
.logExitThread:
    cinvoke wsprintfW, edi, exitThreadFormat, \
            [ebx + EventDataLog.threadId], [ebx + EventDataLog.value]
    jmp     .add
.logDebugString:
    cinvoke wsprintfW, edi, debugStringFormat, ecx
    jmp     .add
.logException:
    cinvoke wsprintfW, edi, exceptionFormat, [ebx + EventDataLog.value], \
            [ebx + EventDataLog.address], [ebx + EventDataLog.threadId]
    jmp     .add

.error:
    mov     eax, [ebx + EventDataError.status]
    cmp     eax, EVENT_ERROR_STATUS_START
    je      .errorFatal
    cmp     eax, EVENT_ERROR_STATUS_WAIT
    jne     .errorText
.errorFatal:
    mov     [uiState], DBG_UI_IDLE
.errorText:
    cmp     word [ecx], 0
    je      .errorShort
    cinvoke wsprintfW, edi, errorFormat, [ebx + EventDataError.status], \
            [ebx + EventDataError.win32Error], ecx
    jmp     .add

.errorShort:
    cinvoke wsprintfW, edi, errorShortFormat, [ebx + EventDataError.status], \
            [ebx + EventDataError.win32Error]

.add:
    invoke  SendMessageW, [hLogList], LB_ADDSTRING, 0, edi
    invoke  SendMessageW, [hLogList], LB_GETCOUNT, 0, 0
    dec     eax
    js      .done
    invoke  SendMessageW, [hLogList], LB_SETTOPINDEX, eax, 0

.done:
    cmp     [uiState], -1
    je      @F
    stdcall SetDebugState, [uiState]
@@:
    cmp     [refresh], 1
    jne     @F
    stdcall RefreshPanels
@@:
    cmp     [refresh], 2
    jne     @F
    stdcall ClearPanels
@@:
    xor     eax, eax
    ret
endp

proc ClearPanels
    invoke  SendMessageW, [hRegistersList], LB_RESETCONTENT, 0, 0
    invoke  SendMessageW, [hDisasmList], LB_RESETCONTENT, 0, 0
    invoke  SendMessageW, [hMemoryList], LB_RESETCONTENT, 0, 0
    invoke  SendMessageW, [hStackList], LB_RESETCONTENT, 0, 0
    xor     eax, eax
    ret
endp

proc RefreshPanels uses ebx esi edi
    local regs:DbgRegisters
    local flagText[12]:WORD
    local line[48]:WORD
    local buf[128]:BYTE

    lea     edi, [regs]
    invoke  DbgGetRegisters, [dbgSession], edi
    test    eax, eax
    jz      .done                       

    invoke  SendMessageW, [hRegistersList], LB_RESETCONTENT, 0, 0
    xor     ebx, ebx
.regLoop:
    mov     eax, [regTable + ebx * 8]
    mov     edx, [regTable + ebx * 8 + 4]
    mov     ecx, [edi + edx]
    lea     esi, [line]
    cinvoke wsprintfW, esi, regFormat, eax, ecx
    invoke  SendMessageW, [hRegistersList], LB_ADDSTRING, 0, esi
    inc     ebx
    cmp     ebx, REG_COUNT
    jb      .regLoop

    lea     esi, [flagText]
    stdcall BuildFlagsText, [edi + DbgRegisters.rEflags], esi
    lea     ecx, [line]
    cinvoke wsprintfW, ecx, flagsFormat, esi
    lea     ecx, [line]
    invoke  SendMessageW, [hRegistersList], LB_ADDSTRING, 0, ecx

    lea     esi, [buf]
    invoke  DbgReadMemory, [dbgSession], [edi + DbgRegisters.rEip], esi, 128
    stdcall FillDump, [hDisasmList], [edi + DbgRegisters.rEip], esi, eax, 8, 0

    invoke  DbgReadMemory, [dbgSession], [edi + DbgRegisters.rEsp], esi, 128
    mov     ebx, eax
    stdcall FillDump, [hMemoryList], [edi + DbgRegisters.rEsp], esi, ebx, 16, 1
    stdcall FillStack, [hStackList], [edi + DbgRegisters.rEsp], esi, ebx

.done:
    xor     eax, eax
    ret
endp

proc BuildFlagsText uses ebx esi edi, eflags, outBuf
    mov     edi, [outBuf]
    xor     ebx, ebx
.next:
    movzx   ecx, byte [flagBits + ebx]
    movzx   edx, word [flagChars + ebx * 2]
    mov     eax, [eflags]
    shr     eax, cl
    and     eax, 1
    test    eax, eax
    jnz     @F
    mov     edx, '-'
@@:
    mov     [edi + ebx * 2], dx
    inc     ebx
    cmp     ebx, 9
    jb      .next
    mov     word [edi + 18], 0
    xor     eax, eax
    ret
endp

proc HexBytes uses esi edi, outBuf, src, count
    mov     edi, [outBuf]
    mov     esi, [src]
    mov     ecx, [count]
.loop:
    test    ecx, ecx
    jz      .done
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
.done:
    mov     eax, edi
    ret
endp


proc AsciiBytes uses esi edi, outBuf, src, count
    mov     edi, [outBuf]
    mov     esi, [src]
    mov     ecx, [count]
.loop:
    test    ecx, ecx
    jz      .done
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
.done:
    mov     eax, edi
    ret
endp

proc FillDump uses ebx esi edi, hList, baseAddr, pBuf, total, rowLen, withAscii
    local line[200]:WORD
    local rowOffset:DWORD

    invoke  SendMessageW, [hList], LB_RESETCONTENT, 0, 0
    mov     [rowOffset], 0

.row:
    mov     eax, [total]
    sub     eax, [rowOffset]
    jbe     .done                       
    cmp     eax, [rowLen]
    jbe     @F
    mov     eax, [rowLen]
@@:
    mov     ebx, eax                    

    mov     ecx, [baseAddr]
    add     ecx, [rowOffset]
    lea     esi, [line]
    cinvoke wsprintfW, esi, dumpAddrFormat, ecx
    lea     edi, [esi + eax * 2]        

    mov     eax, [pBuf]
    add     eax, [rowOffset]
    stdcall HexBytes, edi, eax, ebx
    mov     edi, eax

    cmp     [withAscii], 0
    je      .terminate
    mov     word [edi], ' '
    add     edi, 2
    mov     eax, [pBuf]
    add     eax, [rowOffset]
    stdcall AsciiBytes, edi, eax, ebx
    mov     edi, eax

.terminate:
    mov     word [edi], 0
    invoke  SendMessageW, [hList], LB_ADDSTRING, 0, esi
    add     [rowOffset], ebx
    jmp     .row

.done:
    xor     eax, eax
    ret
endp

proc FillStack uses ebx esi edi, hList, baseAddr, pBuf, total
    local line[40]:WORD

    invoke  SendMessageW, [hList], LB_RESETCONTENT, 0, 0
    mov     ebx, [total]
    shr     ebx, 2                      
    xor     edi, edi
.next:
    cmp     edi, ebx
    jae     .done
    mov     eax, [pBuf]
    mov     eax, [eax + edi * 4]
    mov     ecx, [baseAddr]
    lea     ecx, [ecx + edi * 4]
    lea     esi, [line]
    cinvoke wsprintfW, esi, stackFormat, ecx, eax
    invoke  SendMessageW, [hList], LB_ADDSTRING, 0, esi
    inc     edi
    jmp     .next
.done:
    xor     eax, eax
    ret
endp