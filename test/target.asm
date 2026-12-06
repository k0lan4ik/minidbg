format PE GUI 4.0
entry start

section '.data' data readable writeable

    counter dd 0

section '.text' code readable executable

start:
    mov     eax, 0x11111111
    mov     ebx, 0x22222222
    mov     esi, 0x55555555
    mov     edi, 0x66666666
    mov     ebp, 0x77777777

    ; Стек: сверху вниз CAFEBABE, "MiniDbg-TEST-OK!", DEADBEEF
    push    0xDEADBEEF
    push    0x214B4F2D          ; '-OK!'
    push    0x54534554          ; 'TEST'
    push    0x2D676244          ; 'Dbg-'
    push    0x696E694D          ; 'Mini'
    push    0xCAFEBABE

.loop:
    mov     ecx, 5
    mov     edx, ecx
    add     edx, 3
    sub     edx, 1
    xor     ecx, ecx
    lea     ecx, [edx*2 + 1]
    shl     ecx, 2
    cmp     ecx, 60
    jne     .never
    test    edx, edx
    call    helper
    inc     dword [counter]
    nop
    jmp     .loop

.never:
    int3                        ; сюда попадать нельзя

helper:
    mov     edx, 0x1234
    ret