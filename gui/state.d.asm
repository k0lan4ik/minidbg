;  window handles 
hToolbar        dd 0
hToolbarImages  dd 0
hDisasmList     dd 0
hRegistersList  dd 0
hMemoryList     dd 0
hStackList      dd 0
hLogList        dd 0
hStatusBar      dd 0

;  panel visibility 
viewDisasm      dd 1
viewRegisters   dd 1
viewMemory      dd 1
viewStack       dd 1
viewLog         dd 1

viewTable dd IDM_VIEW_DISASSEMBLY, viewDisasm,    hDisasmList, \
             IDM_VIEW_REGISTERS,   viewRegisters, hRegistersList, \
             IDM_VIEW_MEMORY,      viewMemory,    hMemoryList, \
             IDM_VIEW_STACK,       viewStack,     hStackList, \
             IDM_VIEW_LOG,         viewLog,       hLogList

;  layout 
splitRects          dd 12 dup 0
dragIndex           dd -1
rightColPref        dd 220
upperPercent        dd 55
logHeightPref       dd 110
layoutHdwp          dd 0
layoutListTop       dd 0
layoutAvailable     dd 0
layoutStatusHeight  dd 0

;  debugger state 
curUiState      dd 0
curEip          dd 0
curAddr         dd 0
curInsnLen      dd 0
curIsCall       dd 0

;  navigation 
disasmBase      dd 0
memBase         dd 0
memInit         dd 0
gotoTarget      dd 0
gotoResult      dd 0

;  disassembly cache 
codeCache       dd 0
stageBuf        dd 0
codeCount       dd 0
extPending      dd 0
extUpFailed     dd 0

;  memory and stack 
memData         dd 0
chunkEpoch      dd 0
chunkOk         dd 0
memCacheBase    dd 0
memEpoch        dd 1
stackData       dd 0
stackBase       dd 0
stackRows       dd 0
stackMode       dd 0

;  call frames and modules 
frameCount      dd 0
frames          dd FRAME_MAX * 3 dup 0
moduleCount     dd 0
modules         dd MOD_MAX * MOD_SIZE / 4 dup 0
