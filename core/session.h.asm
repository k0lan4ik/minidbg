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
ends

struct  EventSlot
    eventType           dd ?
    eventData           dd ?
    eventText           dd ?
ends