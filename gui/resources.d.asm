;  window classes 
listBoxClass    du 'LISTBOX', 0
listViewClass   du 'SysListView32', 0
statusBarClass  du 'msctls_statusbar32', 0
toolbarClass    du 'ToolbarWindow32', 0

icc INITCOMMONCONTROLSEX sizeof.INITCOMMONCONTROLSEX, 5                  ; ICC_BAR_CLASSES + ICC_LISTVIEW_CLASSES

;  toolbar 
toolbarButtons:
    tbbtn 0, IDM_DEBUG_START,    TBX_BUTTON
    tbbtn 0, 0,                  TBX_SEP
    tbbtn 1, IDM_DEBUG_CONTINUE, TBX_BUTTON
    tbbtn 2, IDM_DEBUG_PAUSE,    TBX_BUTTON
    tbbtn 0, 0,                  TBX_SEP
    tbbtn 3, IDM_DEBUG_STEP,     TBX_BUTTON
    tbbtn 4, IDM_DEBUG_STEPOVER, TBX_BUTTON
    tbbtn 5, IDM_DEBUG_RUNTO,    TBX_BUTTON
    tbbtn 0, 0,                  TBX_SEP
    tbbtn 6, IDM_DEBUG_TOGGLEBP, TBX_BUTTON
    tbbtn 0, 0,                  TBX_SEP
    tbbtn 7, IDM_DEBUG_STOP,     TBX_BUTTON

toolbarStates dd IDM_DEBUG_START,    BTN_IDLE, \
                 IDM_DEBUG_CONTINUE, BTN_PAUSED, \
                 IDM_DEBUG_PAUSE,    BTN_RUNNING, \
                 IDM_DEBUG_STEP,     BTN_PAUSED, \
                 IDM_DEBUG_STEPOVER, BTN_PAUSED, \
                 IDM_DEBUG_RUNTO,    BTN_PAUSED, \
                 IDM_DEBUG_TOGGLEBP, BTN_PAUSED, \
                 IDM_DEBUG_STOP,     BTN_RUNNING + BTN_PAUSED

tipStart        du 'Start', 0
tipContinue     du 'Continue (F9)', 0
tipPause        du 'Pause', 0
tipStep         du 'Step (F7)', 0
tipStepOver     du 'Step over (F8)', 0
tipRunTo        du 'Run to cursor (F4)', 0
tipToggleBp     du 'Toggle breakpoint (F2)', 0
tipStop         du 'Stop', 0

tipTable dd IDM_DEBUG_START,    tipStart, \
            IDM_DEBUG_CONTINUE, tipContinue, \
            IDM_DEBUG_PAUSE,    tipPause, \
            IDM_DEBUG_STEP,     tipStep, \
            IDM_DEBUG_STEPOVER, tipStepOver, \
            IDM_DEBUG_RUNTO,    tipRunTo, \
            IDM_DEBUG_TOGGLEBP, tipToggleBp, \
            IDM_DEBUG_STOP,     tipStop, \
            0, 0

;  commands (menu, toolbar and accelerators) 
commandTable dd IDM_DEBUG_START,    ActionOpen, \
                IDM_FILE_OPEN,      ActionOpen, \
                IDM_DEBUG_CONTINUE, ActionContinue, \
                IDM_DEBUG_PAUSE,    ActionPause, \
                IDM_DEBUG_STEP,     ActionStep, \
                IDM_DEBUG_STEPOVER, StepOverAction, \
                IDM_DEBUG_RUNTO,    RunToCursorAction, \
                IDM_DEBUG_TOGGLEBP, ToggleBreakpointAtSelection, \
                IDM_DEBUG_STOP,     ActionStop, \
                IDM_FILE_EXIT,      ActionExit, \
                IDM_HELP_ABOUT,     ActionAbout, \
                IDM_GOTO_ADDR,      ActionGotoAddress, \
                IDM_GOTO_DATA,      GotoDataSection, \
                IDM_GOTO_ESP,       GotoStack, \
                IDM_DISASM_EIP,     GotoDisasmEip, \
                IDM_DISASM_HERE,    ActionDisasmHere, \
                IDM_STACK_DISASM,   ActionStackDisasm, \
                IDM_STACK_MEMORY,   ActionStackMemory, \
                IDM_VIEW_FRAMES,    ToggleStackMode, \
                IDM_EDIT_BYTES,     EditBytesAction, \
                IDM_DEBUG_BREAKPOINTS, ShowBreakpointsDialog, \
                IDM_DEBUG_ENTRY,       ToggleBreakEntry, \
                IDM_DEBUG_HWBP,        HwBreakpointAction, \
                IDM_REG_EDIT,          RegEditAction, \
                IDM_REG_FOLLOW_DISASM, RegFollowDisasmAction, \
                IDM_REG_FOLLOW_MEMORY, RegFollowMemoryAction, \
                0, 0

;  status bar, dialogs, about 
readyText       du 'Ready', 0
runningText     du 'Running', 0
pausedText      du 'Paused', 0

exeFilter       du 'Executable files (*.exe)', 0, '*.exe', 0, \
                   'All files (*.*)', 0, '*.*', 0, 0

errorStartText      du 'Failed to start debugging', 0
invalidAddressText  du 'Invalid address. Enter up to 8 hex digits.', 0
invalidValueText    du 'Invalid value. Enter up to 8 hex digits.', 0
invalidBytesText    du 'Enter 1 to 64 bytes in hex, separated by spaces.', 0
hwFailedText        du 'Failed to set the hardware breakpoint. At most 4 can be set.', 0
hwAlignText         du 'The address must be aligned to the size.', 0
writeFailedText     du 'Failed to write to the target memory.', 0
registerFailedText  du 'Failed to change the register.', 0

githubUrl       du 'https://github.com/k0lan4ik/minidbg', 0
openVerb        du 'open', 0
apiFormat       du 'Core API version %u.%u', 0

;  event log 
startFormat           du 'Start: start %s. PID %u, main thread %u', 0
pauseFormat           du 'Pause: %s, PID %u, address 0x%08X', 0
resumeContinueFormat  du 'Resume: continue', 0
resumeStepFormat      du 'Resume: step', 0
exitFormat            du 'Exit: code %u', 0
errorFormat           du 'Error: status %u, Win32 %u: %s', 0
errorShortFormat      du 'Error: status %u, Win32 %u', 0
loadDllFormat         du 'Module loaded: %s at 0x%08X', 0
unloadDllFormat       du 'Module unloaded: 0x%08X', 0
createThreadFormat    du 'Thread created: TID %u, start 0x%08X', 0
exitThreadFormat      du 'Thread exited: TID %u, code %u', 0
debugStringFormat     du 'Debug string: %s', 0
exceptionFormat       du 'Exception 0x%08X at 0x%08X, TID %u', 0
logUnknownFormat      du 'Log: unknown type %u', 0
emptyText             du 0

reasonUnknown     du 'unknown', 0
reasonInitial     du 'initial breakpoint', 0
reasonManual      du 'manual pause', 0
reasonStep        du 'step', 0
reasonBreakpoint  du 'breakpoint', 0
reasonException   du 'exception', 0
reasonTemp        du 'run to', 0
reasonEntry       du 'entry point', 0
reasonHardware    du 'hardware breakpoint', 0

pauseReasonTable  dd reasonUnknown, reasonInitial, reasonManual, \
                     reasonStep, reasonBreakpoint, reasonException, \
                     reasonTemp, reasonEntry, reasonHardware

;  registers 
regFormat         du '%s  %08X', 0
flagsFormat       du 'FLAGS  %s', 0

regNameEax        du 'EAX', 0
regNameEcx        du 'ECX', 0
regNameEdx        du 'EDX', 0
regNameEbx        du 'EBX', 0
regNameEsp        du 'ESP', 0
regNameEbp        du 'EBP', 0
regNameEsi        du 'ESI', 0
regNameEdi        du 'EDI', 0
regNameEip        du 'EIP', 0
regNameEflags     du 'EFL', 0
regNameCs         du 'CS ', 0
regNameDs         du 'DS ', 0
regNameEs         du 'ES ', 0
regNameFs         du 'FS ', 0
regNameGs         du 'GS ', 0
regNameSs         du 'SS ', 0

; Display order: general (0-5), pointers (6-8), flags (9), segments (10-15).
regTable dd regNameEax,    DbgRegisters.rEax,    \
            regNameEbx,    DbgRegisters.rEbx,    \
            regNameEcx,    DbgRegisters.rEcx,    \
            regNameEdx,    DbgRegisters.rEdx,    \
            regNameEsi,    DbgRegisters.rEsi,    \
            regNameEdi,    DbgRegisters.rEdi,    \
            regNameEbp,    DbgRegisters.rEbp,    \
            regNameEsp,    DbgRegisters.rEsp,    \
            regNameEip,    DbgRegisters.rEip,    \
            regNameEflags, DbgRegisters.rEflags, \
            regNameCs,     DbgRegisters.rCs,     \
            regNameDs,     DbgRegisters.rDs,     \
            regNameEs,     DbgRegisters.rEs,     \
            regNameFs,     DbgRegisters.rFs,     \
            regNameGs,     DbgRegisters.rGs,     \
            regNameSs,     DbgRegisters.rSs

flagBits          db 0, 2, 4, 6, 7, 8, 9, 10, 11
flagChars         du 'CPAZSTIDO'

;  list columns 
hdrMarker       du 0
hdrAddress      du 'Address', 0
hdrHexDump      du 'Hex dump', 0
hdrDisasm       du 'Disassembly', 0
hdrAscii        du 'ASCII', 0
hdrValue        du 'Value', 0
hdrComment      du 'Comment', 0
hdrFrame        du 'Frame (EBP)', 0
hdrPc           du 'Address', 0
hdrLocation     du 'Location', 0
hdrType         du 'Type', 0
hdrSize         du 'Size', 0

columnsCode     dd 4, hdrMarker, 36, hdrAddress, 90, hdrHexDump, 200, hdrDisasm, 540
columnsBp       dd 4, hdrAddress, 80, hdrType, 100, hdrSize, 45, hdrLocation, 200
columnsMemory   dd 3, hdrAddress, 90, hdrHexDump, 400, hdrAscii, 160
columnsStack    dd 3, hdrAddress, 120, hdrValue, 90, hdrComment, 520

stackHeadersRaw     dd hdrAddress, hdrValue, hdrComment
stackHeadersFrames  dd hdrFrame, hdrPc, hdrLocation

;  cell formats 
addrFormat      du '%08X', 0
dbFormat        du 'db %02X', 0
frameBaseFormat du '#%u  %08X', 0
locFormat       du '%s+0x%X', 0
unknownLoc      du '?', 0
annRet          du '<- return to #%u  %s', 0
annBase         du '<- frame #%u base (saved EBP)', 0

hexDigits       db '0123456789ABCDEF'

;  context menus 
ctxGotoAddr         du 'Go to address...', 9, 'Ctrl+G', 0
ctxGotoData         du 'Go to .data section', 0
ctxGotoEsp          du 'Go to ESP', 0
ctxGotoEip          du 'Go to EIP', 0
ctxDisasmHere       du 'Disassemble here', 0
ctxFollowDisasm     du 'Follow in disassembler', 0
ctxFollowMemory     du 'Follow in memory', 0
ctxFrames           du 'Toggle call stack view', 0
ctxToggleBp         du 'Toggle breakpoint', 9, 'F2', 0
ctxRunTo            du 'Run to cursor', 9, 'F4', 0
ctxStepOver         du 'Step over', 9, 'F8', 0
ctxEditBytes        du 'Edit bytes...', 0
ctxHwBp             du 'Hardware breakpoint...', 0

kindSoftware        du 'Software', 0
kindHwExec          du 'HW execute', 0
kindHwWrite         du 'HW write', 0
kindHwAccess        du 'HW read/write', 0
bpKindTable         dd kindSoftware, kindHwExec, kindHwWrite, kindHwAccess
sizeFormat          du '%u', 0
ctxRegEdit          du 'Edit register...', 0
ctxRegEditEfl       du 'Edit EFL...', 0
ctxRegFollowDisasm  du 'Follow in disassembler', 0
ctxRegFollowMemory  du 'Follow in memory', 0

flagNameCf          du 'CF  carry', 0
flagNamePf          du 'PF  parity', 0
flagNameAf          du 'AF  adjust', 0
flagNameZf          du 'ZF  zero', 0
flagNameSf          du 'SF  sign', 0
flagNameTf          du 'TF  trap', 0
flagNameIf          du 'IF  interrupt', 0
flagNameDf          du 'DF  direction', 0
flagNameOf          du 'OF  overflow', 0

flagMenuTable   dd flagNameCf, flagNamePf, flagNameAf, flagNameZf, flagNameSf, \
                   flagNameTf, flagNameIf, flagNameDf, flagNameOf

regMenuTable    dd IDM_REG_EDIT,          ctxRegEdit, \
                   IDM_REG_FOLLOW_DISASM, ctxRegFollowDisasm, \
                   IDM_REG_FOLLOW_MEMORY, ctxRegFollowMemory, \
                   0, 0

regEditMenuTable dd IDM_REG_EDIT, ctxRegEdit, \
                    0, 0

memMenuTable    dd IDM_GOTO_ADDR,   ctxGotoAddr, \
                   IDM_GOTO_DATA,   ctxGotoData, \
                   IDM_GOTO_ESP,    ctxGotoEsp, \
                   IDM_DISASM_HERE, ctxDisasmHere, \
                   IDM_EDIT_BYTES,  ctxEditBytes, \
                   IDM_DEBUG_HWBP,  ctxHwBp, \
                   0, 0

codeMenuTable   dd IDM_DEBUG_TOGGLEBP, ctxToggleBp, \
                   IDM_DEBUG_RUNTO,    ctxRunTo, \
                   IDM_DEBUG_STEPOVER, ctxStepOver, \
                   IDM_GOTO_ADDR,      ctxGotoAddr, \
                   IDM_DISASM_EIP,     ctxGotoEip, \
                   IDM_EDIT_BYTES,     ctxEditBytes, \
                   IDM_DEBUG_HWBP,     ctxHwBp, \
                   0, 0

stackMenuTable  dd IDM_STACK_DISASM,  ctxFollowDisasm, \
                   IDM_STACK_MEMORY,  ctxFollowMemory, \
                   IDM_VIEW_FRAMES,   ctxFrames, \
                   0, 0