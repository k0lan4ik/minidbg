EVENT_TYPE_ERROR = 0
EVENT_TYPE_START = 1
EVENT_TYPE_PAUSE = 2
EVENT_TYPE_RESUME = 3
EVENT_TYPE_EXIT = 4
EVENT_TYPE_LOG = 5

EVENT_LOG_TYPE_UNKNOWN = 0
EVENT_LOG_TYPE_LOAD_DLL = 1
EVENT_LOG_TYPE_UNLOAD_DLL = 2
EVENT_LOG_TYPE_CREATE_THERAD = 3
EVENT_LOG_TYPE_EXIT_THERAD = 4
EVENT_LOG_TYPE_OUTPUT_DEBUG_STRING = 5
EVENT_LOG_TYPE_EXCEPTION = 6
EVENT_ERROR_STATUS_RIP   = 7

DBG_DLL_PATH_CHARS       = 1024
DBG_DEBUG_STRING_MAX     = 4096

EVENT_ERROR_STATUS_UNKNOWN = 0
EVENT_ERROR_STATUS_START = 1

struct EventDataStart
    PID     dd ?
    iDmain  dd ?
ends

struct EventDataPause
    PID     dd ?
    reasone dd ?
    address dd ?
ends

struct EventDataResume
    metod   dd ?
ends

struct EventDataExit
    retCode dd ?
ends

struct EventDataLog
    type        dd ?
    threadId    dd ?
    address     dd ?
    value       dd ?
ends

struct EventDataError
    status      dd ?
    win32Error  dd ?
ends

struct  EventSlot
    eventType           dd ?
    eventData           dd ?
    eventText           dd ?
ends