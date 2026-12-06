    directory RT_MENU, menus, \
              RT_ACCELERATOR, accelerators


    resource menus, \
        IDR_MAIN_MENU, LANG_ENGLISH + SUBLANG_DEFAULT, main_menu


    resource accelerators, \
        IDR_ACCEL, LANG_ENGLISH + SUBLANG_DEFAULT, main_accel


    accelerator main_accel, \
        FVIRTKEY + FNOINVERT, VK_F2, IDM_DEBUG_TOGGLEBP, \
        FVIRTKEY + FNOINVERT, VK_F4, IDM_DEBUG_RUNTO, \
        FVIRTKEY + FNOINVERT, VK_F7, IDM_DEBUG_STEP, \
        FVIRTKEY + FNOINVERT, VK_F8, IDM_DEBUG_STEPOVER, \
        FVIRTKEY + FNOINVERT, VK_F9, IDM_DEBUG_CONTINUE


    menu main_menu
        menuitem '&File', 0, MFR_POPUP
            menuitem '&Open...', IDM_FILE_OPEN, 0
            menuseparator
            menuitem '&Exit', IDM_FILE_EXIT, MFR_END


        menuitem '&View', 0, MFR_POPUP
            menuitem '&Disassembler', IDM_VIEW_DISASSEMBLY, 0
            menuitem '&Regisers', IDM_VIEW_REGISTERS, 0
            menuitem '&Memory', IDM_VIEW_MEMORY, 0
            menuitem '&Stack', IDM_VIEW_STACK, 0
            menuitem '&Log', IDM_VIEW_LOG, MFR_END


        menuitem '&Debug', 0, MFR_POPUP
            menuitem '&Start', IDM_DEBUG_START, 0
            menuitem <'&Continue',9,'F9'>, IDM_DEBUG_CONTINUE, 0
            menuitem '&Pause', IDM_DEBUG_PAUSE, 0
            menuitem <'&Step',9,'F7'>, IDM_DEBUG_STEP, 0
            menuitem <'&Step Over',9,'F8'>, IDM_DEBUG_STEPOVER, 0
            menuitem <'&Run to Cursor',9,'F4'>, IDM_DEBUG_RUNTO, 0
            menuitem <'&Togle Breakpoint',9,'F2'>, IDM_DEBUG_TOGGLEBP, 0
            menuitem '&Stop', IDM_DEBUG_STOP, MFR_END


        menuitem '&Help', 0, MFR_POPUP + MFR_END
            menuitem '&About MiniDbg', IDM_HELP_ABOUT, MFR_END