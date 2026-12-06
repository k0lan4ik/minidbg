DBG_STATE_IDLE      = 0
DBG_STATE_ACTIVE    = 1

DBG_STOP_REASON_NONE                = 0
DBG_STOP_REASON_INITIAL_BREAKPOINT  = 1
DBG_STOP_REASON_MANUAL              = 2
DBG_STOP_REASON_STEP                = 3
DBG_STOP_REASON_BREAKPOINT          = 4
DBG_STOP_REASON_EXCEPTION           = 5
DBG_STOP_REASON_TEMP                = 6

DBG_CMD_NONE        = 0
DBG_CMD_RESUME      = 1
DBG_CMD_STEP        = 2
DBG_CMD_STOP        = 3
DBG_CMD_PAUSE       = 4
DBG_CMD_RUNTO       = 5

DBG_EVENT_QUEUE_CAPACITY = 64

DBG_PATH_MAX_LENGHT = 0x1000

DBG_MAX_THREADS      = 64
DBG_MAX_BREAKPOINTS  = 32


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

    eventSlots          dd ?
    eventCapacity       dd ?
    eventHead           dd ?
    eventTail           dd ?
    eventCount          dd ?
    eventLastPoll       dd ?
    eventMutex          dd ?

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
    bpCount             dd ?
    commandArg          dd ?
    tempBpAddr          dd ?
    tempBpOrig          dd ?
    threadCount         dd ?
    threads             rd 2 * DBG_MAX_THREADS
    bps                 rd 2 * DBG_MAX_BREAKPOINTS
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