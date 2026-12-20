EVENT_TYPE_ERROR    = 0
EVENT_TYPE_START    = 1
EVENT_TYPE_PAUSE    = 2
EVENT_TYPE_RESUME   = 3
EVENT_TYPE_EXIT     = 4
EVENT_TYPE_LOG      = 5

EVENT_LOG_TYPE_UNKNOWN              = 0
EVENT_LOG_TYPE_LOAD_DLL             = 1
EVENT_LOG_TYPE_UNLOAD_DLL           = 2
EVENT_LOG_TYPE_CREATE_THREAD        = 3
EVENT_LOG_TYPE_EXIT_THREAD          = 4
EVENT_LOG_TYPE_OUTPUT_DEBUG_STRING  = 5
EVENT_LOG_TYPE_EXCEPTION            = 6

EVENT_LOG_TYPE_CREATE_THERAD        = EVENT_LOG_TYPE_CREATE_THREAD
EVENT_LOG_TYPE_EXIT_THERAD          = EVENT_LOG_TYPE_EXIT_THREAD

EVENT_ERROR_STATUS_UNKNOWN  = 0
EVENT_ERROR_STATUS_START    = 1
EVENT_ERROR_STATUS_RIP      = 2
EVENT_ERROR_STATUS_WAIT     = 3
EVENT_ERROR_STATUS_CONTEXT  = 4

EVENT_RESUME_CONTINUE   = 1
EVENT_RESUME_STEP       = 2

DBG_DLL_PATH_CHARS      = 1024
DBG_DEBUG_STRING_MAX    = 4096

DBG_MODULE_NAME_CHARS = 64

DBG_OPT_BREAK_AT_ENTRY  = 1       

DBG_BP_SOFTWARE         = 0             
DBG_BP_HW_EXEC          = 1             
DBG_BP_HW_WRITE         = 2             
DBG_BP_HW_ACCESS        = 3             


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

struct EventSlot
    eventType   dd ?
    eventData   dd ?
    eventText   dd ?
ends

struct DbgRegisters
    rEax    dd ?
    rEcx    dd ?
    rEdx    dd ?
    rEbx    dd ?
    rEsp    dd ?
    rEbp    dd ?
    rEsi    dd ?
    rEdi    dd ?
    rEip    dd ?
    rEflags dd ?
    rCs     dd ?
    rDs     dd ?
    rEs     dd ?
    rFs     dd ?
    rGs     dd ?
    rSs     dd ?
ends

struct DbgModule
    modBase     dd ?
    modSize     dd ?
    modEntry    dd ?
    modName     rw DBG_MODULE_NAME_CHARS
ends

struct DbgFrame
    frPc        dd ?
    frSlot      dd ?
    frBp        dd ?
ends

struct DbgBreakpointInfo
    bpiAddress  dd ?
    bpiKind     dd ?
    bpiSize     dd ?
ends