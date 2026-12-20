;  Window creation 

proc CreateChild, class, style, id, hwnd, hInstance
    invoke  CreateWindowExW, WS_EX_CLIENTEDGE, [class], NULL, [style], \
            0, 0, 0, 0, [hwnd], [id], [hInstance], NULL
    ret
endp

proc CreateControls uses ebx esi edi, hwnd, hInstance
    xor     esi, esi
    invoke  CreateWindowExW, esi, toolbarClass, esi, \
            WS_CHILD + WS_VISIBLE + TBSTYLE_FLAT + TBSTYLE_TOOLTIPS + CCS_NODIVIDER, \
            esi, esi, esi, esi, [hwnd], IDC_TOOLBAR, [hInstance], esi
    test    eax, eax
    jz      .fail
    mov     [hToolbar], eax
    invoke  SendMessageW, eax, TB_BUTTONSTRUCTSIZE, 20, esi

    invoke  ImageList_LoadImageW, [hInstance], IDB_TOOLBAR, TOOLBAR_ICON_SIZE, esi, \
            TOOLBAR_MASK_COLOR, IMAGE_BITMAP, LR_CREATEDIBSECTION
    test    eax, eax
    jz      .fail
    mov     [hToolbarImages], eax
    invoke  SendMessageW, [hToolbar], TB_SETIMAGELIST, esi, eax
    invoke  SendMessageW, [hToolbar], TB_ADDBUTTONS, TOOLBAR_ITEMS, toolbarButtons
    invoke  SendMessageW, [hToolbar], TB_AUTOSIZE, esi, esi

    stdcall CreateChild, listViewClass, LIST_VIEW_WINDOW_STYLE, IDC_DISASM_LIST, [hwnd], [hInstance]
    test    eax, eax
    jz      .fail
    mov     [hDisasmList], eax
    stdcall InitListView, eax, columnsCode

    stdcall CreateChild, listBoxClass, REGISTERS_WINDOW_STYLE, IDC_REGISTERS_LIST, [hwnd], [hInstance]
    test    eax, eax
    jz      .fail
    mov     [hRegistersList], eax

    stdcall CreateChild, listViewClass, LIST_VIEW_WINDOW_STYLE, IDC_MEMORY_LIST, [hwnd], [hInstance]
    test    eax, eax
    jz      .fail
    mov     [hMemoryList], eax
    stdcall InitListView, eax, columnsMemory

    stdcall CreateChild, listViewClass, LIST_VIEW_WINDOW_STYLE, IDC_STACK_LIST, [hwnd], [hInstance]
    test    eax, eax
    jz      .fail
    mov     [hStackList], eax
    stdcall InitListView, eax, columnsStack

    stdcall CreateChild, listBoxClass, LOG_WINDOW_STYLE, IDC_LOG_LIST, [hwnd], [hInstance]
    test    eax, eax
    jz      .fail
    mov     [hLogList], eax

    invoke  CreateWindowExW, esi, statusBarClass, esi, \
            WS_CHILD + WS_VISIBLE + CCS_BOTTOM, \
            esi, esi, esi, esi, [hwnd], IDC_STATUS_BAR, [hInstance], esi
    test    eax, eax
    jz      .fail
    mov     [hStatusBar], eax

    stdcall ModelInit
    test    eax, eax
    jz      .fail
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

;  Layout 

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

;  Panel splitters 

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

;  View menu 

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

    mov     ecx, MF_UNCHECKED
    cmp     [stackMode], 0
    je      @F
    mov     ecx, MF_CHECKED
@@:
    invoke  CheckMenuItem, ebx, IDM_VIEW_FRAMES, ecx

    mov     ecx, MF_UNCHECKED
    cmp     [optBreakEntry], 0
    je      @F
    mov     ecx, MF_CHECKED
@@:
    invoke  CheckMenuItem, ebx, IDM_DEBUG_ENTRY, ecx

.endProc:
    xor     eax, eax
    ret
endp

proc ToggleStackMode, cmd
    xor     dword [stackMode], 1
    stdcall SetStackColumns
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

;  Context menu 

proc ShowContextMenu uses ebx esi edi, hwnd, hCtl, lParam
    local pt:POINT
    local ptc:POINT
    local hti[6]:DWORD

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
    cmp     eax, [hRegistersList]
    jne     @F
    stdcall ShowRegisterMenu, [hwnd], [lParam]
    ret
@@:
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
    mov     eax, [ptc.x]
    mov     [hti], eax
    mov     eax, [ptc.y]
    mov     [hti + 4], eax
    lea     eax, [hti]
    invoke  SendMessageW, [hCtl], LVX_HITTEST, 0, eax
    stdcall ListSelect, [hCtl], eax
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