DBG_STATE_IDLE      = 0
DBG_STATE_ACTIVE    = 1

DBG_STOP_REASON_NONE                = 0
DBG_STOP_REASON_INITIAL_BREAKPOINT  = 1
DBG_STOP_REASON_MANUAL              = 2
DBG_STOP_REASON_STEP                = 3
DBG_STOP_REASON_BREAKPOINT          = 4
DBG_STOP_REASON_EXCEPTION           = 5

DBG_CMD_NONE        = 0
DBG_CMD_RESUME      = 1
DBG_CMD_STEP        = 2
DBG_CMD_STOP        = 3
DBG_CMD_PAUSE       = 4

DBG_EVENT_QUEUE_CAPACITY = 64

DBG_PATH_MAX_LENGHT = 0x1000

DBG_MAX_THREADS     = 64


struct DbgSession
    structSize          dd ?
    state               dd ?

    ; Current launch
    exePath             dd ?
    processId           dd ?
    processHandle       dd ?
    mainThreadId        dd ?
    mainThreadHandle    dd ?
    workerThreadHandle  dd ?
    workerThreadId      dd ?
    baseAddress         dd ?

    ; Exit information
    exitCode            dd ?
    hasExitCode         dd ?

    ; Current stop
    hasPendingEvent     dd ?
    stopReason          dd ?
    stoppedThreadId     dd ?

    ; Notification queue
    eventSlots          dd ?
    eventCapacity       dd ?
    eventHead           dd ?
    eventTail           dd ?
    eventCount          dd ?
    eventLastPoll       dd ?
    eventMutex          dd ?

    ; Breakpoint List
    brkptStart          dd ?

    ; Execution control
    commandEvent        dd ?
    command             dd ?
    stopped             dd ?
    continueStatus      dd ?
    pauseRequested      dd ?
    stepPending         dd ?
    stepThreadId        dd ?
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