# stage1.4th - Pure-Forth generator for line 1 (the 258-byte hex bootstrap) of 1st.4th
# Targets the 28-op VM with bit-7 1-byte width flag (get=12, get1=140, put=13, put1=141).
# Everything defined with def. ... .end / const. lives in the 32768 target arena,
# leaving the main heap (here) and main dictionary completely untouched.
# Usage: ./vm repl.rom < stage1.4th

32768 arena

32    const. org        # load address in mem[] for the hex bootstrap
49152 const. buf        # scratch buffer where target bytes are assembled
65536 const. pc         # current virtual address (starts at org)
65540 const. fix        # forward-branch patch slot for L_comma
65544 const. loop       # main loop address (33)
65548 const. tbl        # forward patch slot for the 64-byte hash table address

def. slot   org. sub buf. add .end
def. emit1  pc.@@ slot.!   pc.@@ 1 add pc.!! .end
def. emit4  pc.@@ slot.!!  pc.@@ 4 add pc.!! .end
def. push   32 add emit1. .end

# Target control flow
def. if     3 emit1. pc.@@ 0 emit4. .end
def. then   pc.@@ swap slot.!! .end
def. begin  pc.@@ .end
def. again  2 emit1. emit4. .end
def. while  3 emit1. pc.@@ 0 emit4. .end
def. repeat 2 emit1. swap emit4. then. .end

# Target 28-op VM opcodes (bit 7 = 1-byte mode on get/put)
def. exit 0 emit1. .end   def. exec 4 emit1. .end   def. dup  6 emit1. .end
def. drop 7 emit1. .end   def. swap 8 emit1. .end   def. over 9 emit1. .end
def. get 12 emit1. .end   def. put 13 emit1. .end
def. getb 140 emit1. .end def. putb 141 emit1. .end
def. add 14 emit1. .end   def. sub 15 emit1. .end   def. mul 16 emit1. .end
def. and 18 emit1. .end   def. shl 21 emit1. .end   def. shr 22 emit1. .end
def. eq  23 emit1. .end   def. lt  24 emit1. .end   def. key 25 emit1. .end

# Inline helpers: lowercase a-z (96 < c < 123) and digit 0-9 (47 < c < 58)
def. isaz
    dup. 48 push. 1 push. shl. swap. lt.
    over. 62 push. 61 push. add. lt.
    and.
.end

def. isdig
    dup. 47 push. swap. lt.
    over. 58 push. lt.
    and.
.end

# Hash word ( addr len -- slot ), build 64-byte perfect hash table, dump hex
def. hslot
    64 swap
    begin dup while
        1 sub tor
        over@ swap 11 mul add
        swap 1 add swap
        fromr
    repeat
    drop swap drop 2 shr 63 and
.end

def. buildtable
    pc.@@ tbl.@@ slot.!!
    pc.@@ tor
    0 begin dup 64 lt while 255 emit1. 1 add repeat drop
    0 begin dup 28 lt while
        word hslot. fromr dup tor add slot.
        over swap !
        1 add
    repeat
    drop fromr drop
.end

def. hexnib dup 10 lt if 48 add else 87 add then emit .end
def. dumphex
    org.
    begin dup pc.@@ lt while
        dup slot.@
        dup 4 shr hexnib.
        15 and hexnib.
        1 add
    repeat
    drop 10 emit
.end

# =========================================================================
# Emit Stage 1 bytecode at origin 32
# =========================================================================
org. pc.!!

key.
pc.@@ loop.!!                           # L_loop (33)
dup. 0 push. lt. if. drop. exit. then.

# Lowercase a-z word -> hash -> table lookup -> exec or comma-emit
isaz. if.
    64 push. swap.
    begin.                              # L_hash (62)
        swap. 11 push. mul. add.
        key. isaz.
    while. repeat.
    28 push. put.
    2 push. shr. 63 push. and.
    1 emit1. pc.@@ tbl.!! 0 emit4.      # lit <table_addr> (backpatched in buildtable)
    add. getb.
    28 push. get.
    dup. 44 push. eq. if.
        2 emit1. pc.@@ fix.!! 0 emit4.  # forward branch -> L_comma
    then.
    28 push. put.
    exec.
    28 push. get.
    loop.@@ again.
then.

# Digit 0-9 -> decimal number -> push or comma-emit
isdig. if.
    0 push. swap.
    begin.                              # L_dig (142)
        48 push. sub. swap. 10 push. mul. add.
        key. isdig.
    while. repeat.
    dup. 44 push. eq. 3 emit1. loop.@@ emit4.  # zbranch L_loop (leave n on stack)

    # L_comma (175): patch forward branch from alpha ',' case
    fix.@@ then.
    drop.
    key. dup. 44 push. eq. if.
        # ',,' -> emit 4-byte cell at mem[8]
        drop.
        8 push. get. put.
        8 push. get. 4 push. add. 8 push. put.
        key.
        loop.@@ again.
    then.
    # ',' -> emit 1 byte at mem[8]
    28 push. put.
    8 push. get. putb.
    8 push. get. 1 push. add. 8 push. put.
    28 push. get.
    loop.@@ again.
then.

# Skip any other char
drop. key.
loop.@@ again.

buildtable.
exit lit branch zbranch exec bye dup drop swap over tor fromr get put add sub mul divmod and or xor shl shr eq lt key emit depth

dumphex.
