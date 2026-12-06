    editClass       du 'EDIT', 0
    buttonClass     du 'BUTTON', 0
    listBoxClass    du 'LISTBOX', 0
    statusBarClass  du 'msctls_statusbar32', 0

    startText       du 'Запустить', 0
    continueText    du 'Продолжить', 0
    pauseText       du 'Пауза', 0
    stepText        du 'Шаг', 0
    stopText        du 'Стоп', 0

    readyText       du 'Готово', 0
    runningText     du 'Выполняется', 0
    pausedText      du 'Остановлено', 0

    exeFilter du 'Исполняемые файлы (*.exe)', 0, '*.exe', 0, \
              'Все файлы (*.*)', 0, '*.*', 0, 0

    icc INITCOMMONCONTROLSEX sizeof.INITCOMMONCONTROLSEX, ICC_BAR_CLASSES

    hPathEdit          dd 0
    hStartButton       dd 0
    hContinueButton    dd 0
    hPauseButton       dd 0
    hStepButton        dd 0
    hStopButton        dd 0

    hDisasmList        dd 0
    hRegistersList     dd 0
    hMemoryList        dd 0
    hStackList         dd 0
    hLogList           dd 0
    hStatusBar         dd 0

    errorStartText    du 'Не удалось запустить отладку', 0
    startFormat       du 'Start: start %s. PID %u, main thread %u', 0
    pauseFormat       du 'Pause: %s, PID %u, address 0x%08X', 0
    resumeContinueFormat du 'Resume: continue', 0
    resumeStepFormat  du 'Resume: step', 0
    exitFormat        du 'Exit: code %u', 0
    logFormat         du 'Log: %s', 0
    errorFormat       du 'Error: status %u, Win32 %u: %s', 0
    errorShortFormat  du 'Error: status %u, Win32 %u', 0
    emptyText         du 0

    loadDllFormat       du 'Module loaded: %s at 0x%08X', 0
    unloadDllFormat     du 'Module unloaded: 0x%08X', 0
    createThreadFormat  du 'Thread created: TID %u, start 0x%08X', 0
    exitThreadFormat    du 'Thread exited: TID %u, code %u', 0
    debugStringFormat   du 'Debug string: %s', 0
    exceptionFormat     du 'Exception 0x%08X at 0x%08X, TID %u', 0
    logUnknownFormat    du 'Log: unknown type %u', 0

    reasonUnknown     du 'unknown', 0
    reasonInitial     du 'initial breakpoint', 0
    reasonManual      du 'manual pause', 0
    reasonStep        du 'step', 0
    reasonBreakpoint  du 'breakpoint', 0
    reasonException   du 'exception', 0

    pauseReasonTable  dd reasonUnknown, reasonInitial, reasonManual, \
                         reasonStep, reasonBreakpoint, reasonException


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

    zeroData          dd 0, 0, 0, 0