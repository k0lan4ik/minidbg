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
        IDD_GOTO, LANG_ENGLISH + SUBLANG_DEFAULT, gotoDialog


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
            menuitem '&Stop', IDM_DEBUG_STOP, MFR_END


        menuitem '&Help', 0, MFR_POPUP + MFR_END
            menuitem '&About MiniDbg', IDM_HELP_ABOUT, MFR_END
