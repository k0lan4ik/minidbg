;  Debug session 

proc ActionOpen uses esi edi, cmd
    local ofn:OPENFILENAME
    local filePath[MAX_PATH]:WORD

    lea     edi, [ofn]
    mov     ecx, sizeof.OPENFILENAME
    xor     eax, eax
    rep     stosb
    mov     word [filePath], ax

    mov     [ofn.lStructSize], sizeof.OPENFILENAME
    mov     eax, [hMainWnd]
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
    jz      .endProc

    xor     eax, eax
    cmp     [optBreakEntry], 0
    je      @F
    mov     eax, DBG_OPT_BREAK_AT_ENTRY
@@:
    invoke  DbgSetOptions, [dbgSession], eax

    lea     eax, [filePath]
    invoke  DbgStart, [dbgSession], eax
    test    eax, eax
    jz      .startFailed

    stdcall SetDebugState, DBG_UI_RUNNING
    xor     eax, eax
    ret

.startFailed:
    invoke  MessageBoxW, [hMainWnd], errorStartText, windowTitle, \
            MB_OK + MB_ICONERROR
.endProc:
    xor     eax, eax
    ret
endp

; Called by the core on its worker thread for every event. The event belongs to
; the GUI from now on. The callback only puts it into the window message queue;
; the GUI thread shows it and frees it (HandleCoreEvent).
proc CoreEventCallback, context, pEvent
    invoke  PostMessageW, [context], WM_DBG_EVENT, 0, [pEvent]
    test    eax, eax
    jnz     .endProc
    stdcall [DbgFreeEvent], [pEvent]        ; the message queue is full: do not leak the event
.endProc:
    xor     eax, eax
    ret
endp

; WM_DBG_EVENT: lParam is the event passed by the core.
proc HandleCoreEvent uses ebx, pEvent
    mov     ebx, [pEvent]
    test    ebx, ebx
    jz      .endProc
    stdcall LogEvent, ebx
    stdcall [DbgFreeEvent], ebx
.endProc:
    xor     eax, eax
    ret
endp

proc LogEvent uses ebx esi edi, slot
    local buffer[1100]:WORD
    local uiState:DWORD
    local refresh:DWORD

    mov     [uiState], -1
    mov     [refresh], 0                ; 1: refresh panels, 2: clear panels, 3: clear and reset the model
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
    mov     [refresh], 3
    mov     [uiState], DBG_UI_RUNNING
    cinvoke wsprintfW, edi, startFormat, ecx, \
            [ebx + EventDataStart.PID], [ebx + EventDataStart.iDmain]
    jmp     .add

.pause:
    mov     [uiState], DBG_UI_PAUSED
    mov     [refresh], 1
    mov     eax, [ebx + EventDataPause.reasone]
    cmp     eax, PAUSE_REASON_MAX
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
    mov     [refresh], 3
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
    cmp     eax, LOG_LIMIT
    jbe     @F
    invoke  SendMessageW, [hLogList], LB_DELETESTRING, 0, 0     ; returns the remaining count
@@:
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
    jb      @F
    stdcall ClearPanels
    cmp     [refresh], 3
    jne     @F
    stdcall ResetModel
@@:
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

;  Panels 

proc ClearPanels uses esi
    xor     esi, esi
    mov     [stackRows], esi
    mov     [frameCount], esi
    invoke  SendMessageW, [hRegistersList], LB_RESETCONTENT, esi, esi
    invoke  SendMessageW, [hStackList], LVX_SETITEMCOUNT, esi, esi
    invoke  SendMessageW, [hDisasmList], LVX_SETITEMCOUNT, esi, esi
    mov     eax, esi
    ret
endp

proc RefreshPanels uses ebx esi edi, resetView
    local regs:DbgRegisters

    lea     edi, [regs]
    invoke  DbgGetRegisters, [dbgSession], edi
    test    eax, eax
    jz      .endProc

    stdcall FillRegisters, edi

    stdcall BuildFrames, edi
    stdcall StackLoad, [edi + DbgRegisters.rEsp]

    inc     dword [memEpoch]
    cmp     [memInit], 0
    jne     .memReady
    stdcall GetDataSectionOrBase
    test    eax, eax
    jnz     @F
    mov     eax, [edi + DbgRegisters.rEsp]
@@:
    mov     [memBase], eax
    mov     [memInit], 1
    stdcall MemoryShow, eax
    jmp     .memDone
.memReady:
    invoke  InvalidateRect, [hMemoryList], NULL, FALSE
.memDone:

    mov     eax, [edi + DbgRegisters.rEip]
    mov     [curEip], eax
    stdcall AnalyzeCurrent, eax
    cmp     [resetView], 0
    je      .redrawCode
    mov     eax, [curEip]
    mov     [disasmBase], eax
    stdcall DisasmShowAt, eax, DISASM_CTX_LINES
    jmp     .endProc
.redrawCode:
    invoke  InvalidateRect, [hDisasmList], NULL, FALSE

.endProc:
    xor     eax, eax
    ret
endp

; Fills the registers list. The registers go in groups, a blank row separates the groups.
; The item data of a row is the register index, REG_COUNT for the FLAGS row, -1 for a separator.
proc FillRegisters uses ebx esi edi, pRegs
    local flagText[12]:WORD
    local line[48]:WORD

    mov     edi, [pRegs]
    invoke  SendMessageW, [hRegistersList], WM_SETREDRAW, FALSE, 0
    invoke  SendMessageW, [hRegistersList], LB_RESETCONTENT, 0, 0
    xor     ebx, ebx
.regLoop:
    mov     eax, REG_GROUP_STARTS
    bt      eax, ebx
    jnc     @F
    invoke  SendMessageW, [hRegistersList], LB_ADDSTRING, 0, emptyText
    invoke  SendMessageW, [hRegistersList], LB_SETITEMDATA, eax, -1
@@:
    mov     eax, [regTable + ebx * 8]
    mov     edx, [regTable + ebx * 8 + 4]
    mov     ecx, [edi + edx]
    lea     esi, [line]
    cinvoke wsprintfW, esi, regFormat, eax, ecx
    invoke  SendMessageW, [hRegistersList], LB_ADDSTRING, 0, esi
    invoke  SendMessageW, [hRegistersList], LB_SETITEMDATA, eax, ebx

    cmp     ebx, REG_INDEX_EFL
    jne     .next
    lea     esi, [flagText]
    stdcall BuildFlagsText, [edi + DbgRegisters.rEflags], esi
    lea     ecx, [line]
    cinvoke wsprintfW, ecx, flagsFormat, esi
    lea     ecx, [line]
    invoke  SendMessageW, [hRegistersList], LB_ADDSTRING, 0, ecx
    invoke  SendMessageW, [hRegistersList], LB_SETITEMDATA, eax, REG_COUNT
.next:
    inc     ebx
    cmp     ebx, REG_COUNT
    jb      .regLoop

    invoke  SendMessageW, [hRegistersList], WM_SETREDRAW, TRUE, 0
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

;  Execution commands 

proc ActionContinue, cmd
    invoke  DbgResume, [dbgSession]
    xor     eax, eax
    ret
endp

proc ActionPause, cmd
    invoke  DbgPause, [dbgSession]
    xor     eax, eax
    ret
endp

proc ActionStep, cmd
    invoke  DbgStep, [dbgSession]
    xor     eax, eax
    ret
endp

proc StepOverAction, cmd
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

proc RunToCursorAction, cmd
    stdcall GetSelectedCodeAddress
    test    eax, eax
    jz      .endProc
    invoke  DbgRunTo, [dbgSession], eax
.endProc:
    xor     eax, eax
    ret
endp

proc ActionStop, cmd
    invoke  DbgStop, [dbgSession]
    xor     eax, eax
    ret
endp

proc ToggleBreakpointAtSelection, cmd
    stdcall GetSelectedCodeAddress
    test    eax, eax
    jz      .endProc
    invoke  DbgToggleBreakpoint, [dbgSession], eax
    test    eax, eax
    jz      .endProc
    invoke  InvalidateRect, [hDisasmList], NULL, FALSE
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

;  Navigation 

proc ActionGotoAddress, cmd
    invoke  GetFocus
    xor     ecx, ecx
    cmp     eax, [hDisasmList]
    sete    cl
    stdcall GotoAddressDialog, [hMainWnd], ecx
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
    cinvoke wsprintfW, ebx, addrFormat, eax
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

proc DisasmGoto, address
    mov     eax, [address]
    mov     [disasmBase], eax
    cmp     [curUiState], DBG_UI_PAUSED
    jne     .endProc
    stdcall DisasmShowAt, [address], 0
    stdcall CodeFindIndex, [address]
    cmp     eax, -1
    je      .endProc
    stdcall ListSelect, [hDisasmList], eax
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
    stdcall MemoryShow, [address]
.endProc:
    xor     eax, eax
    ret
endp

proc GotoDisasmEip, cmd
    mov     eax, [curEip]
    test    eax, eax
    jz      .endProc
    stdcall DisasmGoto, eax
.endProc:
    xor     eax, eax
    ret
endp

proc GotoDataSection, cmd
    cmp     [curUiState], DBG_UI_PAUSED
    jne     .endProc
    stdcall GetDataSectionOrBase
    test    eax, eax
    jz      .endProc
    mov     [memBase], eax
    mov     [memInit], 1
    stdcall MemoryShow, [memBase]
.endProc:
    xor     eax, eax
    ret
endp

proc GotoStack, cmd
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
    stdcall MemoryShow, [memBase]
.endProc:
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

proc ActionDisasmHere, cmd
    stdcall FollowListItem, [hMemoryList], 1
    xor     eax, eax
    ret
endp

proc ActionStackDisasm, cmd
    stdcall FollowListItem, [hStackList], 1
    xor     eax, eax
    ret
endp

proc ActionStackMemory, cmd
    stdcall FollowListItem, [hStackList], 0
    xor     eax, eax
    ret
endp

;  Window commands 

proc ActionExit, cmd
    invoke  DestroyWindow, [hMainWnd]
    xor     eax, eax
    ret
endp


