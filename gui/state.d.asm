; Initialized state: variables that must start with a value other than 0.
; Everything that starts as 0 is in state.ud.asm.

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
dragIndex       dd -1
rightColPref    dd 220
upperPercent    dd 55
logHeightPref   dd 110

;  memory 
memEpoch        dd 1

;  options 
optBreakEntry   dd 1