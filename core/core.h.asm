EVENT_TYPE_ERROR = 0
EVENT_TYPE_START = 1
EVENT_TYPE_PAUSE = 2
EVENT_TYPE_RESUME = 3
EVENT_TYPE_EXIT = 4
EVENT_TYPE_LOG = 5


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
    level   dd ?
ends

struct EventDataError
    status  dd ?
ends

struct  EventSlot
    eventType           dd ?
    eventData           dd ?
    eventText           dd ?
ends