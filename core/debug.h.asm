EXCEPTION_DEBUG_EVENT       = 1
CREATE_THREAD_DEBUG_EVENT   = 2
CREATE_PROCESS_DEBUG_EVENT  = 3
EXIT_THREAD_DEBUG_EVENT     = 4
EXIT_PROCESS_DEBUG_EVENT    = 5
LOAD_DLL_DEBUG_EVENT        = 6
UNLOAD_DLL_DEBUG_EVENT      = 7
OUTPUT_DEBUG_STRING_EVENT   = 8
RIP_EVENT                   = 9

DBG_CONTINUE                = 00010002h
DBG_EXCEPTION_NOT_HANDLED   = 80010001h
EXCEPTION_BREAKPOINT        = 80000003h
EXCEPTION_SINGLE_STEP       = 80000004h
STATUS_WX86_BREAKPOINT      = 4000001Fh

INITIAL_BREAK_NATIVE        = 1
INITIAL_BREAK_WX86          = 2

INFINITE = 0xFFFFFFFF

EXCEPTION_MAXIMUM_PARAMETERS = 15

DBG_ERROR_BAD_EXE_FORMAT = 193

DBG_POLL_MS                 = 50
DBG_ERROR_SEM_TIMEOUT       = 0x79
DBG_ERROR_INVALID_HANDLE    = 6

TRAP_FLAG                   = 0x100
DBG_CONTEXT_CONTROL         = 00010001h
DBG_CONTEXT_FULL            = 00010007h
DBG_CONTEXT_DEBUG_REGISTERS = 00010010h    
DBG_CONTEXT_DR_CONTROL      = 00010011h    
DBG_RESUME_FLAG             = 00010000h    


struct EXCEPTION_RECORD
    ExceptionCode           dd ?
    ExceptionFlags          dd ?
    ExceptionRecord         dd ?
    ExceptionAddress        dd ?
    NumberParameters        dd ?
    ExceptionInformation    dd EXCEPTION_MAXIMUM_PARAMETERS dup (?)
ends

struct EXCEPTION_DEBUG_INFO
    ExceptionRecord EXCEPTION_RECORD
    dwFirstChance   dd ?
ends

struct CREATE_THREAD_DEBUG_INFO
    hThread                 dd ?
    lpThreadLocalBase       dd ?
    lpStartAddress          dd ?
ends

struct CREATE_PROCESS_DEBUG_INFO
    hFile                   dd ?
    hProcess                dd ?
    hThread                 dd ?
    lpBaseOfImage           dd ?
    dwDebugInfoFileOffset   dd ?
    nDebugInfoSize          dd ?
    lpThreadLocalBase       dd ?
    lpStartAddress          dd ?
    lpImageName             dd ?
    fUnicode                dw ?
ends

struct EXIT_THREAD_DEBUG_INFO
    dwExitCode  dd ?
ends

struct EXIT_PROCESS_DEBUG_INFO
    dwExitCode  dd ?
ends

struct LOAD_DLL_DEBUG_INFO
    hFile                   dd ?
    lpBaseOfDll             dd ?
    dwDebugInfoFileOffset   dd ?
    nDebugInfoSize          dd ?
    lpImageName             dd ?
    fUnicode                dw ?
ends

struct UNLOAD_DLL_DEBUG_INFO
    lpBaseOfDll dd ?
ends

struct OUTPUT_DEBUG_STRING_INFO
    lpDebugStringData       dd ?
    fUnicode                dw ?
    nDebugStringLength      dw ?
ends

struct RIP_INFO
    dwError dd ?
    dwType  dd ?
ends

struct DEBUG_EVENT
    dwDebugEventCode    dd ?
    dwProcessId         dd ?
    dwThreadId          dd ?
    union
        uException         EXCEPTION_DEBUG_INFO
        uCreateThread      CREATE_THREAD_DEBUG_INFO
        uCreateProcessInfo CREATE_PROCESS_DEBUG_INFO
        uExitThread        EXIT_THREAD_DEBUG_INFO
        uExitProcess       EXIT_PROCESS_DEBUG_INFO
        uLoadDll           LOAD_DLL_DEBUG_INFO
        uUnloadDll         UNLOAD_DLL_DEBUG_INFO
        uDebugString       OUTPUT_DEBUG_STRING_INFO
        uRipInfo           RIP_INFO
    ends
ends

struct DBG_CONTEXT
    ContextFlags        dd ?
    Dr0                 dd ?
    Dr1                 dd ?
    Dr2                 dd ?
    Dr3                 dd ?
    Dr6                 dd ?
    Dr7                 dd ?
    FloatSave           rb 112
    SegGs               dd ?
    SegFs               dd ?
    SegEs               dd ?
    SegDs               dd ?
    Edi                 dd ?
    Esi                 dd ?
    Ebx                 dd ?
    Edx                 dd ?
    Ecx                 dd ?
    Eax                 dd ?
    Ebp                 dd ?
    Eip                 dd ?
    SegCs               dd ?
    EFlags              dd ?
    Esp                 dd ?
    SegSs               dd ?
    ExtendedRegisters   rb 512
ends