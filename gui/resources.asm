    directory RT_MENU, menus

    resource menus, \
        IDR_MAIN_MENU, LANG_ENGLISH + SUBLANG_DEFAULT, main_menu

    menu main_menu
        menuitem '&File', 0, MFR_POPUP
            menuitem '&Open...', IDM_FILE_OPEN, 0
            menuseparator
            menuitem '&Exit', IDM_FILE_EXIT, MFR_END

        menuitem '&View', 0, MFR_POPUP
            menuitem '&Дизассемблер', IDM_VIEW_DISASSEMBLY, 0
            menuitem '&Регистры', IDM_VIEW_REGISTERS, 0
            menuitem '&Память', IDM_VIEW_MEMORY, 0
            menuitem '&Стек', IDM_VIEW_STACK, 0
            menuitem '&Журнал', IDM_VIEW_LOG, MFR_END

        menuitem '&Debug', 0, MFR_POPUP
            menuitem '&Запустить', IDM_DEBUG_START, 0
            menuitem '&Продолжить', IDM_DEBUG_CONTINUE, 0
            menuitem '&Пауза', IDM_DEBUG_PAUSE, 0
            menuitem '&Шаг', IDM_DEBUG_STEP, 0
            menuitem '&Стоп', IDM_DEBUG_STOP, MFR_END

        menuitem '&Help', 0, MFR_POPUP + MFR_END
            menuitem '&О MiniDbg', IDM_HELP_ABOUT, MFR_END