format PE GUI 4.0
entry EntryPoint

include 'ENCODING/UTF8.INC'
include 'WIN32W.INC'
include 'resources.h.asm'
include '../core/core.h.asm'

DBG_API_VERSION = 00000001h


section '.data' data readable writeable

    className       du 'MiniDbgWindow', 0
    windowTitle     du 'MiniDbg', 0
    dllName         du 'miniDbgCore.dll', 0
    disasmDllName   du 'DISASSEMBLER.DLL', 0

    errorText           du 'Failed to create the window.', 0
    errorLoadDll        du 'Failed to load miniDbgCore.dll', 0
    errorVersionCore    du 'Unsupported miniDbgCore.dll version', 0
    errorCreateDbg      du 'Failed to create a debug session', 0

    nameDbgGetApiVersion    db 'DbgGetApiVersion', 0
    nameDbgCreate           db 'DbgCreate', 0
    nameDbgDestroy          db 'DbgDestroy', 0
    nameDbgStart            db 'DbgStart', 0
    nameDbgPollEvent        db 'DbgPollEvent', 0
    nameDbgResume           db 'DbgResume', 0
    nameDbgStep             db 'DbgStep', 0
    nameDbgPause            db 'DbgPause', 0
    nameDbgStop             db 'DbgStop', 0
    nameDbgGetRegisters     db 'DbgGetRegisters', 0
    nameDbgToggleBreakpoint db 'DbgToggleBreakpoint', 0
    nameDbgRunTo            db 'DbgRunTo', 0
    nameDbgIsBreakpoint     db 'DbgIsBreakpoint', 0
    nameDbgReadMemory       db 'DbgReadMemory', 0
    nameDbgGetBaseAddress   db 'DbgGetBaseAddress', 0
    
    nameDisStart            db 'DisStart', 0

    include 'resources.d.asm'

    wc              WNDCLASSEX sizeof.WNDCLASSEX, 0, WindowProc, 0, 0, \
                        NULL, NULL, NULL, COLOR_WINDOW + 1, IDR_MAIN_MENU, \
                        className, NULL

    msg             MSG

    coreModule      dd 0
    disasmModule    dd 0
    dbgSession      dd 0
    hMainWnd        dd 0
    hAccel          dd 0

    DbgGetApiVersion    dd ?
    DbgCreate           dd ?
    DbgDestroy          dd ?
    DbgStart            dd ?
    DbgPollEvent        dd ?
    DbgResume           dd ?
    DbgStep             dd ?
    DbgPause            dd ?
    DbgStop             dd ?
    DbgGetRegisters     dd ?
    DbgToggleBreakpoint dd ?
    DbgIsBreakpoint     dd ?
    DbgReadMemory       dd ?
    DbgRunTo            dd ?
    DbgGetBaseAddress       dd ?


    DisasmStart         dd 0


section '.text' code readable executable

proc EntryPoint
    invoke  GetModuleHandleW, NULL
    mov     [wc.hInstance], eax

    invoke  LoadIconW, [wc.hInstance], IDI_MAIN
    mov     [wc.hIcon], eax
    invoke  LoadImageW, [wc.hInstance], IDI_MAIN, 1, 16, 16, 0    ; IMAGE_ICON
    mov     [wc.hIconSm], eax

    invoke  RegisterClassExW, wc
    test    eax, eax
    jz      .errorRegister

    invoke  LoadAcceleratorsW, [wc.hInstance], IDR_ACCEL
    mov     [hAccel], eax

    invoke  LoadLibraryW, dllName
    test    eax, eax
    jz      .errorLoadDll
    mov     [coreModule], eax

    invoke  GetProcAddress, [coreModule], nameDbgGetApiVersion
    test    eax, eax
    jz      .errorFreeLibrary
    mov     [DbgGetApiVersion], eax

    stdcall [DbgGetApiVersion]
    cmp     eax, DBG_API_VERSION
    jne     .errorVersion

    invoke  GetProcAddress, [coreModule], nameDbgCreate
    test    eax, eax
    jz      .errorFreeLibrary
    mov     [DbgCreate], eax

    invoke  GetProcAddress, [coreModule], nameDbgDestroy
    test    eax, eax
    jz      .errorFreeLibrary
    mov     [DbgDestroy], eax

    invoke  GetProcAddress, [coreModule], nameDbgStart
    test    eax, eax
    jz      .errorFreeLibrary
    mov     [DbgStart], eax

    invoke  GetProcAddress, [coreModule], nameDbgPollEvent
    test    eax, eax
    jz      .errorFreeLibrary
    mov     [DbgPollEvent], eax

    invoke  GetProcAddress, [coreModule], nameDbgResume
    test    eax, eax
    jz      .errorFreeLibrary
    mov     [DbgResume], eax

    invoke  GetProcAddress, [coreModule], nameDbgStep
    test    eax, eax
    jz      .errorFreeLibrary
    mov     [DbgStep], eax

    invoke  GetProcAddress, [coreModule], nameDbgPause
    test    eax, eax
    jz      .errorFreeLibrary
    mov     [DbgPause], eax

    invoke  GetProcAddress, [coreModule], nameDbgStop
    test    eax, eax
    jz      .errorFreeLibrary
    mov     [DbgStop], eax

    invoke  GetProcAddress, [coreModule], nameDbgGetRegisters
    test    eax, eax
    jz      .errorFreeLibrary
    mov     [DbgGetRegisters], eax

    invoke  GetProcAddress, [coreModule], nameDbgToggleBreakpoint
    test    eax, eax
    jz      .errorFreeLibrary
    mov     [DbgToggleBreakpoint], eax

    invoke  GetProcAddress, [coreModule], nameDbgIsBreakpoint
    test    eax, eax
    jz      .errorFreeLibrary
    mov     [DbgIsBreakpoint], eax

    invoke  GetProcAddress, [coreModule], nameDbgRunTo
    test    eax, eax
    jz      .errorFreeLibrary
    mov     [DbgRunTo], eax

    invoke  GetProcAddress, [coreModule], nameDbgReadMemory
    test    eax, eax
    jz      .errorFreeLibrary
    mov     [DbgReadMemory], eax

    invoke  GetProcAddress, [coreModule], nameDbgGetBaseAddress
    test    eax, eax
    jz      .errorFreeLibrary
    mov     [DbgGetBaseAddress], eax

    invoke  LoadLibraryW, disasmDllName
    mov     [disasmModule], eax
    test    eax, eax
    jz      @F
    invoke  GetProcAddress, [disasmModule], nameDisStart
    mov     [DisasmStart], eax
@@:

    stdcall [DbgCreate]
    test    eax, eax
    jz      .errorCreate
    mov     [dbgSession], eax

    invoke  InitCommonControlsEx, icc
    test    eax, eax
    jz      .errorProc

    invoke  CreateWindowExW, 0, className, windowTitle, \
        WS_OVERLAPPEDWINDOW + WS_VISIBLE + WS_CLIPCHILDREN, \
        CW_USEDEFAULT, CW_USEDEFAULT, 900, 600, \
        NULL, NULL, [wc.hInstance], NULL
    test    eax, eax
    jz      .errorProc
    mov     [hMainWnd], eax

.messageLoop:
    invoke  GetMessageW, msg, NULL, 0, 0
    test    eax, eax
    jz      .exitProc

    invoke  TranslateAcceleratorW, [hMainWnd], [hAccel], msg
    test    eax, eax
    jnz     .messageLoop

    invoke  TranslateMessage, msg
    invoke  DispatchMessageW, msg
    jmp     .messageLoop

.errorRegister:
    invoke  MessageBoxW, NULL, errorText, windowTitle, MB_OK + MB_ICONERROR
    invoke  ExitProcess, 1

.errorLoadDll:
    invoke  MessageBoxW, NULL, errorLoadDll, windowTitle, MB_OK + MB_ICONERROR
    invoke  ExitProcess, 1

.errorVersion:
    invoke  MessageBoxW, NULL, errorVersionCore, windowTitle, MB_OK + MB_ICONERROR
    jmp     .errorFreeLibrary

.errorCreate:
    invoke  MessageBoxW, NULL, errorCreateDbg, windowTitle, MB_OK + MB_ICONERROR
    jmp     .errorFreeLibrary

.errorProc:
    invoke  MessageBoxW, NULL, errorText, windowTitle, MB_OK + MB_ICONERROR
    stdcall [DbgDestroy], [dbgSession]

.errorFreeLibrary:
    cmp     [disasmModule], 0
    je      @F
    invoke  FreeLibrary, [disasmModule]
@@:
    invoke  FreeLibrary, [coreModule]
    invoke  ExitProcess, 1

.exitProc:
    mov     eax, [dbgSession]
    test    eax, eax
    jz      .freeAndExit
    stdcall [DbgDestroy], [dbgSession]

.freeAndExit:
    cmp     [disasmModule], 0
    je      @F
    invoke  FreeLibrary, [disasmModule]
@@:
    invoke  FreeLibrary, [coreModule]
    invoke  ExitProcess, [msg.wParam]
endp


proc WindowProc hwnd, uMsg, wParam, lParam
    cmp     [uMsg], WM_CREATE
    je      .create
    cmp     [uMsg], WM_COMMAND
    je      .command
    cmp     [uMsg], WM_NOTIFY        
    je      .notify
    cmp     [uMsg], WM_CONTEXTMENU
    je      .contextMenu
    cmp     [uMsg], WM_SIZE
    je      .size
    cmp     [uMsg], WM_DBG_UP
    je      .extUp
    cmp     [uMsg], WM_DBG_DOWN
    je      .extDown
    cmp     [uMsg], WM_DBG_MEM
    je      .extMem
    cmp     [uMsg], WM_DBG_REBUILD
    je      .extRebuild
    cmp     [uMsg], WM_GETMINMAXINFO
    je      .minMax
    cmp     [uMsg], WM_SETCURSOR
    je      .setCursor
    cmp     [uMsg], WM_LBUTTONDOWN
    je      .lbuttonDown
    cmp     [uMsg], WM_MOUSEMOVE
    je      .mouseMove
    cmp     [uMsg], WM_LBUTTONUP
    je      .lbuttonUp
    cmp     [uMsg], WM_CAPTURECHANGED      
    je      .captureChanged
    cmp     [uMsg], WM_DESTROY
    je      .destroy
    invoke  DefWindowProcW, [hwnd], [uMsg], [wParam], [lParam]
    jmp     .endProc

.create:
    stdcall CreateControls, [hwnd], [wc.hInstance]
    test    eax, eax
    jz      .createFailed

    stdcall ApplyFonts
    stdcall UpdateViewMenu, [hwnd]
    stdcall SetDebugState, DBG_UI_IDLE
    xor     eax, eax
    jmp     .endProc

.createFailed:
    mov     eax, -1
    jmp     .endProc

.size:
    cmp     [wParam], SIZE_MINIMIZED
    je      @F

    mov     eax, [lParam]
    movzx   ecx, ax
    mov     eax, [lParam]
    shr     eax, 16
    movzx   edx, ax
    stdcall LayoutControls, [hwnd], ecx, edx
@@:
    xor     eax, eax
    jmp     .endProc

.command:
    mov     eax, [wParam]
    and     eax, 0FFFFh


    cmp     eax, IDM_DEBUG_START
    je      .fileOpen
    cmp     eax, IDM_FILE_OPEN
    je      .fileOpen

    cmp     eax, IDM_DEBUG_CONTINUE
    je      .continueClicked

    cmp     eax, IDM_DEBUG_PAUSE
    je      .pauseClicked

    cmp     eax, IDM_DEBUG_STEP
    je      .stepClicked

    cmp     eax, IDM_DEBUG_STEPOVER
    je      .stepOverClicked

    cmp     eax, IDM_DEBUG_RUNTO
    je      .runToClicked

    cmp     eax, IDM_DEBUG_TOGGLEBP
    je      .toggleBpClicked

    cmp     eax, IDM_DEBUG_STOP
    je      .stopClicked

    cmp     eax, IDC_DISASM_LIST
    je      .disasmNotify

    cmp     eax, IDM_FILE_EXIT
    je      .exitMenu

    cmp     eax, IDM_HELP_ABOUT
    je      .aboutClicked

    cmp     eax, IDM_GOTO_ADDR
    je      .gotoAddr
    cmp     eax, IDM_GOTO_DATA
    je      .gotoData
    cmp     eax, IDM_GOTO_ESP
    je      .gotoEsp
    cmp     eax, IDM_DISASM_EIP
    je      .disasmEip
    cmp     eax, IDM_DISASM_HERE
    je      .disasmHere
    cmp     eax, IDM_STACK_DISASM
    je      .stackDisasm
    cmp     eax, IDM_STACK_MEMORY
    je      .stackMemory

    cmp     eax, IDM_VIEW_FRAMES
    je      .toggleFrames

    lea     ecx, [eax - IDM_VIEW_DISASSEMBLY]
    cmp     ecx, VIEW_COUNT
    jb      .viewToggle

    xor     eax, eax
    jmp     .endProc

    xor     eax, eax
    jmp     .endProc

.fileOpen:
    stdcall ShowOpenFileDialog, [hwnd]
    xor     eax, eax
    jmp     .endProc

.continueClicked:
    stdcall [DbgResume], [dbgSession]
    xor     eax, eax
    jmp     .endProc

.pauseClicked:
    stdcall [DbgPause], [dbgSession]
    xor     eax, eax
    jmp     .endProc

.stepClicked:
    stdcall [DbgStep], [dbgSession]
    xor     eax, eax
    jmp     .endProc

.stepOverClicked:
    stdcall StepOverAction
    xor     eax, eax
    jmp     .endProc

.runToClicked:
    stdcall RunToCursorAction
    xor     eax, eax
    jmp     .endProc

.toggleBpClicked:
    stdcall ToggleBreakpointAtSelection
    xor     eax, eax
    jmp     .endProc

.toggleFrames:
    stdcall ToggleStackMode
    xor     eax, eax
    jmp     .endProc

.stopClicked:
    stdcall [DbgStop], [dbgSession]
    xor     eax, eax
    jmp     .endProc

.gotoAddr:
    invoke  GetFocus
    xor     ecx, ecx
    cmp     eax, [hDisasmList]
    jne     @F
    mov     ecx, 1
@@:
    stdcall GotoAddressDialog, [hwnd], ecx
    xor     eax, eax
    jmp     .endProc

.disasmEip:
    stdcall GotoDisasmEip
    xor     eax, eax
    jmp     .endProc

.disasmHere:
    stdcall FollowListItem, [hMemoryList], 1
    xor     eax, eax
    jmp     .endProc

.stackDisasm:
    stdcall FollowListItem, [hStackList], 1
    xor     eax, eax
    jmp     .endProc

.stackMemory:
    stdcall FollowListItem, [hStackList], 0
    xor     eax, eax
    jmp     .endProc

.gotoData:
    stdcall GotoDataSection
    xor     eax, eax
    jmp     .endProc

.gotoEsp:
    stdcall GotoStack
    xor     eax, eax
    jmp     .endProc

.disasmNotify:
    mov     eax, [wParam]
    shr     eax, 16
    cmp     eax, 2                      ; LBN_DBLCLK
    jne     @F
    stdcall ToggleBreakpointAtSelection
@@:
    xor     eax, eax
    jmp     .endProc

.viewToggle:
    stdcall ToggleView, eax
    xor     eax, eax
    jmp     .endProc

.aboutClicked:
    invoke  MessageBoxW, [hwnd], aboutText, aboutTitle, MB_OK + MB_ICONINFORMATION
    xor     eax, eax
    jmp     .endProc

.exitMenu:
    invoke  DestroyWindow, [hwnd]
    xor     eax, eax
    jmp     .endProc

.minMax:
    mov     eax, [lParam]
    mov     dword [eax + 24], MIN_WINDOW_WIDTH     ; MINMAXINFO.ptMinTrackSize
    mov     dword [eax + 28], MIN_WINDOW_HEIGHT
    xor     eax, eax
    jmp     .endProc

.notify:
    mov     ecx, [lParam]
    mov     eax, [ecx + 8]
    cmp     eax, LVX_NOTIFY_GETDISPINFOW
    je      .listNotify
    cmp     eax, LVX_NOTIFY_CACHEHINT
    je      .listNotify
    cmp     eax, LVX_NOTIFY_DBLCLK
    je      .listNotify
    cmp     eax, 0FFFFFDEEh                    ; TTN_GETDISPINFOW
    jne     .notifyDone
    mov     eax, [ecx + 4]
    mov     edx, tipTable
.tipLoop:
    cmp     dword [edx], 0
    je      .notifyDone
    cmp     [edx], eax
    je      .tipFound
    add     edx, 8
    jmp     .tipLoop
.tipFound:
    mov     eax, [edx + 4]
    mov     [ecx + 12], eax
    jmp     .notifyDone
.listNotify:
    stdcall HandleListNotify, ecx
.notifyDone:
    xor     eax, eax
    jmp     .endProc

.extUp:
    stdcall DisasmExtendUp
    xor     eax, eax
    jmp     .endProc

.extDown:
    stdcall DisasmExtendDown
    xor     eax, eax
    jmp     .endProc

.extMem:
    stdcall MemoryMaybeRecenter
    xor     eax, eax
    jmp     .endProc

.extRebuild:
    stdcall DisasmRebuildView
    xor     eax, eax
    jmp     .endProc

.setCursor:
    stdcall SplitterSetCursor, [hwnd], [wParam]
    test    eax, eax
    jnz     .endProc
    invoke  DefWindowProcW, [hwnd], [uMsg], [wParam], [lParam]
    jmp     .endProc

.lbuttonDown:
    movsx   ecx, word [lParam]
    movsx   edx, word [lParam + 2]
    stdcall SplitterHitTest, ecx, edx
    mov     [dragIndex], eax
    cmp     eax, -1
    je      @F
    invoke  SetCapture, [hwnd]
@@:
    xor     eax, eax
    jmp     .endProc

.mouseMove:
    cmp     [dragIndex], -1
    je      @F
    movsx   ecx, word [lParam]
    movsx   edx, word [lParam + 2]
    stdcall SplitterDrag, [hwnd], [dragIndex], ecx, edx
@@:
    xor     eax, eax
    jmp     .endProc

.lbuttonUp:
    cmp     [dragIndex], -1
    je      @F
    mov     [dragIndex], -1
    invoke  ReleaseCapture
@@:
    xor     eax, eax
    jmp     .endProc

.captureChanged:
    mov     [dragIndex], -1
    xor     eax, eax
    jmp     .endProc

.contextMenu:
    stdcall ShowContextMenu, [hwnd], [wParam], [lParam]
    test    eax, eax
    jnz     .endProc
    invoke  DefWindowProcW, [hwnd], [uMsg], [wParam], [lParam]
    jmp     .endProc

.destroy:
    invoke  KillTimer, [hwnd], TIMER_ID
    invoke  ImageList_Destroy, [hToolbarImages]
    invoke  PostQuitMessage, 0
    xor     eax, eax

.endProc:
    ret
endp


    include 'controls.asm'
    include 'model.asm'


section '.rsrc' resource data readable
    include 'resources.asm'


section '.idata' import data readable writeable
    library kernel32, 'KERNEL32.DLL', \
            user32,   'USER32.DLL', \
            gdi32,    'GDI32.DLL', \
            comdlg32, 'comdlg32.dll', \
            comctl32, 'comctl32.dll'

    include 'API/KERNEL32.INC'
    include 'API/USER32.INC'
    include 'API/GDI32.INC'
    include 'API/COMDLG32.INC'
    include 'API/COMCTL32.INC'


section '.reloc' fixups data readable discardable