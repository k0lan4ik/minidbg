format PE GUI 4.0
entry EntryPoint

include 'ENCODING/UTF8.INC'
include 'WIN32W.INC'
include 'resources.h.asm'
include '../core/core.h.asm'

DBG_API_VERSION = 00010004h


section '.data' data readable writeable

    ;  application strings 
    className           du 'MiniDbgWindow', 0
    windowTitle         du 'MiniDbg', 0
    dllName             du 'miniDbgCore.dll', 0
    disasmDllName       du 'DISASSEMBLER.DLL', 0

    errorText           du 'Failed to create the window.', 0
    errorLoadDll        du 'Failed to load miniDbgCore.dll', 0
    errorVersionCore    du 'Unsupported miniDbgCore.dll version', 0
    errorCreateDbg      du 'Failed to create a debug session', 0

    ;  core library imports 
    nameDbgGetApiVersion    db 'DbgGetApiVersion', 0
    nameDbgCreate           db 'DbgCreate', 0
    nameDbgDestroy          db 'DbgDestroy', 0
    nameDbgStart            db 'DbgStart', 0
    nameDbgSetEventCallback db 'DbgSetEventCallback', 0
    nameDbgFreeEvent        db 'DbgFreeEvent', 0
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
    nameDbgFindModule       db 'DbgFindModule', 0
    nameDbgGetStackFrames   db 'DbgGetStackFrames', 0
    nameDbgWriteMemory      db 'DbgWriteMemory', 0
    nameDbgSetRegisters     db 'DbgSetRegisters', 0
    nameDbgSetOptions       db 'DbgSetOptions', 0
    nameDbgGetBreakpointCount db 'DbgGetBreakpointCount', 0
    nameDbgGetBreakpoints   db 'DbgGetBreakpoints', 0
    nameDbgSetHwBreakpoint  db 'DbgSetHwBreakpoint', 0
    nameDbgRemoveHwBreakpoint db 'DbgRemoveHwBreakpoint', 0
    nameDisStart            db 'DisStart', 0

    coreImports dd nameDbgCreate,           DbgCreate, \
                   nameDbgDestroy,          DbgDestroy, \
                   nameDbgStart,            DbgStart, \
                   nameDbgSetEventCallback, DbgSetEventCallback, \
                   nameDbgFreeEvent,        DbgFreeEvent, \
                   nameDbgResume,           DbgResume, \
                   nameDbgStep,             DbgStep, \
                   nameDbgPause,            DbgPause, \
                   nameDbgStop,             DbgStop, \
                   nameDbgGetRegisters,     DbgGetRegisters, \
                   nameDbgToggleBreakpoint, DbgToggleBreakpoint, \
                   nameDbgIsBreakpoint,     DbgIsBreakpoint, \
                   nameDbgRunTo,            DbgRunTo, \
                   nameDbgReadMemory,       DbgReadMemory, \
                   nameDbgGetBaseAddress,   DbgGetBaseAddress, \
                   nameDbgFindModule,       DbgFindModule, \
                   nameDbgGetStackFrames,   DbgGetStackFrames, \
                   nameDbgWriteMemory,      DbgWriteMemory, \
                   nameDbgSetRegisters,     DbgSetRegisters, \
                   nameDbgSetOptions,       DbgSetOptions, \
                   nameDbgGetBreakpointCount, DbgGetBreakpointCount, \
                   nameDbgGetBreakpoints,   DbgGetBreakpoints, \
                   nameDbgSetHwBreakpoint,  DbgSetHwBreakpoint, \
                   nameDbgRemoveHwBreakpoint, DbgRemoveHwBreakpoint, \
                   0, 0

    ;  application state 
    wc              WNDCLASSEX sizeof.WNDCLASSEX, 0, WindowProc, 0, 0, \
                        NULL, NULL, NULL, COLOR_WINDOW + 1, IDR_MAIN_MENU, \
                        className, NULL
    include 'resources.d.asm'
    include 'state.d.asm'

    ; must stay last in '.data': uninitialized data is not stored in the file
    include 'main.ud.asm'
    include 'state.ud.asm'


section '.text' code readable executable

proc EntryPoint
    invoke  GetModuleHandleW, NULL
    mov     [wc.hInstance], eax

    invoke  LoadIconW, [wc.hInstance], IDI_MAIN
    mov     [wc.hIcon], eax
    invoke  LoadImageW, [wc.hInstance], IDI_MAIN, IMAGE_ICON, 16, 16, 0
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

    invoke  GetProcAddress, eax, nameDbgGetApiVersion
    test    eax, eax
    jz      .errorFreeLibrary
    mov     [DbgGetApiVersion], eax
    stdcall [DbgGetApiVersion]
    cmp     eax, DBG_API_VERSION
    jne     .errorVersion

    mov     esi, coreImports
.bind:
    mov     eax, [esi]
    test    eax, eax
    jz      .bound
    invoke  GetProcAddress, [coreModule], eax
    test    eax, eax
    jz      .errorFreeLibrary
    mov     ecx, [esi + 4]
    mov     [ecx], eax
    add     esi, 8
    jmp     .bind
.bound:

    invoke  LoadLibraryW, disasmDllName
    mov     [disasmModule], eax
    test    eax, eax
    jz      @F
    invoke  GetProcAddress, eax, nameDisStart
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
    stdcall Cleanup
    invoke  ExitProcess, 1

.exitProc:
    stdcall [DbgDestroy], [dbgSession]
    stdcall Cleanup
    invoke  ExitProcess, [msg.wParam]
endp


proc Cleanup
    stdcall ModelFree
    cmp     [disasmModule], 0
    je      @F
    invoke  FreeLibrary, [disasmModule]
@@:
    invoke  FreeLibrary, [coreModule]
    ret
endp


proc WindowProc hwnd, uMsg, wParam, lParam
    mov     eax, [uMsg]
    cmp     eax, WM_COMMAND
    je      .command
    cmp     eax, WM_NOTIFY
    je      .notify
    cmp     eax, WM_CREATE
    je      .create
    cmp     eax, WM_SIZE
    je      .size
    cmp     eax, WM_GETMINMAXINFO
    je      .minMax
    cmp     eax, WM_CONTEXTMENU
    je      .contextMenu
    cmp     eax, WM_SETCURSOR
    je      .setCursor
    cmp     eax, WM_LBUTTONDOWN
    je      .lbuttonDown
    cmp     eax, WM_MOUSEMOVE
    je      .mouseMove
    cmp     eax, WM_LBUTTONUP
    je      .lbuttonUp
    cmp     eax, WM_CAPTURECHANGED
    je      .captureChanged
    cmp     eax, WM_DBG_UP
    je      .extUp
    cmp     eax, WM_DBG_DOWN
    je      .extDown
    cmp     eax, WM_DBG_MEM
    je      .extMem
    cmp     eax, WM_DBG_REBUILD
    je      .extRebuild
    cmp     eax, WM_DBG_EVENT
    je      .dbgEvent
    cmp     eax, WM_DESTROY
    je      .destroy
.default:
    invoke  DefWindowProcW, [hwnd], [uMsg], [wParam], [lParam]
    jmp     .endProc

;  lifetime 
.create:
    stdcall CreateControls, [hwnd], [wc.hInstance]
    test    eax, eax
    jz      .createFailed
    stdcall ApplyFonts
    stdcall UpdateViewMenu, [hwnd]
    stdcall SetDebugState, DBG_UI_IDLE
    stdcall [DbgSetEventCallback], [dbgSession], CoreEventCallback, [hwnd]
    jmp     .zero
.createFailed:
    mov     eax, -1
    jmp     .endProc

.size:
    cmp     [wParam], SIZE_MINIMIZED
    je      .zero
    mov     eax, [lParam]
    movzx   ecx, ax
    shr     eax, 16
    stdcall LayoutControls, [hwnd], ecx, eax
    jmp     .zero

.minMax:
    mov     eax, [lParam]
    mov     dword [eax + 24], MIN_WINDOW_WIDTH      ; MINMAXINFO.ptMinTrackSize
    mov     dword [eax + 28], MIN_WINDOW_HEIGHT
    jmp     .zero

.destroy:
    stdcall [DbgSetEventCallback], [dbgSession], 0, 0
    invoke  ImageList_Destroy, [hToolbarImages]
    invoke  PostQuitMessage, 0
    jmp     .zero

;  commands 
.command:
    mov     eax, [wParam]
    and     eax, 0FFFFh
    cmp     eax, IDC_REGISTERS_LIST
    jne     @F
    cmp     word [wParam + 2], LBN_DBLCLK
    jne     .zero
    stdcall EditSelectedRegister
    jmp     .zero
@@:
    mov     edx, commandTable
.findCommand:
    mov     ecx, [edx]
    test    ecx, ecx
    jz      .notCommand
    cmp     ecx, eax
    je      .runCommand
    add     edx, 8
    jmp     .findCommand
.runCommand:
    stdcall dword [edx + 4], eax
    jmp     .zero
.notCommand:
    lea     ecx, [eax - IDM_REG_FLAG_FIRST]
    cmp     ecx, FLAG_COUNT
    jae     @F
    stdcall ToggleFlag, ecx
    jmp     .zero
@@:
    lea     ecx, [eax - IDM_VIEW_DISASSEMBLY]
    cmp     ecx, VIEW_COUNT
    jae     .zero
    stdcall ToggleView, eax
    jmp     .zero

;  notifications 
.notify:
    mov     ecx, [lParam]
    mov     eax, [ecx + 8]
    cmp     eax, LVX_NOTIFY_GETDISPINFOW
    je      .listNotify
    cmp     eax, LVX_NOTIFY_CACHEHINT
    je      .listNotify
    cmp     eax, LVX_NOTIFY_CUSTOMDRAW
    je      .listNotify
    cmp     eax, LVX_NOTIFY_DBLCLK
    je      .listNotify
    cmp     eax, TTN_GETDISPINFOW_CODE
    jne     .zero
    mov     eax, [ecx + 4]
    mov     edx, tipTable
.tipLoop:
    cmp     dword [edx], 0
    je      .zero
    cmp     [edx], eax
    je      .tipFound
    add     edx, 8
    jmp     .tipLoop
.tipFound:
    mov     eax, [edx + 4]
    mov     [ecx + 12], eax
    jmp     .zero
.listNotify:
    stdcall HandleListNotify, ecx
    jmp     .endProc

.contextMenu:
    stdcall ShowContextMenu, [hwnd], [wParam], [lParam]
    test    eax, eax
    jnz     .endProc
    jmp     .default

;  panel splitters 
.setCursor:
    stdcall SplitterSetCursor, [hwnd], [wParam]
    test    eax, eax
    jnz     .endProc
    jmp     .default

.lbuttonDown:
    movsx   ecx, word [lParam]
    movsx   edx, word [lParam + 2]
    stdcall SplitterHitTest, ecx, edx
    mov     [dragIndex], eax
    cmp     eax, -1
    je      .zero
    invoke  SetCapture, [hwnd]
    jmp     .zero

.mouseMove:
    cmp     [dragIndex], -1
    je      .zero
    movsx   ecx, word [lParam]
    movsx   edx, word [lParam + 2]
    stdcall SplitterDrag, [hwnd], [dragIndex], ecx, edx
    jmp     .zero

.lbuttonUp:
    cmp     [dragIndex], -1
    je      .zero
    mov     [dragIndex], -1
    invoke  ReleaseCapture
    jmp     .zero

.captureChanged:
    mov     [dragIndex], -1
    jmp     .zero

;  core events 
.dbgEvent:
    stdcall HandleCoreEvent, [lParam]
    jmp     .zero

;  list extension requests 
.extUp:
    stdcall DisasmExtendUp
    jmp     .zero
.extDown:
    stdcall DisasmExtendDown
    jmp     .zero
.extMem:
    stdcall MemoryMaybeRecenter
    jmp     .zero
.extRebuild:
    stdcall DisasmRebuildView

.zero:
    xor     eax, eax
.endProc:
    ret
endp


    include 'controls.asm'
    include 'actions.asm'
    include 'edit.asm'
    include 'bplist.asm'
    include 'about.asm'
    include 'lists.asm'
    include 'model.asm'


section '.rsrc' resource data readable
    include 'resources.asm'


section '.idata' import data readable writeable
    library kernel32, 'KERNEL32.DLL', \
            user32,   'USER32.DLL', \
            gdi32,    'GDI32.DLL', \
            comdlg32, 'comdlg32.dll', \
            comctl32, 'comctl32.dll', \
            shell32,  'SHELL32.DLL'

    include 'API/KERNEL32.INC'
    include 'API/USER32.INC'
    include 'API/GDI32.INC'
    include 'API/COMDLG32.INC'
    include 'API/COMCTL32.INC'
    include 'API/SHELL32.INC'