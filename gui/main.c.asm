format PE GUI 4.0
entry EntryPoint


include 'ENCODING/UTF8.INC'
include 'WIN32W.INC'
include 'resources.h.asm'
include '../core/core.h.asm'


DBG_API_VERSION = 00000001h


section '.data' data readable writeable

    className       du 'MiniDbgWindow',0
    windowTitle     du 'MiniDbg',0
    dllName         du 'miniDbgCore.dll',0

    errorText           du 'Не удалось создать окно.', 0
    errorLoadDll        du 'Не удалось загрузить miniDbgCore.dll',0
    errorVersionCore    du 'Неподдерживаемая версия miniDbgCore.dll', 0
    errorCreateDbg      du 'Не удалось создать сеанс отладки', 0

;imported name fuctoins from core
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
    nameDbgReadMemory       db 'DbgReadMemory', 0

    include 'resources.d.asm'

    wc              WNDCLASSEX sizeof.WNDCLASSEX, 0, WindowProc, 0, 0, \
                        NULL, NULL, NULL, COLOR_WINDOW + 1, IDR_MAIN_MENU, \
                        className, NULL

    msg             MSG

    coreModule      dd 0
    dbgSession      dd 0

;imported fuctoins from core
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
    DbgReadMemory       dd ?


section '.text' code readable executable


proc EntryPoint
    invoke  GetModuleHandleW, NULL
    mov     [wc.hInstance], eax

    invoke  RegisterClassExW, wc
    test    eax, eax
    jz      .errorRegister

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

    invoke  GetProcAddress, [coreModule], nameDbgReadMemory
    test    eax, eax
    jz      .errorFreeLibrary
    mov     [DbgReadMemory], eax

    stdcall [DbgCreate]
    test    eax, eax
    jz      .errorCreate

    mov     [dbgSession], eax

    invoke  InitCommonControlsEx, icc
    test    eax, eax
    jz      .errorProc

    invoke  CreateWindowExW, 0, className, windowTitle, \
            WS_OVERLAPPEDWINDOW + WS_VISIBLE, \
            CW_USEDEFAULT, CW_USEDEFAULT, 900, 600, \
            NULL, NULL, [wc.hInstance], NULL

    test    eax, eax
    jz      .errorProc

.messageLoop:
    invoke  GetMessageW, msg, NULL, 0, 0
    test    eax, eax
    jz      .exitProc

    invoke  TranslateMessage, msg
    invoke  DispatchMessageW, msg
    jmp     .messageLoop

.errorRegister:
    invoke  MessageBoxW, NULL, errorText, windowTitle, \
            MB_OK + MB_ICONERROR
    invoke  ExitProcess, 1

.errorLoadDll:
    invoke  MessageBoxW, NULL, errorLoadDll, windowTitle, \
            MB_OK + MB_ICONERROR
    invoke  ExitProcess, 1

.errorVersion:
    invoke  MessageBoxW, NULL, errorVersionCore, windowTitle, \
            MB_OK + MB_ICONERROR
    jmp     .errorFreeLibrary

.errorCreate:
    invoke  MessageBoxW, NULL, errorCreateDbg, windowTitle, \
            MB_OK + MB_ICONERROR
    jmp     .errorFreeLibrary

.errorProc:
    invoke  MessageBoxW, NULL, errorText, windowTitle, \
            MB_OK + MB_ICONERROR
    stdcall [DbgDestroy], [dbgSession]

.errorFreeLibrary:
    invoke  FreeLibrary, [coreModule]
    invoke  ExitProcess, 1

.exitProc:
    mov     eax, [dbgSession]
    test    eax, eax
    jz      .freeAndExit

    stdcall [DbgDestroy], [dbgSession]

.freeAndExit:
    invoke  FreeLibrary, [coreModule]
    invoke  ExitProcess, [msg.wParam]
endp


proc WindowProc hwnd, uMsg, wParam, lParam
    cmp     [uMsg], WM_CREATE
    je      .create

    cmp     [uMsg], WM_COMMAND
    je      .command

    cmp     [uMsg], WM_SIZE
    je      .size

    cmp     [uMsg], WM_DESTROY
    je      .destroy

    invoke  DefWindowProcW, [hwnd], [uMsg], [wParam], [lParam]
    jmp     .endProc

.create:
    stdcall CreateControls, [hwnd], [wc.hInstance]
    test    eax, eax
    jz      .createFailed

    stdcall ApplyFonts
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

    cmp     eax, IDC_START_BUTTON
    je      .fileOpen
    cmp     eax, IDM_DEBUG_START
    je      .fileOpen
    cmp     eax, IDM_FILE_OPEN
    je      .fileOpen

    cmp     eax, IDC_CONTINUE_BUTTON
    je      .continueClicked
    cmp     eax, IDM_DEBUG_CONTINUE
    je      .continueClicked

    cmp     eax, IDC_PAUSE_BUTTON
    je      .pauseClicked
    cmp     eax, IDM_DEBUG_PAUSE
    je      .pauseClicked

    cmp     eax, IDC_STEP_BUTTON
    je      .stepClicked
    cmp     eax, IDM_DEBUG_STEP
    je      .stepClicked

    cmp     eax, IDC_STOP_BUTTON
    je      .stopClicked
    cmp     eax, IDM_DEBUG_STOP
    je      .stopClicked

    cmp     eax, IDM_FILE_EXIT
    je      .exitMenu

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

.stopClicked:
    stdcall [DbgStop], [dbgSession]
    xor     eax, eax
    jmp     .endProc

.exitMenu:
    invoke  DestroyWindow, [hwnd]
    xor     eax, eax
    jmp     .endProc

.destroy:
    invoke  KillTimer, [hwnd], TIMER_ID
    invoke  PostQuitMessage, 0
    xor     eax, eax
    jmp     .endProc

.endProc:
    ret
endp


    include 'controls.asm'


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