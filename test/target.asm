format PE GUI 4.0
entry start

include 'win32w.inc'
include 'encoding\utf8.inc'

section '.data' data readable writeable

    ansiMsg     db 'Test: ANSI debug string', 13, 10, 0
    wideMsg     du 'Test: Unicode string - привет, мир', 13, 10, 0
    longMsg     db 3000 dup ('L')
                db 13, 10, 0
    afterMsg    db 'Test: continued after exception', 13, 10, 0
    dllName     du 'winmm.dll', 0

section '.text' code readable executable

start:
    invoke  OutputDebugStringA, ansiMsg
    invoke  OutputDebugStringW, wideMsg
    invoke  OutputDebugStringA, longMsg
    invoke  Sleep, 200

    invoke  CreateThread, NULL, 0, ThreadProc, 0, 0, NULL
    mov     ebx, eax
    invoke  CreateThread, NULL, 0, ThreadProc, 1, 0, NULL
    mov     esi, eax
    invoke  WaitForSingleObject, ebx, 5000
    invoke  WaitForSingleObject, esi, 5000
    invoke  CloseHandle, ebx
    invoke  CloseHandle, esi
    invoke  Sleep, 200

    invoke  LoadLibraryW, dllName
    test    eax, eax
    jz      @F
    invoke  FreeLibrary, eax
@@:
    invoke  Sleep, 200

    int3

    push    sehHandler
    push    dword [0]
    mov     [0], esp

    xor     eax, eax
    mov     dword [eax], 1   

recover:
    pop     dword [0]
    add     esp, 4

    invoke  OutputDebugStringA, afterMsg
    invoke  Sleep, 200

    invoke  ExitProcess, 42

sehHandler:
    mov     eax, [esp + 12]
    mov     dword [eax + 0B8h], recover   
    xor     eax, eax                   
    ret

proc ThreadProc, param
    invoke  Sleep, 50
    mov     eax, [param]
    add     eax, 7
    ret
endp

section '.idata' import data readable writeable

    library kernel32, 'KERNEL32.DLL'
    include 'api\kernel32.inc'