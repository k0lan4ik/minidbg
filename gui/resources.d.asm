buttonClass     du 'BUTTON', 0
listBoxClass    du 'LISTBOX', 0
statusBarClass  du 'msctls_statusbar32', 0

startText       du 'Start', 0
continueText    du 'Continue', 0
pauseText       du 'Pause', 0
stepText        du 'Step', 0
stepOverText    du 'Step Over', 0
runToText       du 'Run to Cursor', 0
toggleBpText    du 'Toggle BP', 0
stopText        du 'Stop', 0

readyText       du 'Ready', 0
runningText     du 'Running', 0
pausedText      du 'Paused', 0

exeFilter       du 'Executable files (*.exe)', 0, '*.exe', 0, \
                   'All files (*.*)', 0, '*.*', 0, 0

icc INITCOMMONCONTROLSEX sizeof.INITCOMMONCONTROLSEX, ICC_BAR_CLASSES

buttonTable dd startText,    IDC_START_BUTTON,    10,  70,  BTN_IDLE, \
               continueText, IDC_CONTINUE_BUTTON, 90,  80,  BTN_PAUSED, \
               pauseText,    IDC_PAUSE_BUTTON,    180, 70,  BTN_RUNNING, \
               stepText,     IDC_STEP_BUTTON,     260, 60,  BTN_PAUSED, \
               stepOverText, IDC_STEPOVER_BUTTON, 330, 90,  BTN_PAUSED, \
               runToText,    IDC_RUNTO_BUTTON,    430, 110, BTN_PAUSED, \
               toggleBpText, IDC_TOGGLEBP_BUTTON, 550, 90,  BTN_PAUSED, \
               stopText,     IDC_STOP_BUTTON,     650, 70,  BTN_RUNNING + BTN_PAUSED

hButtons           dd BUTTON_COUNT dup 0

hDisasmList        dd 0
hRegistersList     dd 0
hMemoryList        dd 0
hStackList         dd 0
hLogList           dd 0
hStatusBar         dd 0

viewDisasm      dd 1
viewRegisters   dd 1
viewMemory      dd 1
viewStack       dd 1
viewLog         dd 1

viewTable dd IDM_VIEW_DISASSEMBLY, viewDisasm,    hDisasmList, \
             IDM_VIEW_REGISTERS,   viewRegisters, hRegistersList, \
             IDM_VIEW_MEMORY,      viewMemory,    hMemoryList, \
             IDM_VIEW_STACK,       viewStack,     hStackList, \
             IDM_VIEW_LOG,         viewLog,       hLogList

aboutTitle      du 'About MiniDbg', 0
aboutText       du 'MiniDbg', 13, 10, \
                   'A simple x86 debugger written in FASM.', 13, 10, 13, 10, \
                   'F2  Toggle breakpoint', 13, 10, \
                   'F4  Run to cursor', 13, 10, \
                   'F7  Step', 13, 10, \
                   'F8  Step over', 13, 10, \
                   'F9  Continue', 0

errorStartText        du 'Failed to start debugging', 0
startFormat           du 'Start: start %s. PID %u, main thread %u', 0
pauseFormat           du 'Pause: %s, PID %u, address 0x%08X', 0
resumeContinueFormat  du 'Resume: continue', 0
resumeStepFormat      du 'Resume: step', 0
exitFormat            du 'Exit: code %u', 0
errorFormat           du 'Error: status %u, Win32 %u: %s', 0
errorShortFormat      du 'Error: status %u, Win32 %u', 0
emptyText             du 0

loadDllFormat         du 'Module loaded: %s at 0x%08X', 0
unloadDllFormat       du 'Module unloaded: 0x%08X', 0
createThreadFormat    du 'Thread created: TID %u, start 0x%08X', 0
exitThreadFormat      du 'Thread exited: TID %u, code %u', 0
debugStringFormat     du 'Debug string: %s', 0
exceptionFormat       du 'Exception 0x%08X at 0x%08X, TID %u', 0
logUnknownFormat      du 'Log: unknown type %u', 0

reasonUnknown     du 'unknown', 0
reasonInitial     du 'initial breakpoint', 0
reasonManual      du 'manual pause', 0
reasonStep        du 'step', 0
reasonBreakpoint  du 'breakpoint', 0
reasonException   du 'exception', 0
reasonTemp        du 'run to', 0

pauseReasonTable  dd reasonUnknown, reasonInitial, reasonManual, \
                     reasonStep, reasonBreakpoint, reasonException, \
                     reasonTemp

codeFormatNone    du '   %08X  ', 0
codeFormatBp      du ' * %08X  ', 0
codeFormatCur     du '>  %08X  ', 0
codeFormatCurBp   du '>* %08X  ', 0

codeFormatTable   dd codeFormatNone, codeFormatBp, codeFormatCur, codeFormatCurBp

regFormat         du '%s  %08X', 0
flagsFormat       du 'FLAGS  %s', 0
dumpAddrFormat    du '%08X  ', 0
stackFormat       du '%08X  %08X', 0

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

regTable dd regNameEax,    DbgRegisters.rEax,    \
            regNameEcx,    DbgRegisters.rEcx,    \
            regNameEdx,    DbgRegisters.rEdx,    \
            regNameEbx,    DbgRegisters.rEbx,    \
            regNameEsp,    DbgRegisters.rEsp,    \
            regNameEbp,    DbgRegisters.rEbp,    \
            regNameEsi,    DbgRegisters.rEsi,    \
            regNameEdi,    DbgRegisters.rEdi,    \
            regNameEip,    DbgRegisters.rEip,    \
            regNameEflags, DbgRegisters.rEflags, \
            regNameCs,     DbgRegisters.rCs,     \
            regNameDs,     DbgRegisters.rDs,     \
            regNameEs,     DbgRegisters.rEs,     \
            regNameFs,     DbgRegisters.rFs,     \
            regNameGs,     DbgRegisters.rGs,     \
            regNameSs,     DbgRegisters.rSs

hexDigits         db '0123456789ABCDEF'
flagBits          db 0, 2, 4, 6, 7, 8, 9, 10, 11
flagChars         du 'CPAZSTIDO'

curAddr           dd 0
curInsnLen        dd 0
curIsCall         dd 0

splitRects          dd 12 dup 0
dragIndex           dd -1
rightColPref        dd 220
upperPercent        dd 55
logHeightPref       dd 110
layoutListTop       dd 0
layoutAvailable     dd 0
layoutStatusHeight  dd 0

zeroData          dd 0, 0, 0, 0

memBase             dd 0
memInit             dd 0
gotoResult          dd 0
curUiState          dd 0
layoutHdwp          dd 0
disasmBase          dd 0
curEip              dd 0
gotoTarget          dd 0


addrOnlyFormat      du '%08X', 0
invalidAddressText  du 'Invalid address. Enter up to 8 hex digits.', 0

ctxGotoAddr         du 'Go to address...', 9, 'Ctrl+G', 0
ctxGotoData         du 'Go to .data section', 0
ctxGotoEsp          du 'Go to ESP', 0
ctxGotoEip          du 'Go to EIP', 0
ctxDisasmHere       du 'Disassemble here', 0
ctxFollowDisasm     du 'Follow in disassembler', 0
ctxFollowMemory     du 'Follow in memory', 0
ctxToggleBp         du 'Toggle breakpoint', 9, 'F2', 0
ctxRunTo            du 'Run to cursor', 9, 'F4', 0
ctxStepOver         du 'Step over', 9, 'F8', 0

memMenuTable    dd IDM_GOTO_ADDR,   ctxGotoAddr, \
                   IDM_GOTO_DATA,   ctxGotoData, \
                   IDM_GOTO_ESP,    ctxGotoEsp, \
                   IDM_DISASM_HERE, ctxDisasmHere, \
                   0, 0

codeMenuTable   dd IDM_DEBUG_TOGGLEBP, ctxToggleBp, \
                   IDM_DEBUG_RUNTO,    ctxRunTo, \
                   IDM_DEBUG_STEPOVER, ctxStepOver, \
                   IDM_GOTO_ADDR,      ctxGotoAddr, \
                   IDM_DISASM_EIP,     ctxGotoEip, \
                   0, 0

stackMenuTable  dd IDM_STACK_DISASM,  ctxFollowDisasm, \
                   IDM_STACK_MEMORY,  ctxFollowMemory, \
                   0, 0