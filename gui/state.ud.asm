
;  window handles 
hToolbar        dd ?
hToolbarImages  dd ?
hDisasmList     dd ?
hRegistersList  dd ?
hMemoryList     dd ?
hStackList      dd ?
hLogList        dd ?
hStatusBar      dd ?

;  layout 
splitRects          rd 12
layoutHdwp          dd ?
layoutListTop       dd ?
layoutAvailable     dd ?
layoutStatusHeight  dd ?

;  debugger state 
curUiState      dd ?
curEip          dd ?
curAddr         dd ?
curInsnLen      dd ?
curIsCall       dd ?

;  navigation 
disasmBase      dd ?
memBase         dd ?
memInit         dd ?
gotoTarget      dd ?
gotoResult      dd ?

;  disassembly cache 
codeCache       dd ?
codeCap         dd ?
stageBuf        dd ?
codeCount       dd ?
extPending      dd ?
extUpFailed     dd ?

;  memory and stack 
memData         dd ?
chunkEpoch      dd ?
chunkOk         dd ?
memCacheBase    dd ?
stackData       dd ?
stackBase       dd ?
stackRows       dd ?
stackMode       dd ?

;  call frames and modules 
frameCount      dd ?
framesData      dd ?
frameCap        dd ?
moduleCount     dd ?
modulesData     dd ?
moduleCap       dd ?

;  empty event data 
zeroData        rd 4
