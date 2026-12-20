DBG_STATE_IDLE      = 0
DBG_STATE_ACTIVE    = 1

DBG_STOP_REASON_NONE                = 0
DBG_STOP_REASON_INITIAL_BREAKPOINT  = 1
DBG_STOP_REASON_MANUAL              = 2
DBG_STOP_REASON_STEP                = 3
DBG_STOP_REASON_BREAKPOINT          = 4
DBG_STOP_REASON_EXCEPTION           = 5
DBG_STOP_REASON_TEMP                = 6
DBG_STOP_REASON_ENTRY               = 7
DBG_STOP_REASON_HARDWARE            = 8

DBG_CMD_NONE        = 0
DBG_CMD_RESUME      = 1
DBG_CMD_STEP        = 2
DBG_CMD_STOP        = 3
DBG_CMD_PAUSE       = 4
DBG_CMD_RUNTO       = 5

DBG_PATH_MAX_LENGHT = 0x1000

DBG_MAX_THREADS         = 64
DBG_MAX_HW_BREAKPOINTS  = 4    
DBG_BP_MIN_CAP          = 8      
DBG_MODULE_MIN_CAP      = 16

DBG_STACK_WALK_BYTES = 0x100000

DBG_WRITE_MAX       = 4096
DBG_EFLAGS_EDITABLE = 0CD5h

struct DbgSession
    structSize          dd ?
    state               dd ?

    exePath             dd ?
    processId           dd ?
    processHandle       dd ?
    mainThreadId        dd ?
    mainThreadHandle    dd ?
    workerThreadHandle  dd ?
    workerThreadId      dd ?
    baseAddress         dd ?

    exitCode            dd ?
    hasExitCode         dd ?

    hasPendingEvent     dd ?
    stopReason          dd ?
    stoppedThreadId     dd ?

    eventCallback       dd ?
    eventContext        dd ?

    options             dd ?

    modules             dd ?
    moduleCount         dd ?
    moduleCap           dd ?

    brkptStart          dd ?

    commandEvent        dd ?
    command             dd ?
    stopped             dd ?
    continueStatus      dd ?
    pauseRequested      dd ?
    stepPending         dd ?
    stepThreadId        dd ?
    stepSilent          dd ?
    bpReinsert          dd ?
    commandArg          dd ?
    tempBpAddr          dd ?
    tempBpOrig          dd ?
    entryBpAddr         dd ?
    entryBpOrig         dd ?

    bps                 dd ?                ; heap array of {address, original byte}
    bpCount             dd ?
    bpCap               dd ?

    hwKind              rd DBG_MAX_HW_BREAKPOINTS   ; 0 = the slot is free
    hwAddr              rd DBG_MAX_HW_BREAKPOINTS
    hwSize              rd DBG_MAX_HW_BREAKPOINTS

    threadCount         dd ?
    threads             rd 2 * DBG_MAX_THREADS
ends


BREAKPOINT_HARD_NO = 0
BREAKPOINT_HARD_D1 = 1
BREAKPOINT_HARD_D2 = 2
BREAKPOINT_HARD_D3 = 3
BREAKPOINT_HARD_D4 = 4

struct BreakpointInfo
    brkptNext           dd ?
    brkptAddr           dd ?
    brkptIsHard         db ?
    brkptRevByte        db ?
ends