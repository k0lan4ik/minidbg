; Uninitialized data of the application.
; Included at the very end of '.data' so it is not stored in the .exe file.
; The loader zero-fills it, so every variable here starts as 0.

msg                 MSG

DbgGetApiVersion    dd ?
DbgCreate           dd ?
DbgDestroy          dd ?
DbgStart            dd ?
DbgSetEventCallback dd ?
DbgFreeEvent        dd ?
DbgResume           dd ?
DbgStep             dd ?
DbgPause            dd ?
DbgStop             dd ?
DbgGetRegisters     dd ?
DbgToggleBreakpoint dd ?
DbgIsBreakpoint     dd ?
DbgRunTo            dd ?
DbgReadMemory       dd ?
DbgGetBaseAddress   dd ?
DbgFindModule       dd ?
DbgGetStackFrames   dd ?
DbgWriteMemory      dd ?
DbgSetRegisters     dd ?
DbgSetOptions       dd ?
DbgGetBreakpointCount dd ?
DbgGetBreakpoints   dd ?
DbgSetHwBreakpoint  dd ?
DbgRemoveHwBreakpoint dd ?
DisasmStart         dd ?

coreModule          dd ?
disasmModule        dd ?
dbgSession          dd ?
hMainWnd            dd ?
hAccel              dd ?
