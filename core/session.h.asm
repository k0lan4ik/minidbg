DBG_STATE_IDLE = 0
DBG_STATE_ACTIVE = 1

DBG_STOP_REASON_NONE = 0
DBG_STOP_REASON_INITIAL_BREAKPOINT = 1

DBG_EVENT_QUEUE_CAPACITY = 64

DBG_PATH_MAX_LENGHT = 0x1000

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

ends

EVENT_TYPE_ERROR = 0
EVENT_TYPE_START = 1
EVENT_TYPE_END = 2
EVENT_TYPE_LOG = 3
EVENT_TYPE_BRKPT = 4

struct  EventSlot
    eventType           dd ?
    eventData           dd ?
    eventText           dd ?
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