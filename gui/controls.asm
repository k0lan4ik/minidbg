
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

    ; Статус-бар сам встаёт вниз окна, затем читаем его высоту
    invoke  SendMessageW, [hStatusBar], WM_SIZE, 0, 0
    lea     eax, [rc]
    invoke  GetWindowRect, [hStatusBar], eax
    mov     eax, [rc.bottom]
    sub     eax, [rc.top]
    mov     [statusHeight], eax

    mov     [listTop], 46               ; 10 + 26 + 10
    mov     [logHeight], 110

    ; Свободная высота под верхние и нижние панели
    mov     eax, [clientHeight]
    sub     eax, [statusHeight]
    sub     eax, [listTop]
    sub     eax, [logHeight]
    sub     eax, 30                     ; три отступа по 10
    cmp     eax, MIN_PANELS_HEIGHT
    jge     @F
    mov     eax, MIN_PANELS_HEIGHT
@@:
    mov     [availableHeight], eax

    ; Верхние панели: 55 процентов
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

    ; Ширина: отступ 10, панель, зазор 10, правая колонка 220, отступ 10
    mov     eax, [clientWidth]
    sub     eax, 250
    cmp     eax, MIN_PANEL_WIDTH
    jge     @F
    mov     eax, MIN_PANEL_WIDTH
@@:
    mov     [leftWidth], eax

    add     eax, 20
    mov     [rightX], eax               ; 10 + leftWidth + 10

    mov     eax, [clientWidth]
    sub     eax, 20
    cmp     eax, MIN_PANEL_WIDTH
    jge     @F
    mov     eax, MIN_PANEL_WIDTH
@@:
    mov     [logWidth], eax

    ; Кнопки
    invoke  MoveWindow, [hStartButton], 10, 10, 100, 26, TRUE
    invoke  MoveWindow, [hContinueButton], 120, 10, 100, 26, TRUE
    invoke  MoveWindow, [hPauseButton], 230, 10, 80, 26, TRUE
    invoke  MoveWindow, [hStepButton], 320, 10, 70, 26, TRUE
    invoke  MoveWindow, [hStopButton], 400, 10, 80, 26, TRUE

    ; Панели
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


proc ShowOpenFileDialog uses ebx esi edi, hwnd
    local ofn:OPENFILENAME
    local filePath[MAX_PATH]:WORD

    lea     edi, [ofn]
    mov     ecx, sizeof.OPENFILENAME
    xor     eax, eax
    rep     stosb

    ; Буфер имени файла должен начинаться с нуля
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

    ; Слот действителен до следующего DbgPollEvent, поэтому разбираем сразу
    stdcall LogEvent, eax
    jmp     .next

.done:
    xor     eax, eax
    ret
endp


proc LogEvent uses ebx esi edi, slot
    local buffer[1100]:WORD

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
    cinvoke wsprintfW, edi, startFormat, ecx, \
            [ebx + EventDataStart.PID], [ebx + EventDataStart.iDmain]
    jmp     .add

.pause:
    cinvoke wsprintfW, edi, pauseFormat, [ebx + EventDataPause.PID], \
            [ebx + EventDataPause.reasone], [ebx + EventDataPause.address]
    jmp     .add

.resume:
    cinvoke wsprintfW, edi, resumeFormat, [ebx + EventDataResume.metod]
    jmp     .add

.exit:
    cinvoke wsprintfW, edi, exitFormat, [ebx + EventDataExit.retCode]
    jmp     .add

.log:
    mov     eax, [ebx + EventDataLog.type]
    cmp     eax, EVENT_LOG_TYPE_LOAD_DLL
    je      .logLoadDll
    cmp     eax, EVENT_LOG_TYPE_UNLOAD_DLL
    je      .logUnloadDll
    cmp     eax, EVENT_LOG_TYPE_CREATE_THERAD
    je      .logCreateThread
    cmp     eax, EVENT_LOG_TYPE_EXIT_THERAD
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
    cmp     word [ecx], 0
    je      .errorShort
    cinvoke wsprintfW, edi, errorFormat, [ebx + EventDataError.status], ecx
    jmp     .add

.errorShort:
    cinvoke wsprintfW, edi, errorShortFormat, [ebx + EventDataError.status]

.add:
    invoke  SendMessageW, [hLogList], LB_ADDSTRING, 0, edi
    invoke  SendMessageW, [hLogList], LB_GETCOUNT, 0, 0
    dec     eax
    js      .done
    invoke  SendMessageW, [hLogList], LB_SETTOPINDEX, eax, 0

.done:
    xor     eax, eax
    ret
endp