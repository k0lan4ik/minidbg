proc CreateControls uses ebx esi edi, hwnd, hInstance
    xor     esi, esi
    invoke  CreateWindowExW, esi, toolbarClass, NULL, \
            WS_CHILD + WS_VISIBLE + TBSTYLE_FLAT + TBSTYLE_TOOLTIPS + CCS_NODIVIDER, \  
            esi, esi, esi, esi, [hwnd], IDC_TOOLBAR, [hInstance], NULL
    test    eax, eax
    jz      .fail
    mov     [hToolbar], eax

    invoke  SendMessageW, [hToolbar], TB_BUTTONSTRUCTSIZE, 20, 0       
    invoke  ImageList_LoadImageW, [hInstance], IDB_TOOLBAR, TOOLBAR_ICON_SIZE, 0, \
            0x00FF00FF, IMAGE_BITMAP, LR_CREATEDIBSECTION             ; magenta mask
    test    eax, eax
    jz      .fail
    mov     [hToolbarImages], eax
    invoke  SendMessageW, [hToolbar], TB_SETIMAGELIST, 0, eax      
    invoke  SendMessageW, [hToolbar], TB_ADDBUTTONS, TOOLBAR_ITEMS, toolbarButtons
    invoke  SendMessageW, [hToolbar], TB_AUTOSIZE, 0, 0        

    invoke  CreateWindowExW, WS_EX_CLIENTEDGE, listBoxClass, NULL, \
            WS_CHILD + WS_VISIBLE + WS_VSCROLL + WS_HSCROLL + \
            LBS_NOINTEGRALHEIGHT + LBS_NOTIFY, \
            10, 50, 540, 240, \
            [hwnd], IDC_DISASM_LIST, [hInstance], NULL
    test    eax, eax
    jz      .fail
    mov     [hDisasmList], eax

    invoke  CreateWindowExW, WS_EX_CLIENTEDGE, listBoxClass, NULL, \
            WS_CHILD + WS_VISIBLE + WS_VSCROLL + LBS_NOINTEGRALHEIGHT, \
            560, 50, 220, 240, \
            [hwnd], IDC_REGISTERS_LIST, [hInstance], NULL
    test    eax, eax
    jz      .fail
    mov     [hRegistersList], eax

    invoke  CreateWindowExW, WS_EX_CLIENTEDGE, listBoxClass, NULL, \
            WS_CHILD + WS_VISIBLE + WS_VSCROLL + WS_HSCROLL + \
            LBS_NOINTEGRALHEIGHT, \
            10, 300, 380, 170, \
            [hwnd], IDC_MEMORY_LIST, [hInstance], NULL
    test    eax, eax
    jz      .fail
    mov     [hMemoryList], eax

    invoke  CreateWindowExW, WS_EX_CLIENTEDGE, listBoxClass, NULL, \
            WS_CHILD + WS_VISIBLE + WS_VSCROLL + LBS_NOINTEGRALHEIGHT, \
            400, 300, 380, 170, \
            [hwnd], IDC_STACK_LIST, [hInstance], NULL
    test    eax, eax
    jz      .fail
    mov     [hStackList], eax

    invoke  CreateWindowExW, WS_EX_CLIENTEDGE, listBoxClass, NULL, \
            WS_CHILD + WS_VISIBLE + WS_VSCROLL + WS_HSCROLL + \
            LBS_NOINTEGRALHEIGHT, \
            10, 480, 770, 110, \
            [hwnd], IDC_LOG_LIST, [hInstance], NULL
    test    eax, eax
    jz      .fail
    mov     [hLogList], eax

    invoke  CreateWindowExW, 0, statusBarClass, NULL, \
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
    invoke  GetStockObject, SYSTEM_FIXED_FONT
    mov     ebx, eax
    invoke  SendMessageW, [hDisasmList], WM_SETFONT, ebx, TRUE
    invoke  SendMessageW, [hRegistersList], WM_SETFONT, ebx, TRUE
    invoke  SendMessageW, [hMemoryList], WM_SETFONT, ebx, TRUE
    invoke  SendMessageW, [hStackList], WM_SETFONT, ebx, TRUE
    xor     eax, eax
    ret
endp

proc PlaceWindow, hWnd, x, y, w, h
    cmp     [layoutHdwp], 0
    je      .direct
    invoke  DeferWindowPos, [layoutHdwp], [hWnd], NULL, [x], [y], [w], [h], \
            SWP_NOZORDER + SWP_NOACTIVATE
    mov     [layoutHdwp], eax
    test    eax, eax
    jnz     .endProc
.direct:
    invoke  MoveWindow, [hWnd], [x], [y], [w], [h], TRUE
.endProc:
    xor     eax, eax
    ret
endp

proc LayoutControls uses ebx esi edi, hwnd, clientWidth, clientHeight
    local rc:RECT
    local statusHeight:DWORD
    local listTop:DWORD
    local availableHeight:DWORD
    local upperHeight:DWORD
    local lowerHeight:DWORD
    local upperVisible:DWORD
    local lowerVisible:DWORD
    local lowerTop:DWORD
    local logTop:DWORD
    local leftWidth:DWORD
    local rightWidth:DWORD
    local rowsEnd:DWORD

    cmp     [clientWidth], 0
    je      .endProc
    cmp     [clientHeight], 0
    je      .endProc
    cmp     [hToolbar], 0
    je      .endProc
    cmp     [hDisasmList], 0
    je      .endProc
    cmp     [hStatusBar], 0
    je      .endProc

    invoke  SendMessageW, [hStatusBar], WM_SIZE, 0, 0
    lea     eax, [rc]
    invoke  GetWindowRect, [hStatusBar], eax
    mov     eax, [rc.bottom]
    sub     eax, [rc.top]
    mov     [statusHeight], eax
    mov     [layoutStatusHeight], eax

    mov     eax, [viewDisasm]
    or      eax, [viewRegisters]
    mov     [upperVisible], eax
    mov     eax, [viewMemory]
    or      eax, [viewStack]
    mov     [lowerVisible], eax

    invoke  SendMessageW, [hToolbar], TB_AUTOSIZE, 0, 0
    lea     eax, [rc]
    invoke  GetWindowRect, [hToolbar], eax
    mov     eax, [rc.bottom]
    sub     eax, [rc.top]
    add     eax, TOOLBAR_GAP
    mov     [listTop], eax
    mov     [layoutListTop], eax

    mov     eax, [clientHeight]
    sub     eax, [statusHeight]
    sub     eax, [listTop]
    sub     eax, 10
    cmp     [viewLog], 0
    je      @F
    sub     eax, [logHeightPref]
    sub     eax, 10
@@:
    mov     ecx, [upperVisible]
    and     ecx, [lowerVisible]
    jz      @F
    sub     eax, 10
@@:
    cmp     eax, MIN_PANELS_HEIGHT
    jge     @F
    mov     eax, MIN_PANELS_HEIGHT
@@:
    mov     [availableHeight], eax
    mov     [layoutAvailable], eax

    mov     ecx, [upperVisible]
    and     ecx, [lowerVisible]
    jz      .oneRow
    imul    eax, [upperPercent]
    mov     ecx, 100
    xor     edx, edx
    div     ecx
    mov     [upperHeight], eax
    mov     eax, [availableHeight]
    sub     eax, [upperHeight]
    mov     [lowerHeight], eax
    jmp     .heightsDone
.oneRow:
    mov     [upperHeight], eax
    mov     [lowerHeight], eax
.heightsDone:

    mov     eax, [listTop]
    mov     [rowsEnd], eax
    mov     [lowerTop], eax
    cmp     [upperVisible], 0
    je      .checkLower
    add     eax, [upperHeight]
    mov     [rowsEnd], eax
    add     eax, 10
    mov     [lowerTop], eax
.checkLower:
    cmp     [lowerVisible], 0
    je      .rowsDone
    mov     eax, [lowerTop]
    add     eax, [lowerHeight]
    mov     [rowsEnd], eax
.rowsDone:
    mov     eax, [rowsEnd]
    add     eax, 10
    mov     [logTop], eax

    mov     eax, [clientWidth]
    sub     eax, 30
    mov     edx, eax
    mov     ebx, eax
    sub     ebx, MIN_LEFT_WIDTH
    mov     ecx, [rightColPref]
    cmp     ecx, ebx
    jle     @F
    mov     ecx, ebx
@@:
    cmp     ecx, MIN_RIGHT_WIDTH
    jge     @F
    mov     ecx, MIN_RIGHT_WIDTH
@@:
    mov     [rightWidth], ecx
    sub     edx, ecx
    mov     [leftWidth], edx

    lea     edi, [splitRects]
    xor     eax, eax
    mov     ecx, 12
    cld
    rep     stosd

    mov     eax, [viewDisasm]
    and     eax, [viewRegisters]
    mov     ecx, [viewMemory]
    and     ecx, [viewStack]
    or      eax, ecx
    jz      .noVertical
    mov     eax, [leftWidth]
    add     eax, 10
    mov     [splitRects], eax
    add     eax, 10
    mov     [splitRects + 8], eax
    mov     eax, [listTop]
    mov     [splitRects + 4], eax
    mov     eax, [rowsEnd]
    mov     [splitRects + 12], eax
.noVertical:

    mov     eax, [upperVisible]
    and     eax, [lowerVisible]
    jz      .noRowSplit
    mov     dword [splitRects + 16], 10
    mov     eax, [clientWidth]
    sub     eax, 10
    mov     [splitRects + 24], eax
    mov     eax, [lowerTop]
    mov     [splitRects + 28], eax
    sub     eax, 10
    mov     [splitRects + 20], eax
.noRowSplit:

    cmp     [viewLog], 0
    je      .noLogSplit
    mov     eax, [upperVisible]
    or      eax, [lowerVisible]
    jz      .noLogSplit
    mov     dword [splitRects + 32], 10
    mov     eax, [clientWidth]
    sub     eax, 10
    mov     [splitRects + 40], eax
    mov     eax, [logTop]
    mov     [splitRects + 44], eax
    sub     eax, 10
    mov     [splitRects + 36], eax
.noLogSplit:

    invoke  BeginDeferWindowPos, 16
    mov     [layoutHdwp], eax

    stdcall LayoutRow, [hDisasmList], [viewDisasm], [hRegistersList], [viewRegisters], \
            [listTop], [upperHeight], [leftWidth], [rightWidth]
    stdcall LayoutRow, [hMemoryList], [viewMemory], [hStackList], [viewStack], \
            [lowerTop], [lowerHeight], [leftWidth], [rightWidth]

    mov     eax, [clientWidth]
    sub     eax, 20
    stdcall PlaceWindow, [hLogList], 10, [logTop], eax, [logHeightPref]

    cmp     [layoutHdwp], 0
    je      .endProc
    invoke  EndDeferWindowPos, [layoutHdwp]
    mov     [layoutHdwp], 0

.endProc:
    xor     eax, eax
    ret
endp


proc LayoutRow uses ebx, hLeft, leftVis, hRight, rightVis, y, height, leftWidth, rightWidth
    mov     ebx, [leftWidth]
    add     ebx, [rightWidth]
    add     ebx, 10

    cmp     [leftVis], 0
    je      .rightOnly
    cmp     [rightVis], 0
    je      .leftOnly

    stdcall PlaceWindow, [hLeft], 10, [y], [leftWidth], [height]
    mov     eax, [leftWidth]
    add     eax, 20
    stdcall PlaceWindow, [hRight], eax, [y], [rightWidth], [height]
    jmp     .endProc

.leftOnly:
    stdcall PlaceWindow, [hLeft], 10, [y], ebx, [height]
    jmp     .endProc

.rightOnly:
    cmp     [rightVis], 0
    je      .endProc
    stdcall PlaceWindow, [hRight], 10, [y], ebx, [height]

.endProc:
    xor     eax, eax
    ret
endp


proc SplitterHitTest, x, y
    xor     ecx, ecx
.loop:
    mov     edx, ecx
    shl     edx, 4
    mov     eax, [x]
    cmp     eax, [splitRects + edx]
    jl      .next
    cmp     eax, [splitRects + edx + 8]
    jge     .next
    mov     eax, [y]
    cmp     eax, [splitRects + edx + 4]
    jl      .next
    cmp     eax, [splitRects + edx + 12]
    jge     .next
    mov     eax, ecx
    ret
.next:
    inc     ecx
    cmp     ecx, 3
    jb      .loop
    mov     eax, -1
    ret
endp


proc SplitterSetCursor, hwnd, wParam
    local pt:POINT

    mov     eax, [wParam]
    cmp     eax, [hwnd]
    jne     .no

    lea     eax, [pt]
    invoke  GetCursorPos, eax
    lea     eax, [pt]
    invoke  ScreenToClient, [hwnd], eax

    mov     eax, [dragIndex]
    cmp     eax, -1
    jne     .haveIndex
    stdcall SplitterHitTest, [pt.x], [pt.y]
    cmp     eax, -1
    je      .no

.haveIndex:
    mov     ecx, 32645                  ; IDC_SIZENS
    test    eax, eax
    jnz     @F
    mov     ecx, 32644                  ; IDC_SIZEWE
@@:
    invoke  LoadCursorW, NULL, ecx
    invoke  SetCursor, eax
    mov     eax, TRUE
    ret

.no:
    xor     eax, eax
    ret
endp


proc SplitterDrag uses ebx esi edi, hwnd, index, mouseX, mouseY
    local rc:RECT

    lea     eax, [rc]
    invoke  GetClientRect, [hwnd], eax

    mov     eax, [index]
    test    eax, eax
    jz      .vertical
    cmp     eax, 1
    je      .rows

    mov     eax, [rc.bottom]
    sub     eax, [layoutStatusHeight]
    sub     eax, 10
    sub     eax, [mouseY]
    sub     eax, 5
    cmp     eax, MIN_LOG_HEIGHT
    jge     @F
    mov     eax, MIN_LOG_HEIGHT
@@:
    mov     ecx, [rc.bottom]
    sub     ecx, [layoutStatusHeight]
    sub     ecx, [layoutListTop]
    sub     ecx, 30 + MIN_PANELS_HEIGHT
    cmp     eax, ecx
    jle     @F
    mov     eax, ecx
@@:
    mov     [logHeightPref], eax
    jmp     .apply

.rows:
    mov     eax, [mouseY]
    sub     eax, 5
    sub     eax, [layoutListTop]
    jns     @F
    xor     eax, eax
@@:
    imul    eax, 100
    mov     ecx, [layoutAvailable]
    test    ecx, ecx
    jz      .apply
    xor     edx, edx
    div     ecx
    cmp     eax, MIN_ROW_PERCENT
    jge     @F
    mov     eax, MIN_ROW_PERCENT
@@:
    cmp     eax, MAX_ROW_PERCENT
    jle     @F
    mov     eax, MAX_ROW_PERCENT
@@:
    mov     [upperPercent], eax
    jmp     .apply

.vertical:
    mov     eax, [rc.right]
    sub     eax, 15
    sub     eax, [mouseX]
    cmp     eax, MIN_RIGHT_WIDTH
    jge     @F
    mov     eax, MIN_RIGHT_WIDTH
@@:
    mov     ecx, [rc.right]
    sub     ecx, 30 + MIN_LEFT_WIDTH
    cmp     eax, ecx
    jle     @F
    mov     eax, ecx
@@:
    mov     [rightColPref], eax

.apply:
    stdcall LayoutControls, [hwnd], [rc.right], [rc.bottom]
    xor     eax, eax
    ret
endp

proc ToggleView uses ebx esi edi, menuId
    local rc:RECT

    xor     esi, esi
.find:
    imul    edi, esi, VIEW_ENTRY_SIZE
    mov     eax, [menuId]
    cmp     [viewTable + edi], eax
    je      .found
    inc     esi
    cmp     esi, VIEW_COUNT
    jb      .find
    jmp     .endProc

.found:
    mov     ebx, [viewTable + edi + 4]
    mov     eax, [ebx]
    xor     eax, 1
    mov     [ebx], eax

    mov     ecx, SW_HIDE
    test    eax, eax
    jz      @F
    mov     ecx, SW_SHOW
@@:
    mov     edx, [viewTable + edi + 8]
    invoke  ShowWindow, [edx], ecx

    stdcall UpdateViewMenu, [hMainWnd]

    lea     eax, [rc]
    invoke  GetClientRect, [hMainWnd], eax
    stdcall LayoutControls, [hMainWnd], [rc.right], [rc.bottom]

.endProc:
    xor     eax, eax
    ret
endp


proc UpdateViewMenu uses ebx esi edi, hwnd
    invoke  GetMenu, [hwnd]
    mov     ebx, eax
    test    ebx, ebx
    jz      .endProc

    xor     esi, esi
.loop:
    imul    edi, esi, VIEW_ENTRY_SIZE
    mov     edx, [viewTable + edi + 4]
    mov     ecx, MF_UNCHECKED
    cmp     dword [edx], 0
    je      @F
    mov     ecx, MF_CHECKED
@@:
    invoke  CheckMenuItem, ebx, [viewTable + edi], ecx
    inc     esi
    cmp     esi, VIEW_COUNT
    jb      .loop

.endProc:
    xor     eax, eax
    ret
endp

proc SetDebugState uses ebx esi edi, uiState
    mov     eax, [uiState]
    mov     [curUiState], eax
    mov     ecx, [uiState]
    mov     ebx, 1
    shl     ebx, cl

    xor     esi, esi
.buttonLoop:
    imul    edi, esi, BUTTON_ENTRY_SIZE
    xor     eax, eax
    test    ebx, [toolbarStates + edi + 4]
    setnz   al
    invoke  SendMessageW, [hToolbar], TB_ENABLEBUTTON, [toolbarStates + edi], eax
    inc     esi
    cmp     esi, BUTTON_COUNT
    jb      .buttonLoop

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
    invoke  SendMessageW, [hStatusBar], 0x040B, 0, ecx      ; SB_SETTEXTW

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
    jz      .endProc

.next:
    invoke  DbgPollEvent, ebx
    test    eax, eax
    jz      .endProc

    stdcall LogEvent, eax
    jmp     .next

.endProc:
    xor     eax, eax
    ret
endp


proc LogEvent uses ebx esi edi, slot
    local buffer[1100]:WORD
    local uiState:DWORD
    local refresh:DWORD

    mov     [uiState], -1
    mov     [refresh], 0                ; 1: refresh panels, 2: clear panels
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
    jmp     .endProc

.start:
    mov     [memInit], 0
    mov     [uiState], DBG_UI_RUNNING
    cinvoke wsprintfW, edi, startFormat, ecx, \
            [ebx + EventDataStart.PID], [ebx + EventDataStart.iDmain]
    jmp     .add

.pause:
    mov     [uiState], DBG_UI_PAUSED
    mov     [refresh], 1
    mov     eax, [ebx + EventDataPause.reasone]
    cmp     eax, 6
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
    js      .endProc
    invoke  SendMessageW, [hLogList], LB_SETTOPINDEX, eax, 0

.endProc:
    cmp     [uiState], -1
    je      @F
    stdcall SetDebugState, [uiState]
@@:
    cmp     [refresh], 1
    jne     @F
    stdcall RefreshPanels, 1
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


proc RefreshPanels uses ebx esi edi, resetView
    local regs:DbgRegisters
    local flagText[12]:WORD
    local line[48]:WORD
    local buf[160]:BYTE

    lea     edi, [regs]
    invoke  DbgGetRegisters, [dbgSession], edi
    test    eax, eax
    jz      .endProc

    invoke  SendMessageW, [hRegistersList], WM_SETREDRAW, FALSE, 0 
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
    invoke  SendMessageW, [hRegistersList], WM_SETREDRAW, TRUE, 0 

    lea     esi, [buf]
    invoke  DbgReadMemory, [dbgSession], [edi + DbgRegisters.rEsp], esi, 128
    mov     ebx, eax
    
    stdcall FillStack, [hStackList], [edi + DbgRegisters.rEsp], esi, ebx

    cmp     [memInit], 0
    jne     .memReady
    stdcall GetDataSectionOrBase
    test    eax, eax
    jnz     @F
    mov     eax, [edi + DbgRegisters.rEsp]
@@:
    mov     [memBase], eax
    mov     [memInit], 1
.memReady:
    stdcall RefreshMemory

    mov     eax, [edi + DbgRegisters.rEip]
    mov     [curEip], eax
    stdcall AnalyzeCurrent, eax
    cmp     [resetView], 0
    je      @F
    mov     eax, [curEip]
    mov     [disasmBase], eax
@@:
    stdcall RefreshDisasm

.endProc:
    xor     eax, eax
    ret
endp

proc RefreshDisasm uses ebx esi edi
    local buf[DISASM_VIEW_BYTES + 32]:BYTE

    lea     edi, [buf]
    mov     ecx, (DISASM_VIEW_BYTES + 32) / 4
    xor     eax, eax
    cld
    rep     stosd

    lea     esi, [buf]
    invoke  DbgReadMemory, [dbgSession], [disasmBase], esi, DISASM_VIEW_BYTES
    mov     ebx, eax
    cmp     [DisasmStart], 0
    je      .raw
    stdcall FillCode, [hDisasmList], [disasmBase], esi, ebx
    jmp     .endProc
.raw:
    stdcall FillDump, [hDisasmList], [disasmBase], esi, ebx, 8, 0
.endProc:
    xor     eax, eax
    ret
endp


proc AnalyzeCurrent uses ebx esi edi, eip
    local buf[48]:BYTE
    local text[64]:WORD

    mov     [curIsCall], 0
    mov     [curInsnLen], 0
    mov     eax, [eip]
    mov     [curAddr], eax
    cmp     [DisasmStart], 0
    je      .endProc

    lea     edi, [buf]
    mov     ecx, 12
    xor     eax, eax
    cld
    rep     stosd
    lea     edi, [text]
    mov     ecx, 32
    xor     eax, eax
    rep     stosd

    lea     esi, [buf]
    invoke  DbgReadMemory, [dbgSession], [eip], esi, 32
    test    eax, eax
    jz      .endProc

    lea     edx, [text]
    stdcall [DisasmStart], esi, 32, edx
    cld
    mov     word [text + 126], 0
    test    eax, eax
    jz      .endProc
    cmp     eax, 15
    ja      .endProc
    mov     [curInsnLen], eax
    lea     eax, [text]
    stdcall IsCallText, eax
    mov     [curIsCall], eax

.endProc:
    xor     eax, eax
    ret
endp


proc DisasmGoto, address
    mov     eax, [address]
    mov     [disasmBase], eax
    cmp     [curUiState], DBG_UI_PAUSED
    jne     .endProc
    stdcall RefreshDisasm
.endProc:
    xor     eax, eax
    ret
endp


proc MemoryGoto, address
    mov     eax, [address]
    mov     [memBase], eax
    mov     [memInit], 1
    cmp     [curUiState], DBG_UI_PAUSED
    jne     .endProc
    stdcall RefreshMemory
.endProc:
    xor     eax, eax
    ret
endp


proc GotoDisasmEip
    mov     eax, [curEip]
    test    eax, eax
    jz      .endProc
    stdcall DisasmGoto, eax
.endProc:
    xor     eax, eax
    ret
endp


proc FollowListItem, hList, toDisasm
    stdcall GetListItemData, [hList]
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

proc GetSelectedCodeAddress
    stdcall GetListItemData, [hDisasmList]
    ret
endp


proc GetListItemData, hList
    invoke  SendMessageW, [hList], LB_GETCURSEL, 0, 0
    cmp     eax, -1
    je      .none
    invoke  SendMessageW, [hList], LB_GETITEMDATA, eax, 0
    cmp     eax, -1
    je      .none
    ret
.none:
    xor     eax, eax
    ret
endp


proc ToggleBreakpointAtSelection
    stdcall GetSelectedCodeAddress
    test    eax, eax
    jz      .endProc
    invoke  DbgToggleBreakpoint, [dbgSession], eax
    test    eax, eax
    jz      .endProc
    stdcall RefreshPanels, 0
.endProc:
    xor     eax, eax
    ret
endp


proc RunToCursorAction
    stdcall GetSelectedCodeAddress
    test    eax, eax
    jz      .endProc
    invoke  DbgRunTo, [dbgSession], eax
.endProc:
    xor     eax, eax
    ret
endp


proc IsCallText, pText
    mov     ecx, [pText]
    xor     eax, eax
    cmp     dword [ecx], 0x00610063         ; 'c','a'
    jne     .endProc
    cmp     dword [ecx + 4], 0x006C006C     ; 'l','l'
    jne     .endProc
    movzx   edx, word [ecx + 8]
    cmp     edx, ' '
    je      .yes
    test    edx, edx
    jnz     .endProc
.yes:
    mov     eax, TRUE
.endProc:
    ret
endp


proc StepOverAction
    cmp     [curIsCall], 0
    je      .plain
    mov     eax, [curAddr]
    add     eax, [curInsnLen]
    invoke  DbgRunTo, [dbgSession], eax
    jmp     .endProc
.plain:
    invoke  DbgStep, [dbgSession]
.endProc:
    xor     eax, eax
    ret
endp


proc FillCode uses ebx esi edi, hList, baseAddr, pBuf, total
    local line[128]:WORD
    local text[64]:WORD
    local rowOffset:DWORD
    local insnLen:DWORD
    local codePtr:DWORD
    local remaining:DWORD
    local isBp:DWORD

    invoke  SendMessageW, [hList], WM_SETREDRAW, FALSE, 0 
    invoke  SendMessageW, [hList], LB_RESETCONTENT, 0, 0
    mov     [rowOffset], 0

.next:
    mov     eax, [total]
    sub     eax, [rowOffset]
    jbe     .endProc
    mov     [remaining], eax

    mov     eax, [pBuf]
    add     eax, [rowOffset]
    mov     [codePtr], eax

    lea     edi, [text]
    mov     ecx, 32
    xor     eax, eax
    cld
    rep     stosd

    mov     ecx, [remaining]
    cmp     ecx, 16
    jae     @F
    mov     ecx, 16
@@:
    lea     edx, [text]

    push    ebx
    push    esi
    push    edi
    stdcall [DisasmStart], [codePtr], ecx, edx
    pop     edi
    pop     esi
    pop     ebx
    cld

    mov     word [text + 126], 0

    test    eax, eax
    jz      .endProc
    cmp     eax, 15
    ja      .endProc
    cmp     eax, [remaining]
    ja      .endProc
    mov     [insnLen], eax

    mov     ecx, [baseAddr]
    add     ecx, [rowOffset]
    invoke  DbgIsBreakpoint, [dbgSession], ecx
    mov     [isBp], eax

        xor     edx, edx
    mov     ecx, [baseAddr]
    add     ecx, [rowOffset]
    cmp     ecx, [curEip]
    jne     @F
    mov     edx, 2
@@:
    cmp     [isBp], 0
    je      @F
    inc     edx
@@:
    mov     edx, [codeFormatTable + edx * 4]
    
    mov     ecx, [baseAddr]
    add     ecx, [rowOffset]
    lea     edi, [line]
    cinvoke wsprintfW, edi, edx, ecx
    lea     edi, [edi + eax * 2]

    mov     eax, [insnLen]
    cmp     eax, 8
    jbe     @F
    mov     eax, 8
@@:
    mov     ebx, eax
    stdcall HexBytes, edi, [codePtr], ebx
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

    lea     esi, [text]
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

    lea     ecx, [line]
    invoke  SendMessageW, [hList], LB_ADDSTRING, 0, ecx
    mov     edx, [baseAddr]
    add     edx, [rowOffset]
    invoke  SendMessageW, [hList], LB_SETITEMDATA, eax, edx

    mov     eax, [insnLen]
    add     [rowOffset], eax
    jmp     .next

.endProc:
    invoke  SendMessageW, [hList], WM_SETREDRAW, TRUE, 0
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


proc FillDump uses ebx esi edi, hList, baseAddr, pBuf, total, rowLen, withAscii
    local line[200]:WORD
    local rowOffset:DWORD
    invoke  SendMessageW, [hList], WM_SETREDRAW, FALSE, 0 
    invoke  SendMessageW, [hList], LB_RESETCONTENT, 0, 0
    mov     [rowOffset], 0

.row:
    mov     eax, [total]
    sub     eax, [rowOffset]
    jbe     .endProc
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
    mov     edx, [baseAddr]
    add     edx, [rowOffset]
    invoke  SendMessageW, [hList], LB_SETITEMDATA, eax, edx
    add     [rowOffset], ebx
    jmp     .row

.endProc:
    invoke  SendMessageW, [hList], WM_SETREDRAW, TRUE, 0 
    xor     eax, eax
    ret
endp


proc FillStack uses ebx esi edi, hList, baseAddr, pBuf, total
    local line[40]:WORD
    local value:DWORD

    invoke  SendMessageW, [hList], WM_SETREDRAW, FALSE, 0 
    invoke  SendMessageW, [hList], LB_RESETCONTENT, 0, 0
    mov     ebx, [total]
    shr     ebx, 2
    xor     edi, edi
.next:
    cmp     edi, ebx
    jae     .endProc
    mov     eax, [pBuf]
    mov     eax, [eax + edi * 4]
    mov     [value], eax
    mov     ecx, [baseAddr]
    lea     ecx, [ecx + edi * 4]
    lea     esi, [line]
    cinvoke wsprintfW, esi, stackFormat, ecx, eax
    invoke  SendMessageW, [hList], LB_ADDSTRING, 0, esi
    invoke  SendMessageW, [hList], LB_SETITEMDATA, eax, [value]
    inc     edi
    jmp     .next
.endProc:
    invoke  SendMessageW, [hList], WM_SETREDRAW, TRUE, 0 
    xor     eax, eax
    ret
endp


proc RefreshMemory uses ebx esi
    local memBuf[MEM_VIEW_BYTES]:BYTE

    lea     esi, [memBuf]
    invoke  DbgReadMemory, [dbgSession], [memBase], esi, MEM_VIEW_BYTES
    mov     ebx, eax
    stdcall FillDump, [hMemoryList], [memBase], esi, ebx, 16, 1
    xor     eax, eax
    ret
endp


proc FindDataSection uses ebx esi edi
    local hdr[PE_HEADER_READ]:BYTE

    invoke  DbgGetBaseAddress, [dbgSession]
    test    eax, eax
    jz      .none
    mov     ebx, eax

    lea     esi, [hdr]
    invoke  DbgReadMemory, [dbgSession], ebx, esi, PE_HEADER_READ
    cmp     eax, 64
    jb      .none

    mov     edi, [esi + 3Ch]            ; e_lfanew
    cmp     edi, PE_HEADER_READ - 24
    ja      .none
    cmp     dword [esi + edi], 00004550h
    jne     .none

    movzx   ecx, word [esi + edi + 6]   ; NumberOfSections
    movzx   eax, word [esi + edi + 14h] ; SizeOfOptionalHeader
    lea     edi, [edi + eax + 24]       ; offset of the section table

.loop:
    test    ecx, ecx
    jz      .none
    cmp     edi, PE_HEADER_READ - 40
    ja      .none
    cmp     dword [esi + edi], 7461642Eh        ; '.dat'
    jne     .next
    cmp     dword [esi + edi + 4], 00000061h    ; 'a',0,0,0
    jne     .next
    mov     eax, [esi + edi + 12]               ; VirtualAddress
    add     eax, ebx
    ret
.next:
    add     edi, 40
    dec     ecx
    jmp     .loop

.none:
    xor     eax, eax
    ret
endp


proc GetDataSectionOrBase
    stdcall FindDataSection
    test    eax, eax
    jnz     .endProc
    invoke  DbgGetBaseAddress, [dbgSession]
.endProc:
    ret
endp


proc GotoDataSection
    cmp     [curUiState], DBG_UI_PAUSED
    jne     .endProc
    stdcall GetDataSectionOrBase
    test    eax, eax
    jz      .endProc
    mov     [memBase], eax
    mov     [memInit], 1
    stdcall RefreshMemory
.endProc:
    xor     eax, eax
    ret
endp


proc GotoStack
    local regs:DbgRegisters

    cmp     [curUiState], DBG_UI_PAUSED
    jne     .endProc
    lea     eax, [regs]
    invoke  DbgGetRegisters, [dbgSession], eax
    test    eax, eax
    jz      .endProc
    mov     eax, [regs.rEsp]
    mov     [memBase], eax
    mov     [memInit], 1
    stdcall RefreshMemory
.endProc:
    xor     eax, eax
    ret
endp


proc GotoAddressDialog, hwnd, target
    mov     eax, [target]
    mov     [gotoTarget], eax
    invoke  DialogBoxParamW, [wc.hInstance], IDD_GOTO, [hwnd], GotoDlgProc, 0
    cmp     eax, 1
    jne     .endProc
    cmp     [gotoTarget], 0
    jne     .disasm
    stdcall MemoryGoto, [gotoResult]
    jmp     .endProc
.disasm:
    stdcall DisasmGoto, [gotoResult]
.endProc:
    xor     eax, eax
    ret
endp


proc GotoDlgProc uses ebx, hwnd, uMsg, wParam, lParam
    local buf[40]:WORD
    local value:DWORD

    cmp     [uMsg], WM_INITDIALOG
    je      .init
    cmp     [uMsg], WM_COMMAND
    je      .command
    xor     eax, eax
    jmp     .endProc

.init:
    mov     eax, [memBase]
    cmp     [gotoTarget], 0
    je      @F
    mov     eax, [disasmBase]
@@:
    lea     ebx, [buf]
    cinvoke wsprintfW, ebx, addrOnlyFormat, eax
    invoke  SetDlgItemTextW, [hwnd], IDC_GOTO_EDIT, ebx
    invoke  SendDlgItemMessageW, [hwnd], IDC_GOTO_EDIT, EM_SETSEL, 0, -1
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
    invoke  GetDlgItemTextW, [hwnd], IDC_GOTO_EDIT, ebx, 40
    lea     ecx, [value]
    stdcall ParseHex, ebx, ecx
    test    eax, eax
    jnz     .valid
    invoke  MessageBoxW, [hwnd], invalidAddressText, windowTitle, \
            MB_OK + MB_ICONWARNING
    mov     eax, TRUE
    jmp     .endProc

.valid:
    mov     eax, [value]
    mov     [gotoResult], eax
    invoke  EndDialog, [hwnd], 1
    mov     eax, TRUE
    jmp     .endProc

.cancel:
    invoke  EndDialog, [hwnd], 0
    mov     eax, TRUE

.endProc:
    ret
endp


proc ParseHex uses ebx esi, pText, pValue
    mov     esi, [pText]
.skipSpaces:
    movzx   eax, word [esi]
    cmp     eax, ' '
    jne     @F
    add     esi, 2
    jmp     .skipSpaces
@@:
    cmp     eax, '0'
    jne     .digits
    movzx   edx, word [esi + 2]
    or      edx, 20h
    cmp     edx, 'x'
    jne     .digits
    add     esi, 4

.digits:
    xor     ebx, ebx
    xor     ecx, ecx
.loop:
    movzx   eax, word [esi]
    test    eax, eax
    jz      .end
    cmp     eax, '0'
    jb      .bad
    cmp     eax, '9'
    jbe     .num
    or      eax, 20h
    cmp     eax, 'a'
    jb      .bad
    cmp     eax, 'f'
    ja      .bad
    sub     eax, 'a' - 10
    jmp     .acc
.num:
    sub     eax, '0'
.acc:
    inc     ecx
    cmp     ecx, 8
    ja      .bad
    shl     ebx, 4
    or      ebx, eax
    add     esi, 2
    jmp     .loop

.end:
    test    ecx, ecx
    jz      .bad
    mov     eax, [pValue]
    mov     [eax], ebx
    mov     eax, TRUE
    ret

.bad:
    xor     eax, eax
    ret
endp


proc ShowContextMenu uses ebx esi edi, hwnd, hCtl, lParam
    local pt:POINT
    local ptc:POINT

    mov     eax, [hCtl]
    mov     esi, memMenuTable
    cmp     eax, [hMemoryList]
    je      .have
    mov     esi, codeMenuTable
    cmp     eax, [hDisasmList]
    je      .have
    mov     esi, stackMenuTable
    cmp     eax, [hStackList]
    je      .have
    xor     eax, eax
    ret

.have:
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
    invoke  ScreenToClient, [hCtl], eax
    mov     eax, [ptc.y]
    shl     eax, 16
    mov     ecx, [ptc.x]
    and     ecx, 0FFFFh
    or      eax, ecx
    invoke  SendMessageW, [hCtl], 01A9h, 0, eax       ; LB_ITEMFROMPOINT
    test    eax, 0FFFF0000h
    jnz     .deselect
    invoke  SendMessageW, [hCtl], LB_SETCURSEL, eax, 0
    jmp     .focus
.deselect:
    invoke  SendMessageW, [hCtl], LB_SETCURSEL, -1, 0
.focus:
    invoke  SetFocus, [hCtl]

    invoke  CreatePopupMenu
    test    eax, eax
    jz      .fail
    mov     ebx, eax
.addLoop:
    mov     eax, [esi]
    test    eax, eax
    jz      .show
    invoke  AppendMenuW, ebx, MF_STRING, eax, [esi + 4]
    add     esi, 8
    jmp     .addLoop

.show:
    invoke  TrackPopupMenu, ebx, TPM_RIGHTBUTTON, [pt.x], [pt.y], 0, [hwnd], NULL
    invoke  DestroyMenu, ebx
    mov     eax, TRUE
    ret

.fail:
    xor     eax, eax
    ret
endp