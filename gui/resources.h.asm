IDR_MAIN_MENU           = 101
IDR_ACCEL               = 102

IDM_FILE_OPEN           = 2001
IDM_FILE_EXIT           = 2002
IDM_HELP_ABOUT          = 2003

IDM_VIEW_DISASSEMBLY    = 2101
IDM_VIEW_REGISTERS      = 2102
IDM_VIEW_MEMORY         = 2103
IDM_VIEW_STACK          = 2104
IDM_VIEW_LOG            = 2105

IDM_DEBUG_START         = 2201
IDM_DEBUG_CONTINUE      = 2202
IDM_DEBUG_PAUSE         = 2203
IDM_DEBUG_STEP          = 2204
IDM_DEBUG_STOP          = 2205
IDM_DEBUG_STEPOVER      = 2206
IDM_DEBUG_RUNTO         = 2207
IDM_DEBUG_TOGGLEBP      = 2208

IDC_DISASM_LIST         = 3201
IDC_REGISTERS_LIST      = 3202
IDC_MEMORY_LIST         = 3203
IDC_STACK_LIST          = 3204
IDC_LOG_LIST            = 3205

IDC_STATUS_BAR          = 3301
IDC_TOOLBAR             = 3302

IDI_MAIN                = 1
IDB_TOOLBAR             = 301

TOOLBAR_ICON_SIZE       = 24
TOOLBAR_ITEMS           = 12
TOOLBAR_GAP             = 6

TBX_BUTTON              = 0
TBX_SEP                 = 1
TBX_ENABLED             = 4

TIMER_ID                = 1
MIN_PANELS_HEIGHT       = 40
MIN_PANEL_WIDTH         = 50

DBG_UI_IDLE             = 0
DBG_UI_RUNNING          = 1
DBG_UI_PAUSED           = 2

BTN_IDLE                = 1
BTN_RUNNING             = 2
BTN_PAUSED              = 4

BUTTON_COUNT            = 8
BUTTON_ENTRY_SIZE       = 8

REG_COUNT               = 16

VIEW_COUNT              = 5
VIEW_ENTRY_SIZE         = 12

MIN_WINDOW_WIDTH        = 480
MIN_WINDOW_HEIGHT       = 320
MIN_LEFT_WIDTH          = 250
MIN_RIGHT_WIDTH         = 120
MIN_LOG_HEIGHT          = 40
MIN_ROW_PERCENT         = 15
MAX_ROW_PERCENT         = 85

IDM_GOTO_ADDR           = 2301
IDM_GOTO_DATA           = 2302
IDM_GOTO_ESP            = 2303

IDD_GOTO                = 201
IDC_GOTO_EDIT           = 3401

PE_HEADER_READ          = 1024

MEM_VIEW_BYTES          = 2048
DISASM_VIEW_BYTES       = 1024

IDM_DISASM_EIP          = 2310
IDM_DISASM_HERE         = 2311
IDM_STACK_DISASM        = 2312
IDM_STACK_MEMORY        = 2313

LISTVIEW_STYLE          = 0500Dh
LVX_EX_STYLE            = 010020h

LVX_GETITEMCOUNT        = 1004h
LVX_GETNEXTITEM         = 100Ch
LVX_HITTEST             = 1012h
LVX_ENSUREVISIBLE       = 1013h
LVX_GETTOPINDEX         = 1027h
LVX_GETCOUNTPERPAGE     = 1028h
LVX_SETITEMSTATE        = 102Bh
LVX_SETITEMCOUNT        = 102Fh
LVX_SETEXTSTYLE         = 1036h
LVX_INSERTCOLUMNW       = 1061h

LVX_NOINVALIDATEALL     = 1
LVX_NOSCROLL            = 2
LVX_SELECTED            = 2
LVX_FOCUSED             = 1

LVX_NOTIFY_GETDISPINFOW = 0FFFFFF4Fh
LVX_NOTIFY_CACHEHINT    = 0FFFFFF8Fh
LVX_NOTIFY_DBLCLK       = 0FFFFFFFDh

WM_DBG_UP               = 8001h
WM_DBG_DOWN             = 8002h
WM_DBG_MEM              = 8003h

CE_ADDR                 = 0
CE_LEN                  = 4
CE_BYTES                = 8
CE_EPOCH                = 24
CE_TEXT                 = 28
CE_SIZE                 = 156
WM_DBG_REBUILD          = 8004h

CODE_CACHE_LINES        = 8192
STAGE_LINES             = 260
CODE_CHUNK              = 512
CODE_INIT_LINES         = 300
CODE_DOWN_LINES         = 256
EXTEND_MARGIN           = 8
DISASM_CTX_LINES        = 5
BACK_BYTES              = 256
BACK_SKIP               = 4

MEM_CACHE_BYTES         = 65536
MEM_ROWS                = 4096
MEM_PRE_BYTES           = 4096
MEM_CHUNK               = 256
MEM_CHUNKS              = 256
MEM_EDGE_ROWS           = 16
STACK_BYTES             = 4096

IDM_VIEW_FRAMES         = 2110
FRAME_MAX               = 64
STACK_WALK_LIMIT        = 400000h
MOD_MAX                 = 64
MOD_SIZE                = 56

macro tbbtn image, id, style {
    dd  image, id
    db  TBX_ENABLED, style, 0, 0
    dd  0, -1
}