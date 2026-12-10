# stage1.4th - Pure-Forth assembler for line 1 of 1st.4th (501-nibble Stage 1)
# Assembles the 16-op 64-bit nibble-stream Stage 1 bootstrap at origin = 128.
# Uses two 1-seed minimal perfect hashes (h & 15):
#   - 16 VM primitives packed into a 1-cell `opcode-table`
#   - 16 Stage 2 bootstrap symbols stored in a 16-cell `symbol-table` at initial `here`
#   - 7 single-character prefixes packed into a 14-nibble `prefix-table` (c & 7)
# Usage: ./vm repl.rom < stage1.4th

# Roll back all assembler definitions and scratch buffers once hex is emitted,
# leaving the host dictionary and heap untouched.
marker -stage1

# --- Assembler constants, buffers, and state ---------------------------------

128  const origin               # Nibble origin (cell 8, right after the 8-cell VM header)
16   const bucket-count         # Number of MPH buckets (4-bit index: 0..15)
8    const prefix-slots         # Prefix dispatch table slots (indexed by char & 7)
14   const prefix-nibbles       # Width of packed 56-bit prefix offset table in nibbles
2    const here-cell            # VM header slot holding `here`

1024 allot const image          # Assembled nibble buffer (1 nibble/cell; up to 1024 nibbles)
256  allot const fixup-sites    # Target nibble address of each 3-nibble forward reference
256  allot const fixup-labels   # Label variable pointer for each forward reference
256  allot const name-chars     # Packed ASCII characters of the current 16-name set
16   allot const name-starts    # Start cell address in name-chars for name i
16   allot const name-lengths   # Character length of name i
16   allot const seen-buckets   # Scratch table for MPH collision detection
8    allot const prefix-handlers # Maps prefix slot (char & 7) -> handler label variable

var cursor                      # Current target nibble address (starts at origin)
var fixup-count                 # Number of recorded forward label fixups
var prefix-table-site           # Target nibble address of the 14-nibble prefix literal

# --- Image buffer and nibble emission ----------------------------------------

# ( addr -- cell ) Map a target nibble address to its cell in `image`.
def image-cell   origin sub image add end

# ( nibble -- ) Emit one 4-bit nibble at `cursor` and advance `cursor`.
def emit-nibble  15 and cursor@ image-cell !  cursor@ 1 add cursor! end

# ( count -- ) Emit `count` zero nibbles at `cursor`.
def emit-zeros   begin dup while 0 emit-nibble 1 sub repeat drop end

# ( value bits -- ) Emit `bits / 4` nibbles of `value` MSB-first at `cursor`.
def emit-nibbles
    begin dup while
        4 sub
        over over shr emit-nibble
    repeat
    drop drop
end

# ( value bits addr -- ) Write `bits / 4` nibbles of `value` MSB-first into `image` at `addr`.
def write-nibbles
    tor
    begin dup while
        4 sub
        over over shr 15 and rget image-cell !
        fromr 1 add tor
    repeat
    fromr drop drop drop
end

# ( value bits -- flag ) Return -1 if `value` fits in signed `bits`-bit two's complement.
def fits-signed?
    1 swap 1 sub shl
    dup rot add
    swap 1 shl ult
end

# ( value -- bits ) Minimum 4-bit-aligned signed width (4..64) needed to encode `value`.
def signed-width
    4 begin
        dup 64 lt if over over fits-signed? zeq else 0 then
    while
        4 add
    repeat
    swap drop
end

# ( value -- ) Emit minimal signed variable-width VM `lit` instruction (`1`, width-1, nibbles).
def literal,
    1 emit-nibble
    dup signed-width
    dup 2 shr 1 sub emit-nibble
    emit-nibbles
end

# --- Labels, fixups, and target VM instruction DSL ---------------------------

# ( -- ) Allocate a target label variable (`label <name>`).
def label           var end

# ( label -- ) Bind a label variable to the current `cursor`.
def mark            cursor@ swap ! end

# ( label -- ) Emit a fixed 5-nibble 12-bit `lit` (`1 2 xxx`) and record a fixup.
# Fixed 3 nibbles cover addresses 0..2047 so branch sizes stay fixed before resolution.
def push-label,
    1 emit-nibble 2 emit-nibble
    fixup-count@ fixup-labels add !
    cursor@ fixup-count@ fixup-sites add !
    fixup-count@ 1 add fixup-count!
    3 emit-zeros
end

# ( label -- ) Emit conditional branch (`zbranch` = 2) or subroutine call (`exec` = 3).
def jump-if-zero,   push-label, 2 emit-nibble end
def call,           push-label, 3 emit-nibble end

# Target VM primitive opcode emitters (trailing comma marks target emission).
def exit,           0  emit-nibble end
def dup,            4  emit-nibble end
def drop,           5  emit-nibble end
def swap,           6  emit-nibble end
def to-return,      7  emit-nibble end
def from-return,    8  emit-nibble end
def get,            9  emit-nibble end
def put,            10 emit-nibble end
def add,            11 emit-nibble end
def nand,           12 emit-nibble end
def shift-right,    13 emit-nibble end
def less-than,      14 emit-nibble end
def syscall,        15 emit-nibble end

# Zero-cost target macros expanding to minimal 4-bit opcode sequences.
# Unconditional `jump,` uses `tor exit` (saves a literal vs `0 lit target zbranch`).
def jump,              push-label, to-return, exit, end
def jump-if-at-least,  swap literal, less-than, jump-if-zero, end
def jump-if-equal,     swap neg literal, add, jump-if-zero, end
def bitwise-not,       dup, nand, end
def bitwise-and,       nand, bitwise-not, end
def mask,              literal, bitwise-and, end
def nip,               swap, drop, end
def shift-left-1,      dup, add, end
def shift-left-2,      shift-left-1, shift-left-1, end
def shift-left-3,      shift-left-2, shift-left-1, end
def times-10,          dup, shift-left-2, add, shift-left-1, end
def read-byte,         1 literal, syscall, end
def get-here,          here-cell literal, get, end
def put-here,          here-cell literal, put, end

# ( index -- ) Patch recorded 3-nibble forward/backward reference `index` with its target PC.
def patch-fixup
    dup fixup-labels add @ @
    12
    rot fixup-sites add @
    write-nibbles
end

# Backpatch every recorded label reference in `image`.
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
        over over prefix-handlers add !
        1 add
    repeat
    drop drop
end

# ( label char -- ) Register a prefix handler label into slot `(char & 7)`.
def on-prefix  7 and prefix-handlers add ! end

# ( -- ) Emit a 56-bit signed `lit` (`1 13` + 14 placeholder nibbles) for the prefix table.
# Slot 7 (`'`) sits at offset 0 (`prefix-base`), so byte 7 sign-extends from bit 55 (0) to 0x00.
def emit-prefix-table,
    1 emit-nibble 13 emit-nibble
    cursor@ prefix-table-site!
    prefix-nibbles emit-zeros
end

# ( base -- ) Pack prefix handler offsets (< 128 nibbles from `base`) into `prefix-table-site`.
def resolve-prefix-table
    7 prefix-handlers add @ @ over eq zeq if -1 sys then
    tor 0
    0 begin dup 7 lt while
        dup prefix-handlers add @ @ rget sub
        dup 128 ult zeq if -1 sys then
        over 3 shl shl
        rot or swap
        1 add
    repeat
    drop fromr drop
    prefix-nibbles 4 mul prefix-table-site@ write-nibbles
end

# --- Minimal perfect hash generator ------------------------------------------

# ( src len dst -- dst' ) Copy `len` cells from `src` to `dst`, returning updated `dst`.
def copy-cells
    tor
    begin dup while
        over @ rget !
        fromr 1 add tor
        swap 1 add swap 1 sub
    repeat
    drop drop fromr
end

# ( dst index -- dst' ) Read one name into `name-chars` at `dst` and record its span.
def read-name
    tor
    dup rget name-starts add !
    word
    dup fromr name-lengths add !
    rot copy-cells
end

# Read the next 16 whitespace-delimited names into `name-chars` for MPH search.
def read-names
    name-chars
    0 begin dup bucket-count lt while
        swap over read-name swap
        1 add
    repeat
    drop drop
end

# ( hash char -- hash' ) Mix one ASCII byte: `(h << 2) + (h >> 2) + c`.
# Uses only shifts and adds so Stage 1's tiny nibble VM can run the exact same loop.
def mix-char
    swap dup 2 shl swap 2 shr add add
end

# ( addr len seed -- hash ) Hash a token string starting from `seed`.
def hash-token
    tor
    begin dup while
        over @ fromr swap mix-char tor
        swap 1 add swap 1 sub
    repeat
    drop drop fromr
end

# ( index seed -- bucket ) Compute 4-bit MPH bucket `(hash & 15)` for name `index`.
def name-bucket
    over name-starts add @
    rot  name-lengths add @
    rot  hash-token
    15 and
end

# ( seed -- ok ) Return -1 if `seed` maps all 16 names to distinct 4-bit buckets.
def seed-unique?
    tor
    0 begin dup bucket-count lt while
        dup rget name-bucket seen-buckets add
        dup @ rget eq if drop drop fromr drop 0 exit then
        rget swap !
        1 add
    repeat
    drop fromr drop -1
end

# ( -- seed ) Find smallest non-negative minimal perfect hash seed (aborts after 4M tries).
def find-hash-seed
    0 begin dup bucket-count lt while -1 over seen-buckets add ! 1 add repeat drop
    0 begin dup seed-unique? zeq while
        1 add
        dup 4194304 lt zeq if -1 sys then
    repeat
end

# ( seed -- table ) Pack opcode `i` (0..15) into nibble `name-bucket(i, seed)` of one cell.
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

# ( nibble -- ) Print `0..15` as lowercase hex ASCII (`0..9`, `a..f`).
def print-hex-nibble  dup 9 gt 39 and add '0 add emit end

# Print the assembled Stage 1 nibble stream in `image` as a single hex line.
def print-hex-image
    origin begin dup cursor@ lt while
        dup image-cell @ print-hex-nibble
        1 add
    repeat
    drop 10 emit
end

# --- Stage 1 bootstrap program -----------------------------------------------

label main-loop        label non-whitespace   label dispatch-prefix
label read-primitive   label read-atom        label parse-number      label number-loop      label drop-and-exit
label read-symbol-slot label hash-symbol-slot label word-hash-loop    label lookup-symbol    label lookup-primitive
label prefix-base      label prefix-literal   label compile-literal   label literal-loop     label just-exit
label prefix-define    label prefix-constant  label prefix-execute    label prefix-call      label prefix-comment
label prefix-emit      label compile-nibble   label shift-loop        label shift-done
label symbol-table     label stage2-origin

# Read the 16 VM primitive names in opcode order 0..15 (no comments on this line) and solve MPH.
read-names exit lit zbranch exec dup drop swap tor fromr get put add nand shr lt sys
find-hash-seed const opcode-seed
opcode-seed pack-opcode-table const opcode-table

# Read the 16 Stage 2 bootstrap symbol names (no comments on this line) and solve MPH.
read-names subtract equal putnibble emitnibble patch literal if then begin repeat token hash lookup register decimal scratch
find-hash-seed const symbol-seed

# Bind the 7 Stage 1 prefixes into their collision-free `(char & 7)` slots:
#   '@'(64)->0, '!'(33)->1, ':'(58)->2, '#'(35)->3, ','(44)->4, '='(61)->5, '\''(39)->7.
just-exit reset-prefix-table
prefix-constant '@ on-prefix
prefix-execute  '! on-prefix
prefix-call     ': on-prefix
prefix-comment  '# on-prefix
prefix-emit     ', on-prefix
prefix-define   '= on-prefix
prefix-literal  '' on-prefix

origin cursor!
0 fixup-count!

# Reserve 16 zero-initialized cells right after Stage 1 for the MPH symbol table.
    stage2-origin push-label, put-here,

# Main reader loop: dispatch printable (>= 33), skip whitespace (0..32), halt on EOF (< 0).
main-loop mark
    read-byte,
    dup, '! non-whitespace jump-if-at-least,
    0 main-loop jump-if-at-least,
    exit,

# Push `main-loop` as a return-stack trampoline so every handler returns via bare `exit,`.
# Partition ASCII classes: >= 97 word; 58..96 prefix; 48..57 digit; 33..47 prefix.
non-whitespace mark
    main-loop push-label, to-return,
    dup, 'a lookup-symbol jump-if-at-least,
    dup, ': dispatch-prefix jump-if-at-least,
    dup, '0 parse-number jump-if-at-least,

# Dispatch 1-char prefix via 14-nibble prefix table: VM `shr` masks shift count by `& 63`,
# so `c * 8` selects byte `(c & 7)` without masking `c` first.
dispatch-prefix mark
    shift-left-3,
    emit-prefix-table, swap, shift-right,
    127 mask,
    prefix-base push-label, add,
    to-return, exit,

# ( -- value ) Read a VM primitive name or decimal nibble for `,`.
read-primitive mark
    read-byte,
    dup, 'a lookup-primitive jump-if-at-least,
    parse-number jump,

# ( -- value ) Read one atom (Stage 2 symbol or decimal number) following a prefix.
read-atom mark
    read-byte,
    dup, 'a lookup-symbol jump-if-at-least,

# ( first-digit -- n ) Parse unsigned decimal literal until non-digit (< '0').
parse-number mark
    0 literal, swap,
number-loop mark
    '0 neg literal, add, swap,
    times-10, add,
    read-byte,
    dup, '0 number-loop jump-if-at-least,
drop-and-exit mark
    drop, exit,

# ( -- slot ) / ( first-char -- slot ) Map Stage 2 symbol to `symbol-table + (h & 15)`.
read-symbol-slot mark
    read-byte,
hash-symbol-slot mark
    symbol-seed literal, swap,
    word-hash-loop call,
    15 mask,
    symbol-table push-label, add,
    exit,

# ( seed first-char -- hash ) Shared hash loop for both Stage 2 symbols and VM primitives.
word-hash-loop mark
    to-return,
    dup, shift-left-2,
    swap, 2 literal, shift-right,
    add, from-return, add,
    read-byte,
    dup, 'a word-hash-loop jump-if-at-least,
    drop,
    exit,

# ( first-char -- value ) Fetch Stage 2 symbol from the 16-cell table.
lookup-symbol mark
    hash-symbol-slot call,
    get,
    exit,

# ( first-char -- opcode ) Hash VM primitive with `opcode-seed` and decode from `opcode-table`.
lookup-primitive mark
    opcode-seed literal, swap,
    word-hash-loop call,
    shift-left-2,
    opcode-table literal, swap, shift-right,
    15 mask,
    exit,

# Prefix handlers sit within `prefix-base..prefix-base+127` so every offset fits in 7 bits.
# `'` (slot 7) is placed at offset 0 so the 14-nibble prefix literal stays non-negative.
prefix-base mark
# `'atom` ( -- ) Compile a 6-nibble signed literal (`1 5` + 24-bit payload) at `here`.
# Adds `0x15000000` so the `1 5` header is emitted inside the same 28..0 nibble shift loop.
prefix-literal mark
    read-atom call,
compile-literal mark
    0x15000000 literal, add,
    28 literal,
literal-loop mark
    to-return, dup, from-return, dup, to-return, shift-right,
    compile-nibble call,
    from-return, -4 literal, add,
    dup, 0 literal-loop jump-if-at-least,
    drop, drop,
just-exit mark
    exit,

# `=name` ( -- ) Define symbol at current `here`; falls through into `prefix-constant`.
prefix-define mark
    get-here,
# `@name` ( val -- ) Bind TOS value into symbol table slot for `name`.
prefix-constant mark
    read-symbol-slot call, put, exit,

# `!atom` ( -- ) Immediately execute the resolved XT via return stack.
prefix-execute mark
    read-atom call, to-return, exit,

# `:atom` ( -- ) Compile call to atom: emit 6-nibble literal of XT, then tail-emit `exec` (3).
prefix-call mark
    prefix-literal call, 3 literal, compile-nibble jump,

# `#` prefix: consume characters until newline ('\n' = 10) or EOF (< 0).
prefix-comment mark
    read-byte,
    dup, 10 drop-and-exit jump-if-equal,
    0 prefix-comment jump-if-at-least,
    exit,

# `,atom` ( -- ) Emit raw 4-bit nibble at `here` and increment `here`.
# Computes big-endian bit shift `(15 - (here & 15)) * 4` via `(~here) & 15`.
prefix-emit mark
    read-primitive call,
compile-nibble mark
    15 mask,
    get-here, dup, 1 literal, add, put-here,
    dup, 4 literal, shift-right, to-return,
    bitwise-not, 15 mask, shift-left-2,
shift-loop mark
    dup, shift-done jump-if-zero,
    swap, shift-left-1, swap,
    -1 literal, add, shift-loop jump,
shift-done mark
    drop,
    from-return, dup, to-return, get, add,
    from-return, put, exit,

# Place the 16-cell symbol table immediately after Stage 1 (cell-aligned) and start Stage 2 after it.
def place-symbol-table
    cursor@ 15 add 4 shr dup symbol-table!
    bucket-count add 4 shl dup stage2-origin!
    2048 ult zeq if -1 sys then
end
place-symbol-table

# Resolve fixups, pack the prefix table, emit Stage 1 hex, and roll back via `-stage1`.
resolve-labels
prefix-base@ resolve-prefix-table
print-hex-image
-stage1
