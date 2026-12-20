    directory RT_MENU, menus, \
              RT_ACCELERATOR, accelerators, \
              RT_DIALOG, dialogs, \
              RT_BITMAP, bitmaps, \
              RT_ICON, icons, \
              RT_GROUP_ICON, groupIcons


    resource menus, \
        IDR_MAIN_MENU, LANG_ENGLISH + SUBLANG_DEFAULT, mainMenu


    resource accelerators, \
        IDR_ACCEL, LANG_ENGLISH + SUBLANG_DEFAULT, mainAccel


    resource dialogs, \
        IDD_GOTO,       LANG_ENGLISH + SUBLANG_DEFAULT, gotoDialog, \
        IDD_EDIT_REG,   LANG_ENGLISH + SUBLANG_DEFAULT, editRegDialog, \
        IDD_EDIT_BYTES, LANG_ENGLISH + SUBLANG_DEFAULT, editBytesDialog, \
        IDD_BREAKPOINTS, LANG_ENGLISH + SUBLANG_DEFAULT, bpDialog, \
        IDD_HWBP,       LANG_ENGLISH + SUBLANG_DEFAULT, hwBpDialog, \
        IDD_ABOUT,      LANG_ENGLISH + SUBLANG_DEFAULT, aboutDialog


    resource bitmaps, \
        IDB_TOOLBAR, LANG_NEUTRAL, toolbarBmp


    resource icons, \
        1, LANG_NEUTRAL, iconData


    resource groupIcons, \
        IDI_MAIN, LANG_NEUTRAL, mainIcon


    bitmap toolbarBmp, 'res/toolbar.bmp'
    icon mainIcon, iconData, 'res/minidbg.ico'


    accelerator mainAccel, \
        FVIRTKEY + FNOINVERT, VK_F2, IDM_DEBUG_TOGGLEBP, \
        FVIRTKEY + FNOINVERT, VK_F4, IDM_DEBUG_RUNTO, \
        FVIRTKEY + FNOINVERT, VK_F7, IDM_DEBUG_STEP, \
        FVIRTKEY + FNOINVERT, VK_F8, IDM_DEBUG_STEPOVER, \
        FVIRTKEY + FNOINVERT, VK_F9, IDM_DEBUG_CONTINUE, \
        FVIRTKEY + FNOINVERT + FCONTROL, 'B', IDM_DEBUG_BREAKPOINTS, \
        FVIRTKEY + FNOINVERT + FCONTROL, 'G', IDM_GOTO_ADDR


    dialog gotoDialog, 'Go to address', 0, 0, 190, 62, \
           WS_CAPTION + WS_POPUP + WS_SYSMENU + DS_MODALFRAME + DS_CENTER
        dialogitem 'STATIC', 'Address (hex):', -1, 10, 10, 100, 8, WS_VISIBLE
        dialogitem 'EDIT', '', IDC_GOTO_EDIT, 10, 22, 170, 12, \
                   WS_VISIBLE + WS_BORDER + WS_TABSTOP + ES_AUTOHSCROLL
        dialogitem 'BUTTON', 'OK', IDOK, 80, 42, 45, 14, \
                   WS_VISIBLE + WS_TABSTOP + BS_DEFPUSHBUTTON
        dialogitem 'BUTTON', 'Cancel', IDCANCEL, 130, 42, 50, 14, \
                   WS_VISIBLE + WS_TABSTOP + BS_PUSHBUTTON
    enddialog


    dialog editRegDialog, 'Edit register', 0, 0, 150, 50, \
           WS_CAPTION + WS_POPUP + WS_SYSMENU + DS_MODALFRAME + DS_CENTER
        dialogitem 'STATIC', '', IDC_EDIT_LABEL, 10, 10, 35, 8, WS_VISIBLE
        dialogitem 'EDIT', '', IDC_EDIT_VALUE, 50, 8, 90, 12, \
                   WS_VISIBLE + WS_BORDER + WS_TABSTOP + ES_AUTOHSCROLL + ES_UPPERCASE
        dialogitem 'BUTTON', 'OK', IDOK, 35, 28, 45, 14, \
                   WS_VISIBLE + WS_TABSTOP + BS_DEFPUSHBUTTON
        dialogitem 'BUTTON', 'Cancel', IDCANCEL, 85, 28, 50, 14, \
                   WS_VISIBLE + WS_TABSTOP + BS_PUSHBUTTON
    enddialog


    dialog editBytesDialog, 'Edit bytes', 0, 0, 240, 66, \
           WS_CAPTION + WS_POPUP + WS_SYSMENU + DS_MODALFRAME + DS_CENTER
        dialogitem 'STATIC', 'Address (hex):', -1, 10, 10, 60, 8, WS_VISIBLE
        dialogitem 'EDIT', '', IDC_EDIT_ADDR, 75, 8, 60, 12, \
                   WS_VISIBLE + WS_BORDER + WS_TABSTOP + ES_AUTOHSCROLL + ES_UPPERCASE
        dialogitem 'STATIC', 'Bytes (hex):', -1, 10, 26, 60, 8, WS_VISIBLE
        dialogitem 'EDIT', '', IDC_EDIT_HEX, 75, 24, 155, 12, \
                   WS_VISIBLE + WS_BORDER + WS_TABSTOP + ES_AUTOHSCROLL + ES_UPPERCASE
        dialogitem 'BUTTON', 'OK', IDOK, 125, 46, 50, 14, \
                   WS_VISIBLE + WS_TABSTOP + BS_DEFPUSHBUTTON
        dialogitem 'BUTTON', 'Cancel', IDCANCEL, 180, 46, 50, 14, \
                   WS_VISIBLE + WS_TABSTOP + BS_PUSHBUTTON
    enddialog


    dialog bpDialog, 'Breakpoints', 0, 0, 300, 140, \
           WS_CAPTION + WS_POPUP + WS_SYSMENU + DS_MODALFRAME + DS_CENTER
        dialogitem 'SysListView32', '', IDC_BP_LIST, 8, 8, 284, 104, \
                   WS_VISIBLE + WS_BORDER + WS_TABSTOP + LVS_REPORT + LVS_SINGLESEL + LVS_SHOWSELALWAYS
        dialogitem 'BUTTON', 'Go to', IDOK, 8, 120, 45, 14, \
                   WS_VISIBLE + WS_TABSTOP + BS_DEFPUSHBUTTON
        dialogitem 'BUTTON', 'Remove', IDC_BP_REMOVE, 58, 120, 45, 14, \
                   WS_VISIBLE + WS_TABSTOP + BS_PUSHBUTTON
        dialogitem 'BUTTON', 'Remove all', IDC_BP_CLEAR, 108, 120, 50, 14, \
                   WS_VISIBLE + WS_TABSTOP + BS_PUSHBUTTON
        dialogitem 'BUTTON', 'Add hardware...', IDC_BP_ADDHW, 163, 120, 65, 14, \
                   WS_VISIBLE + WS_TABSTOP + BS_PUSHBUTTON
        dialogitem 'BUTTON', 'Close', IDCANCEL, 247, 120, 45, 14, \
                   WS_VISIBLE + WS_TABSTOP + BS_PUSHBUTTON
    enddialog


    dialog hwBpDialog, 'Hardware breakpoint', 0, 0, 190, 100, \
           WS_CAPTION + WS_POPUP + WS_SYSMENU + DS_MODALFRAME + DS_CENTER
        dialogitem 'STATIC', 'Address (hex):', -1, 10, 10, 60, 8, WS_VISIBLE
        dialogitem 'EDIT', '', IDC_HW_ADDR, 75, 8, 60, 12, \
                   WS_VISIBLE + WS_BORDER + WS_TABSTOP + ES_AUTOHSCROLL + ES_UPPERCASE
        dialogitem 'BUTTON', 'Break on', -1, 10, 26, 170, 26, WS_VISIBLE + BS_GROUPBOX
        dialogitem 'BUTTON', 'Execute', IDC_HW_EXEC, 16, 37, 45, 10, \
                   WS_VISIBLE + WS_GROUP + WS_TABSTOP + BS_AUTORADIOBUTTON
        dialogitem 'BUTTON', 'Write', IDC_HW_WRITE, 68, 37, 40, 10, \
                   WS_VISIBLE + BS_AUTORADIOBUTTON
        dialogitem 'BUTTON', 'Read/Write', IDC_HW_ACCESS, 113, 37, 60, 10, \
                   WS_VISIBLE + BS_AUTORADIOBUTTON
        dialogitem 'BUTTON', 'Size (bytes)', -1, 10, 54, 170, 26, WS_VISIBLE + BS_GROUPBOX
        dialogitem 'BUTTON', '1', IDC_HW_SIZE1, 16, 65, 40, 10, \
                   WS_VISIBLE + WS_GROUP + WS_TABSTOP + BS_AUTORADIOBUTTON
        dialogitem 'BUTTON', '2', IDC_HW_SIZE2, 68, 65, 40, 10, \
                   WS_VISIBLE + BS_AUTORADIOBUTTON
        dialogitem 'BUTTON', '4', IDC_HW_SIZE4, 113, 65, 40, 10, \
                   WS_VISIBLE + BS_AUTORADIOBUTTON
        dialogitem 'BUTTON', 'OK', IDOK, 80, 84, 45, 12, \
                   WS_VISIBLE + WS_TABSTOP + BS_DEFPUSHBUTTON
        dialogitem 'BUTTON', 'Cancel', IDCANCEL, 130, 84, 50, 12, \
                   WS_VISIBLE + WS_TABSTOP + BS_PUSHBUTTON
    enddialog


    dialog aboutDialog, 'About MiniDbg', 0, 0, 260, 188, \
           WS_CAPTION + WS_POPUP + WS_SYSMENU + DS_MODALFRAME + DS_CENTER
        dialogitem 'STATIC', '', IDC_ABOUT_ICON, 12, 12, 20, 20, WS_VISIBLE + SS_ICON
        dialogitem 'STATIC', 'MiniDbg', -1, 44, 12, 170, 10, WS_VISIBLE
        dialogitem 'STATIC', 'A simple x86 debugger written in FASM.', -1, 44, 24, 175, 10, WS_VISIBLE
        dialogitem 'STATIC', '', IDC_ABOUT_API, 44, 36, 175, 10, WS_VISIBLE
        dialogitem 'STATIC', 'Source code:', -1, 44, 52, 60, 10, WS_VISIBLE
        dialogitem 'STATIC', '', IDC_ABOUT_LINK, 44, 62, 175, 10, WS_VISIBLE + SS_NOTIFY
        dialogitem 'BUTTON', 'Hotkeys', -1, 12, 80, 236, 80, WS_VISIBLE + BS_GROUPBOX
        dialogitem 'STATIC', <'F2',9,'Toggle breakpoint',13,10, \
                              'F4',9,'Run to cursor',13,10, \
                              'F7',9,'Step',13,10, \
                              'F8',9,'Step over',13,10, \
                              'F9',9,'Continue',13,10, \
                              'Ctrl+B',9,'Breakpoints',13,10, \
                              'Ctrl+G',9,'Go to address'>, -1, 20, 91, 190, 62, WS_VISIBLE
        dialogitem 'BUTTON', 'OK', IDOK, 103, 168, 54, 14, \
                   WS_VISIBLE + WS_TABSTOP + BS_DEFPUSHBUTTON
    enddialog


    menu mainMenu
        menuitem '&File', 0, MFR_POPUP
            menuitem '&Open...', IDM_FILE_OPEN, 0
            menuseparator
            menuitem '&Exit', IDM_FILE_EXIT, MFR_END


        menuitem '&View', 0, MFR_POPUP
            menuitem '&Disassembly', IDM_VIEW_DISASSEMBLY, 0
            menuitem '&Registers', IDM_VIEW_REGISTERS, 0
            menuitem '&Memory', IDM_VIEW_MEMORY, 0
            menuitem '&Stack', IDM_VIEW_STACK, 0
            menuitem 'Stack &frames', IDM_VIEW_FRAMES, 0
            menuitem '&Log', IDM_VIEW_LOG, 0
            menuseparator
            menuitem <'&Go to address...',9,'Ctrl+G'>, IDM_GOTO_ADDR, 0
            menuitem 'Go to &data section', IDM_GOTO_DATA, 0
            menuitem 'Go to &ESP', IDM_GOTO_ESP, 0
            menuitem 'Go to E&IP', IDM_DISASM_EIP, MFR_END


        menuitem '&Debug', 0, MFR_POPUP
            menuitem '&Start', IDM_DEBUG_START, 0
            menuitem <'&Continue',9,'F9'>, IDM_DEBUG_CONTINUE, 0
            menuitem '&Pause', IDM_DEBUG_PAUSE, 0
            menuitem <'S&tep',9,'F7'>, IDM_DEBUG_STEP, 0
            menuitem <'Step &over',9,'F8'>, IDM_DEBUG_STEPOVER, 0
            menuitem <'&Run to cursor',9,'F4'>, IDM_DEBUG_RUNTO, 0
            menuitem <'Toggle &breakpoint',9,'F2'>, IDM_DEBUG_TOGGLEBP, 0
            menuitem <'&Breakpoints...',9,'Ctrl+B'>, IDM_DEBUG_BREAKPOINTS, 0
            menuitem '&Hardware breakpoint...', IDM_DEBUG_HWBP, 0
            menuseparator
            menuitem 'Stop at &entry point', IDM_DEBUG_ENTRY, 0
            menuitem '&Stop', IDM_DEBUG_STOP, MFR_END


        menuitem '&Help', 0, MFR_POPUP + MFR_END
            menuitem '&About MiniDbg', IDM_HELP_ABOUT, MFR_END