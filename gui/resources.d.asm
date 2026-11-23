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