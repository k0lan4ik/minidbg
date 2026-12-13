; ---------- resource identifiers ----------
IDR_MAIN_MENU           = 101
IDR_ACCEL               = 102
IDD_GOTO                = 201
IDB_TOOLBAR             = 301
IDI_MAIN                = 1

; ---------- menu commands ----------
IDM_FILE_OPEN           = 2001
IDM_FILE_EXIT           = 2002
IDM_HELP_ABOUT          = 2003

IDM_VIEW_DISASSEMBLY    = 2101
IDM_VIEW_REGISTERS      = 2102
IDM_VIEW_MEMORY         = 2103
IDM_VIEW_STACK          = 2104
IDM_VIEW_LOG            = 2105
IDM_VIEW_FRAMES         = 2110

IDM_DEBUG_START         = 2201
IDM_DEBUG_CONTINUE      = 2202
IDM_DEBUG_PAUSE         = 2203
IDM_DEBUG_STEP          = 2204
IDM_DEBUG_STOP          = 2205
IDM_DEBUG_STEPOVER      = 2206
IDM_DEBUG_RUNTO         = 2207
IDM_DEBUG_TOGGLEBP      = 2208

IDM_GOTO_ADDR           = 2301
IDM_GOTO_DATA           = 2302
IDM_GOTO_ESP            = 2303
IDM_DISASM_EIP          = 2310
IDM_DISASM_HERE         = 2311
IDM_STACK_DISASM        = 2312
IDM_STACK_MEMORY        = 2313

; ---------- control identifiers ----------
IDC_DISASM_LIST         = 3201
IDC_REGISTERS_LIST      = 3202
IDC_MEMORY_LIST         = 3203
IDC_STACK_LIST          = 3204
IDC_LOG_LIST            = 3205
IDC_STATUS_BAR          = 3301
IDC_TOOLBAR             = 3302
IDC_GOTO_EDIT           = 3401

; ---------- window styles ----------
LISTVIEW_STYLE          = 0900Dh        ; REPORT + SINGLESEL + SHOWSELALWAYS + OWNERDATA + NOSORTHEADER
LIST_VIEW_WINDOW_STYLE  = WS_CHILD + WS_VISIBLE + WS_TABSTOP + LISTVIEW_STYLE
REGISTERS_WINDOW_STYLE  = WS_CHILD + WS_VISIBLE + WS_VSCROLL + LBS_NOINTEGRALHEIGHT
LOG_WINDOW_STYLE        = REGISTERS_WINDOW_STYLE + WS_HSCROLL

; ---------- toolbar ----------
TOOLBAR_ICON_SIZE       = 24
TOOLBAR_ITEMS           = 12
TOOLBAR_GAP             = 6
TOOLBAR_MASK_COLOR      = 00FF00FFh

TBX_BUTTON              = 0
TBX_SEP                 = 1
TBX_ENABLED             = 4

BUTTON_COUNT            = 8
BUTTON_ENTRY_SIZE       = 8

macro tbbtn image, id, style {
    dd  image, id
    db  TBX_ENABLED, style, 0, 0
    dd  0, -1
}

; ---------- debugger UI states ----------
DBG_UI_IDLE             = 0
DBG_UI_RUNNING          = 1
DBG_UI_PAUSED           = 2

BTN_IDLE                = 1
BTN_RUNNING             = 2
BTN_PAUSED              = 4


; ---------- layout ----------
MIN_WINDOW_WIDTH        = 480
MIN_WINDOW_HEIGHT       = 320
MIN_PANELS_HEIGHT       = 40
MIN_LEFT_WIDTH          = 250
MIN_RIGHT_WIDTH         = 120
MIN_LOG_HEIGHT          = 40
MIN_ROW_PERCENT         = 15
MAX_ROW_PERCENT         = 85

VIEW_COUNT              = 5
VIEW_ENTRY_SIZE         = 12

REG_COUNT               = 16
LOG_LIMIT               = 5000          ; older log lines are deleted

; ---------- list views ----------
LVX_EX_STYLE            = 010020h       ; FULLROWSELECT + DOUBLEBUFFER

LVX_GETITEMCOUNT        = 1004h
LVX_GETNEXTITEM         = 100Ch
LVX_HITTEST             = 1012h
LVX_ENSUREVISIBLE       = 1013h
LVX_GETTOPINDEX         = 1027h
LVX_GETCOUNTPERPAGE     = 1028h
LVX_SETITEMSTATE        = 102Bh
LVX_SETITEMCOUNT        = 102Fh
LVX_SETEXTSTYLE         = 1036h
LVX_SETCOLUMNW          = 1060h
LVX_INSERTCOLUMNW       = 1061h

LVX_NOINVALIDATEALL     = 1
LVX_NOSCROLL            = 2
LVX_SELECTED            = 2
LVX_FOCUSED             = 1
LVX_IF_TEXT             = 1
LVX_CF_WIDTH            = 2
LVX_CF_TEXT             = 4

LVX_NOTIFY_CUSTOMDRAW   = 0FFFFFFF4h
LVX_NOTIFY_DBLCLK       = 0FFFFFFFDh
LVX_NOTIFY_CACHEHINT    = 0FFFFFF8Fh
LVX_NOTIFY_GETDISPINFOW = 0FFFFFF4Fh
TTN_GETDISPINFOW_CODE   = 0FFFFFDEEh

CDDS_PREPAINT           = 1
CDDS_ITEMPREPAINT       = 10001h
CDIS_SELECTED           = 1
CDRF_NEWFONT            = 2
CDRF_NOTIFYITEMDRAW     = 20h

COLOR_ROW_EIP           = 00FFE8CCh
COLOR_ROW_BP            = 00D0D0FFh
COLOR_ROW_EIP_BP        = 00A0C8FFh

; ---------- custom window messages ----------
WM_DBG_UP               = 8001h
WM_DBG_DOWN             = 8002h
WM_DBG_MEM              = 8003h
WM_DBG_REBUILD          = 8004h
WM_DBG_EVENT            = 8005h

PENDING_UP              = 1
PENDING_DOWN            = 2
PENDING_MEM             = 4
PENDING_REBUILD         = 8

; ---------- disassembly cache ----------
CE_ADDR                 = 0
CE_LEN                  = 4
CE_BYTES                = 8
CE_EPOCH                = 24
CE_TEXT                 = 28
CE_TEXT_CHARS           = 63            ; text is stored as bytes, 0-terminated
CE_SIZE                 = 92

CODE_CACHE_LINES        = 8192          ; upper limit, memory is allocated on demand
STAGE_LINES             = 260
CODE_CHUNK              = 512
CODE_INIT_LINES         = 300
CODE_DOWN_LINES         = 256
EXTEND_MARGIN           = 8
DISASM_CTX_LINES        = 5
BACK_BYTES              = 256
BACK_SKIP               = 4

; ---------- memory and stack ----------
MEM_CACHE_BYTES         = 65536
MEM_ROWS                = 4096
MEM_PRE_BYTES           = 4096
MEM_CHUNK               = 256
MEM_CHUNKS              = 256
MEM_EDGE_ROWS           = 16
STACK_BYTES             = 4096

; ---------- call frames and modules ----------
FRAME_LIMIT             = 16384
BUF_MIN_CAP             = 16
FRAME_ENTRY             = 12
STACK_WALK_LIMIT        = 400000h
MOD_LIMIT               = 4096
MOD_SIZE                = 56

PE_HEADER_READ          = 1024
