; demo.asm - demonstration target for MiniDbg (32-bit PE console program)
format PE console 4.0
entry start

include 'win32a.inc'

ARRAY_COUNT = 10
WORKERS     = 2
TICKS       = 40

section '.text' code readable executable

start:
        invoke  GetStdHandle, STD_OUTPUT_HANDLE
        mov     [hOut], eax
        stdcall Print, txtBanner
        invoke  OutputDebugStringA, dbgStart

        ; 1. Recursion: Fib(10) = 55 (watch the stack panel grow)
        stdcall Fib, 10
        mov     [resFib], eax
        stdcall PrintValue, lblFib, eax

        ; 2. Loop with multiplication: Fact(6) = 720
        stdcall Fact, 6
        mov     [resFact], eax
        stdcall PrintValue, lblFact, eax

        ; 3. Bubble sort of the array in .data (watch the memory panel)
        stdcall SortArray
        stdcall PrintValue, lblSort, [array]

        ; 4. Byte loop over a string
        stdcall Checksum, txtSample
        mov     [resSum], eax
        stdcall PrintValue, lblSum, eax

        ; 5. Exceptions handled by the program (first-chance events in the log)
        call    DemoSeh

        ; 6. DLL load and unload events
        invoke  OutputDebugStringA, dbgDll
        invoke  LoadLibraryA, dllName
        mov     [hDll], eax
        invoke  FreeLibrary, eax

        ; 7. Two worker threads (thread create/exit events)
        invoke  OutputDebugStringA, dbgThreads
        invoke  CreateThread, 0, 0, WorkerThread, 1, 0, 0
        mov     [hThr], eax
        invoke  CreateThread, 0, 0, WorkerThread, 2, 0, 0
        mov     [hThr+4], eax
        invoke  WaitForMultipleObjects, WORKERS, hThr, TRUE, -1
        invoke  CloseHandle, [hThr]
        invoke  CloseHandle, [hThr+4]
        stdcall PrintValue, lblCnt, [counter]

        ; 8. Long running loop: time to press Pause
        invoke  OutputDebugStringA, dbgLoop
        mov     dword [tick], 0
.tick:
        cinvoke wsprintfA, lineBuf, fmtTick, [tick], [counter]
        stdcall Print, lineBuf
        invoke  Sleep, 250
        inc     dword [tick]
        cmp     dword [tick], TICKS
        jb      .tick

        invoke  OutputDebugStringA, dbgDone
        invoke  ExitProcess, 42

proc Print pStr
        invoke  lstrlenA, [pStr]
        invoke  WriteFile, [hOut], [pStr], eax, written, 0
        ret
endp

proc PrintValue pLabel, value
        cinvoke wsprintfA, lineBuf, fmtLine, [pLabel], [value], [value]
        stdcall Print, lineBuf
        ret
endp

proc Fib n
        mov     eax, [n]
        cmp     eax, 2
        jb      .done
        dec     eax
        stdcall Fib, eax
        push    eax
        mov     eax, [n]
        sub     eax, 2
        stdcall Fib, eax
        pop     ecx
        add     eax, ecx
.done:
        ret
endp

proc Fact n
        mov     ecx, [n]
        mov     eax, 1
.loop:
        cmp     ecx, 1
        jbe     .done
        mul     ecx
        dec     ecx
        jmp     .loop
.done:
        ret
endp

proc SortArray uses ebx esi
        mov     ecx, ARRAY_COUNT - 1
.outer:
        xor     esi, esi
        mov     edx, ecx
.inner:
        mov     eax, [array + esi*4]
        mov     ebx, [array + esi*4 + 4]
        cmp     eax, ebx
        jbe     .noswap
        mov     [array + esi*4], ebx
        mov     [array + esi*4 + 4], eax
.noswap:
        inc     esi
        cmp     esi, edx
        jb      .inner
        dec     ecx
        jnz     .outer
        ret
endp

proc Checksum pStr
        mov     edx, [pStr]
        xor     eax, eax
.next:
        movzx   ecx, byte [edx]
        test    ecx, ecx
        jz      .done
        rol     eax, 5
        add     eax, ecx
        inc     edx
        jmp     .next
.done:
        ret
endp

proc WorkerThread param
        mov     ecx, 5
.loop:
        push    ecx
        lock inc dword [counter]
        invoke  Sleep, 100
        pop     ecx
        loop    .loop
        invoke  OutputDebugStringA, dbgWorker
        mov     eax, [param]
        ret
endp

DemoSeh:
        push    SehHandler
        push    dword [fs:0]
        mov     [fs:0], esp
        invoke  OutputDebugStringA, dbgSeh
        invoke  RaiseException, 0E0000001h, 0, 0, 0
        int3
        pop     dword [fs:0]
        add     esp, 4
        ret

SehHandler:
        invoke  OutputDebugStringA, dbgCaught
        xor     eax, eax
        ret

section '.data' data readable writeable

txtBanner  db 'MiniDbg demo target',13,10,0
txtSample  db 'Debugging is fun',0
lblFib     db 'Fib(10)',0
lblFact    db 'Fact(6)',0
lblSort    db 'Min of sorted array',0
lblSum     db 'Checksum',0
lblCnt     db 'Worker counter',0
fmtLine    db '%s = %u (0x%08X)',13,10,0
fmtTick    db 'tick %u, counter %u',13,10,0
dllName    db 'version.dll',0
dbgStart   db 'demo: start',0
dbgSeh     db 'demo: raising exceptions',0
dbgCaught  db 'demo: exception handled by program',0
dbgDll     db 'demo: loading version.dll',0
dbgThreads db 'demo: starting workers',0
dbgWorker  db 'demo: worker finished',0
dbgLoop    db 'demo: entering main loop (press Pause)',0
dbgDone    db 'demo: finished',0

align 4
array      dd 9, 3, 7, 1, 8, 2, 5, 4, 6, 0
counter    dd 0
tick       dd 0
resFib     dd 0
resFact    dd 0
resSum     dd 0
hOut       dd 0
hDll       dd 0
written    dd 0
hThr       dd 0, 0
lineBuf    rb 256

section '.idata' import data readable writeable

library kernel32, 'KERNEL32.DLL', \
        user32,   'USER32.DLL'

include 'api\kernel32.inc'
include 'api\user32.inc'
