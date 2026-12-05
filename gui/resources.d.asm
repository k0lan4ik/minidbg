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
    pauseFormat       du 'Pause: PID %u, reason %u, address 0x%08X', 0
    resumeFormat      du 'Resume: method %u', 0
    exitFormat        du 'Exit: code %u', 0
    logFormat         du 'Log: %s', 0
    errorFormat       du 'Error: status %u: %s', 0
    errorShortFormat  du 'Error: status %u', 0
    emptyText         du 0

    loadDllFormat       du 'Module loaded: %s at 0x%08X', 0
    unloadDllFormat     du 'Module unloaded: 0x%08X', 0
    createThreadFormat  du 'Thread created: TID %u, start 0x%08X', 0
    exitThreadFormat    du 'Thread exited: TID %u, code %u', 0
    debugStringFormat   du 'Debug string: %s', 0
    exceptionFormat     du 'Exception 0x%08X at 0x%08X, TID %u', 0
    logUnknownFormat    du 'Log: unknown type %u', 0

    zeroData          dd 0, 0, 0, 0