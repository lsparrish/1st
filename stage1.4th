# stage1.4th - Pure-Forth assembler for line 1 of 1st.4th (Stage 1)
# Assembles the 16-op 64-bit u4-stream Stage 1 bootstrap at origin = 0.
# Uses two 1-seed minimal perfect hashes (h & 15):
#   - 16 VM primitives packed into a 1-u64 `opcode-table`
#   - 16 Stage 2 bootstrap symbols stored in a 16-u64 `symbol-table` at u4 608
#   - 6 single-character prefixes packed into a 14-u4 `prefix-table` (char & 7)
# Usage: ./vm repl.rom < stage1.4th

# Roll back all assembler definitions and scratch buffers once hex is emitted,
# leaving the host dictionary and heap untouched.
marker -stage1

# --- Assembler constants, buffers, and state ---------------------------------

0    const origin               # u4 origin (Stage 1 loads at u4 0..511)
16   const bucket-count         # Number of MPH buckets (4-bit index: 0..15)
8    const prefix-slots         # Prefix dispatch table slots (indexed by char & 7)
14   const prefix-u4s           # Width of packed 56-bit prefix offset table in u4s
528  const here-addr            # Header u4 address holding `here` (u64 #33)
608  const symtab-addr          # 16-u64 MPH symbol table (u4 608..863)
864  const stage2-addr          # Stage 2 start (u4 864, u64 #54)

def u64s 4 shl end

64   u64s allot const fixup-sites     # Target u4 address of each 3-u4 forward reference
64   u64s allot const fixup-labels    # Label variable pointer for each forward reference
512  allot const name-chars           # Packed ASCII bytes of the current 16-name set
16   u64s allot const name-starts     # Start u4 address in name-chars for name i
16   u64s allot const name-lengths    # Character length of name i
8    u64s allot const prefix-handlers # Maps prefix slot (char & 7) -> handler label variable

var image-base                  # Host `here` where Stage 1 assembly starts
var fixup-count                 # Number of recorded forward label fixups
var prefix-table-site           # Target u4 address of the 14-u4 prefix literal
var name-count                  # Number of names currently loaded (<= bucket-count)

# --- Image addressing and u4 emission ----------------------------------------

# ( -- addr ) Current target u4 address (relative to `origin`).
def cursor       here@ image-base@ sub origin add end

# ( addr -- u4_addr ) Map a target u4 address to its host u4 address.
def image-addr   origin sub image-base@ add end

# ( count -- ) Emit `count` zero u4s at `here`.
def emit-zeros   begin dup while 0 emitu4 1 sub repeat drop end

# ( value bits addr -- ) Write `bits / 4` u4s of `value` MSB-first at target `addr`.
def write-u4s
    tor
    begin dup while
        4 sub
        over over shr rget image-addr putu4
        fromr 1 add tor
    repeat
    fromr drop drop drop
end

# --- Labels, fixups, and target VM instruction DSL ---------------------------

# ( -- ) Allocate a target label variable (`label <name>`).
def label           var end

# ( label -- ) Bind a label variable to the current `cursor`.
def mark            cursor swap ! end

# ( label -- ) Emit a fixed 5-u4 12-bit `lit` (`1 3 xxx`) and record a fixup.
# Fixed 3 u4s cover addresses 0..2047 so branch sizes stay fixed before resolution.
def push-label,
    1 emitu4 3 emitu4
    fixup-count@ u64s fixup-labels add !
    cursor fixup-count@ u64s fixup-sites add !
    fixup-count@ 1 add fixup-count!
    3 emit-zeros
end

# ( label -- ) Emit conditional branch (`zbranch` = 2) or subroutine call (`exec` = 3).
def jump-if-zero,   push-label, 2 emitu4 end
def call,           push-label, 3 emitu4 end

# Target VM primitive opcode emitters (trailing comma marks target emission).
def exit,           0  emitu4 end
def dup,            4  emitu4 end
def drop,           5  emitu4 end
def swap,           6  emitu4 end
def to-return,      7  emitu4 end
def from-return,    8  emitu4 end
def get,            9  emitu4 emitu4 end
def put,            10 emitu4 emitu4 end
def add,            11 emitu4 end
def nand,           12 emitu4 end
def shift-right,    13 emitu4 end
def less-than,      14 emitu4 end
def syscall,        15 emitu4 end

# Zero-cost target macros expanding to minimal 4-bit opcode sequences.
# Unconditional `jump,` uses `tor exit` (saves a literal vs `0 lit target zbranch`).
def jump,              push-label, to-return, exit, end
def jump-if-at-least,  swap emitlit less-than, jump-if-zero, end
def jump-if-equal,     swap neg emitlit add, jump-if-zero, end
def bitwise-not,       dup, nand, end
def bitwise-and,       nand, bitwise-not, end
def mask,              emitlit bitwise-and, end
def shift-left-1,      dup, add, end
def shift-left-2,      shift-left-1, shift-left-1, end
def shift-left-4,      shift-left-2, shift-left-2, end
def read-byte,         1 emitlit syscall, end
def get-here,          here-addr emitlit 0 get, end
def put-here,          here-addr emitlit 0 put, end

# ( index -- ) Patch recorded 3-u4 forward/backward reference `index` with its target PC.
def patch-fixup
    dup u64s fixup-labels add @ @
    12
    rot u64s fixup-sites add @
    write-u4s
end

# Backpatch every recorded label reference in the assembled image.
def resolve-labels
    0 begin dup fixup-count@ lt while
        dup patch-fixup
        1 add
    repeat
    drop
end

# --- Prefix dispatch table ---------------------------------------------------

# ( default-label -- ) Point every prefix slot (0..7) at `default-label`.
def reset-prefix-table
    0 begin dup prefix-slots lt while
        over over u64s prefix-handlers add !
        1 add
    repeat
    drop drop
end

# ( label char -- ) Register a prefix handler label into slot `char & 7`.
def on-prefix  7 and u64s prefix-handlers add ! end

# ( -- ) Emit a 56-bit signed `lit` (`1 14` + 14 placeholder u4s) for the prefix table.
# Slot 7 sits at offset 0 (`prefix-base`), so byte 7 sign-extends from bit 55 (0) to 0x00.
def emit-prefix-table,
    1 emitu4 14 emitu4
    cursor prefix-table-site!
    prefix-u4s emit-zeros
end

# ( base -- ) Pack prefix handler offsets (< 128 u4s from `base`) into `prefix-table-site`.
def resolve-prefix-table
    7 u64s prefix-handlers add @ @ over eq zeq if -1 sys then
    tor 0
    0 begin dup 7 lt while
        dup u64s prefix-handlers add @ @ rget sub
        dup 128 lt zeq if -1 sys then
        over 3 shl shl
        rot or swap
        1 add
    repeat
    drop fromr drop
    prefix-u4s 4 mul prefix-table-site@ write-u4s
end

# --- Minimal perfect hash generator ------------------------------------------

# ( src len dst -- dst' ) Copy `len` bytes from `src` to `dst`, returning updated `dst`.
def copy-bytes
    tor
    begin dup while
        over getu8 rget putu8
        fromr 2 add tor
        swap 2 add swap 1 sub
    repeat
    drop drop fromr
end

# ( dst index -- dst' ) Read one name into `name-chars` at `dst` and record its span.
def read-name
    tor
    dup rget u64s name-starts add !
    word
    dup fromr u64s name-lengths add !
    rot copy-bytes
end

# ( count -- ) Read `count` (<= 16) whitespace-delimited names into `name-chars` for MPH search.
def read-names
    name-count!
    name-chars
    0 begin dup name-count@ lt while
        swap over read-name swap
        1 add
    repeat
    drop drop
end

# ( hash char -- hash' ) Mix one ASCII byte: `(h << 2) + (h >> 2) + c`.
# Uses only shifts and adds so Stage 1's tiny u4 VM can run the exact same loop.
def mix-char
    swap dup 2 shl swap 2 shr add add
end

# ( addr len seed -- hash ) Hash a token string starting from `seed`.
def hash-token
    tor
    begin dup while
        over getu8 fromr swap mix-char tor
        swap 2 add swap 1 sub
    repeat
    drop drop fromr
end

# ( index seed -- bucket ) Compute 4-bit MPH bucket `(hash & 15)` for name `index`.
def name-bucket
    over u64s name-starts add @
    rot  u64s name-lengths add @
    rot  hash-token
    15 and
end

# ( seed -- ok ) Return -1 if `seed` maps all `name-count` names to distinct 4-bit buckets.
def seed-unique?
    tor 0
    0 begin dup name-count@ lt while
        1 over rget name-bucket shl
        rot over over and if drop drop drop fromr drop 0 exit then
        or swap
        1 add
    repeat
    drop drop fromr drop -1
end

# ( -- seed ) Find smallest non-negative minimal perfect hash seed (aborts after 4M tries).
def find-hash-seed
    0 begin dup seed-unique? zeq while
        1 add
        dup 4194304 lt zeq if -1 sys then
    repeat
end

# ( seed -- table ) Pack opcode `i` (0..15) into u4 `name-bucket(i, seed)` of one u64.
# At runtime Stage 1 decodes a primitive in 4 instructions via `(table >> (h * 4)) & 15`.
def pack-opcode-table
    tor 0
    0 begin dup bucket-count lt while
        dup rget name-bucket 2 shl
        over swap shl
        rot or swap
        1 add
    repeat
    drop fromr drop
end

# --- Hexadecimal output ------------------------------------------------------

# ( u4 -- ) Print `0..15` as lowercase hex ASCII (`0..9`, `a..f`).
def print-hex-u4  dup 9 gt 39 and add '0 add emit end

# Print the assembled Stage 1 u4 stream starting at `image-base` as a single hex line.
def print-hex-image
    image-base@ begin dup here@ lt while
        dup getu4 print-hex-u4
        1 add
    repeat
    drop 10 emit
end

# --- Stage 1 bootstrap program -----------------------------------------------

label main-loop        label non-whitespace   label push-digit
label drop-and-exit
label read-symbol      label read-symbol-slot label hash-symbol-slot label word-hash-loop    label lookup-symbol    label lookup-primitive
label prefix-base      label just-exit
label prefix-define    label prefix-constant  label prefix-execute    label prefix-call      label prefix-comment
label prefix-emit      label emit-hex-loop    label emit-hex-u4       label compile-u4

# Read the 16 VM primitive names in opcode order 0..15 (no comments on this line) and solve MPH.
16 read-names exit lit zbranch exec dup drop swap tor fromr get put add nand shr lt sys
find-hash-seed const opcode-seed
opcode-seed pack-opcode-table const opcode-table

# Read the 15 Stage 2 bootstrap symbol names (no comments on this line) and solve MPH.
15 read-names subtract equal over emitu literal if then begin repeat token hash lookup register decimal scratch
find-hash-seed const symbol-seed

# Bind the 6 Stage 1 prefixes into their collision-free `char & 7` slots:
#   '@'(64)->0, '!'(33)->1, ':'(58)->2, '#'(35)->3, ','(44)->4, '='(61)->5; 6,7 -> just-exit.
just-exit reset-prefix-table
prefix-constant '@ on-prefix
prefix-execute  '! on-prefix
prefix-call     ': on-prefix
prefix-comment  '# on-prefix
prefix-emit     ', on-prefix
prefix-define   '= on-prefix

def check-size cursor 513 lt zeq if -1 sys then end

here@ image-base!
0 fixup-count!

# Initialize `here` to Stage 2 start (864, right after header + 16-u64 symbol-table).
    stage2-addr emitlit put-here,

# Main reader loop: dispatch printable (>= '!'), skip whitespace (0..32), halt on EOF (-1).
main-loop mark
    read-byte,
    dup, 1 emitlit add, drop-and-exit jump-if-zero,
    dup, '! non-whitespace jump-if-at-least,
    drop, main-loop jump,

# Push `main-loop` as return-stack trampoline; >= 'a' -> symbol, '0'..'9' -> digit, else -> prefix.
non-whitespace mark
    main-loop push-label, to-return,
    dup, 'a lookup-symbol jump-if-at-least,
    dup, '0 neg emitlit add, 9 emitlit swap, less-than, push-digit jump-if-zero,
    # Dispatch 1-char prefix via 14-u4 prefix table indexed by (c & 7).
    # Shift count ((c & 7) * 8) = (c << 3) & 63 (masked automatically by `shr`).
    shift-left-1, shift-left-2,
    emit-prefix-table, swap, shift-right,
    127 mask,
    prefix-base push-label, add,
    to-return, exit,

push-digit mark
    '0 neg emitlit add, exit,

# ( -- value ) / ( first-char -- value ) Read/lookup Stage 2 symbol from the 16-u64 table.
read-symbol mark
    read-byte,
lookup-symbol mark
    hash-symbol-slot call,
    0 get,
    exit,

# ( -- slot ) / ( first-char -- slot ) Map Stage 2 symbol to `symtab-addr + (h & 15) * 16`.
read-symbol-slot mark
    read-byte,
hash-symbol-slot mark
    symbol-seed emitlit swap,
    word-hash-loop call,
    15 mask, shift-left-4,
    symtab-addr emitlit add,
    exit,

# ( seed first-char -- hash ) Shared hash loop for Stage 2 symbols and VM primitives.
word-hash-loop mark
    to-return,
    dup, shift-left-2,
    swap, 2 emitlit shift-right,
    add, from-return, add,
    read-byte,
    dup, 'a word-hash-loop jump-if-at-least,
drop-and-exit mark
    drop, exit,

# Prefix handlers sit within `prefix-base..prefix-base+127` so every offset fits in 7 bits.
# `just-exit` (slot 7) sits at offset 0 so the 14-u4 prefix literal stays non-negative.
prefix-base mark
just-exit mark
    exit,

# `!name` ( -- ) Immediately execute the resolved symbol XT via return stack.
prefix-execute mark
    read-symbol call, to-return, exit,

# `=name` ( -- ) Define symbol at current `here`; falls through into `prefix-constant`.
prefix-define mark
    get-here,
# `@name` ( val -- ) Bind TOS value into symbol table slot for `name`.
prefix-constant mark
    read-symbol-slot call, 0 put, exit,

# `#` prefix: consume raw bytes until newline ('\n' = 10) or EOF (-1).
prefix-comment mark
    read-byte,
    dup, 10 drop-and-exit jump-if-equal,
    1 emitlit add, just-exit jump-if-zero,
    prefix-comment jump,

# `:name` ( -- ) Compile call to symbol: emit 16-bit XT literal (`1 4 xxxx`) + `exec` (`3`).
prefix-call mark
    read-symbol call,
    0x140000 emitlit add,
    get-here, dup, 6 emitlit add, put-here,
    6 put,
    3 emitlit compile-u4 jump,

# `,name` / `,hex` ( -- ) Emit VM primitive u4 or stream lowercase hex u4s (starting with 0..9).
prefix-emit mark
    read-byte,
    dup, 'a lookup-primitive jump-if-at-least,
emit-hex-loop mark
    '0 neg emitlit add,
    dup, 9 emitlit swap, less-than, emit-hex-u4 jump-if-zero,
    -39 emitlit add,
    dup, 16 emitlit less-than, drop-and-exit jump-if-zero,
emit-hex-u4 mark
    compile-u4 call,
    read-byte,
    emit-hex-loop jump,

# ( first-char -- ) Hash VM primitive with `opcode-seed`, decode from `opcode-table`, fall into `compile-u4`.
lookup-primitive mark
    opcode-seed emitlit swap,
    word-hash-loop call,
    shift-left-2,
    opcode-table emitlit swap, shift-right,
    15 mask,
compile-u4 mark
    get-here, dup, 1 emitlit add, put-here,
    1 put, exit,

# Verify Stage 1 fits inside the 512-u4 bootloader zone (u4 0..511).
check-size

# Resolve fixups, pack the prefix table, emit Stage 1 hex, and roll back via `-stage1`.
resolve-labels
prefix-base@ resolve-prefix-table
print-hex-image
-stage1
