# stage1.4th - Pure-Forth generator for line 1 (the 371-byte hex bootstrap) of 1st.4th
# Targets the 28-op VM with bit-7 1-byte width flag (get=12, get1=140, put=13, put1=141).
# Suffixes: '/' bit-7; ',' 1B; '\'' push/lit (n', op'/op/', 'c); ':' call;
#           '>' branch; '?' zbranch; '=' label (here); '@' const; '['/'\'/']' if/else/then;
#           '#' line comment. Uses 4096-slot symbol table (mem[65536..81916]) and
#           shares the 64-byte VM op table (tbl) for 1-char dispatch via (ch*3+15)&63.
# Usage: ./vm repl.rom < stage1.4th

32768 arena

32    const. org        # load address in mem[] for the hex bootstrap
49152 const. buf        # scratch buffer where target bytes are assembled
65536 const. pc         # current virtual address (starts at org)
65540 const. loop       # main loop address (after initial key)
65544 const. tbl        # forward patch slot for tbl in isaz
65548 const. tbl_s      # forward patch slot for tbl in L_suf
65552 const. start      # L_start address (forward-patched from org, then reused)
65556 const. e1         # H_e1 (','): emit 1 byte at here and advance by 1
65560 const. e4         # H_e4: emit 4-byte cell at here and advance by 4
65564 const. op4        # H_op4: emit 1-byte op then 4-byte val
65568 const. hlit       # H_lit ('\''): emit push (<=95) or lit+u32
65572 const. hcall      # H_call (':'): emit call + u32
65576 const. hbr        # H_br ('>'): emit branch + u32
65580 const. hzbr       # H_zbr ('?'): emit zbranch + u32
65584 const. hif        # H_if ('['): emit zbranch, push patch slot
65588 const. hthen      # H_then (']'): patch slot on stack with here
65592 const. helse      # H_else ('\\'): emit branch, push new slot, patch old slot
65596 const. hcmt       # H_cmt ('#'): skip line comment until '\n' or EOF
65600 const. hbit7      # H_bit7 ('/'): set bit 7 on VM op, read key, jump L_suf
65604 const. hdef       # H_def ('='): store here at sym_addr (mem[24])
65608 const. hcon       # H_con ('@'): store TOS at sym_addr (mem[24])
65612 const. suf        # L_suf address (for H_bit7 backward jump)
65616 const. fix_s1     # forward patch slot in isaz sym -> L_suf
65620 const. fix_nop    # forward lit patch slot for H_nop in L_suf
65624 const. tbase      # pc base of shared 64-byte tbl during assembly
65628 const. fix_ch     # forward call patch slot for prefix '\'' -> hlit
65632 const. hfwd       # shared tail of hif ('[') and helse ('\\')
65636 const. hnop       # H_nop (exit.) base for branchless L_suf dispatch
65640 const. fix_lit    # forward branch patch slot from hlit -> op4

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
def. until  3 emit1. emit4. .end
def. call   28 emit1. emit4. .end

# Target 28-op VM opcodes (bit 7 = 1-byte mode on get/put)
def. exit  0 emit1. .end   def. exec  4 emit1. .end   def. dup   6 emit1. .end
def. drop  7 emit1. .end   def. swap  8 emit1. .end   def. over  9 emit1. .end
def. tor  10 emit1. .end   def. fromr 11 emit1. .end  def. get  12 emit1. .end   def. put  13 emit1. .end
def. getb 140 emit1. .end  def. putb 141 emit1. .end
def. add  14 emit1. .end   def. sub  15 emit1. .end   def. mul  16 emit1. .end
def. and  18 emit1. .end   def. or   19 emit1. .end   def. xor  20 emit1. .end   def. shl  21 emit1. .end
def. shr  22 emit1. .end   def. eq   23 emit1. .end   def. lt   24 emit1. .end
def. key  25 emit1. .end

# Inline helpers: lowercase a-z (95 < c) and digit 0-9 (((c ^ '0') >> 1) < 5)
def. isaz
    dup. 95 push. swap. lt.
.end

def. isdig
    dup. '0 push. xor. 1 push. shr. 5 push. lt.
.end

# Hash word ( addr len -- slot ), build 64-byte VM op table and 32-byte 1-char table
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
    pc.@@ tbl_s.@@ slot.!!
    pc.@@ tbase.!!
    0 begin dup 64 lt while 255 emit1. 1 add repeat drop
    0 begin dup 28 lt while
        word hslot. tbase.@@ add slot.
        over swap !
        1 add
    repeat
    drop
.end

def. setch   # ( handler_addr ch -- )
    3 mul 15 add 63 and tbase.@@ add slot.
    swap hnop.@@ sub swap !
.end

def. fillchars
    hlit.@@ '' setch.
    e1.@@ ', setch.
    hbit7.@@ '/ setch.
    hcall.@@ ': setch.
    hdef.@@ '= setch.
    hbr.@@ '> setch.
    hzbr.@@ '? setch.
    hcon.@@ '@ setch.
    hcmt.@@ '# setch.
    hif.@@ '[ setch.
    helse.@@ '\ setch.
    hthen.@@ '] setch.
.end

def. hexnib dup 9 gt 39 and add '0 add emit .end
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
# Emit Stage 1 bytecode at origin 32 (main loop + tbl first, handlers 257..511)
# =========================================================================
org. pc.!!

# L_start
pc.@@ start.!!
key.
pc.@@ loop.!!                           # L_loop
dup. 0 push. lt. if. drop. exit. then.

# Lowercase a-z word -> symbol table (mem[65536..81916]) or 64-byte VM op table
isaz. if.
    64 push. swap.
    begin.
        swap. 11 push. mul. add.
        key. isaz.
    while. repeat.
    28 push. put.
    dup.
    1 emit1. 16380 emit4. and.
    1 emit1. 65536 emit4. add.
    dup. 24 push. put.
    get.
    swap. 2 push. shr. 63 push. and.
    1 emit1. pc.@@ tbl.!! 0 emit4.
    add. getb.
    over. 0 push. eq. dup. tor.
    and. or.
    28 push. get.
    dup. 33 push. lt. fromr. and.
    3 emit1. pc.@@ fix_s1.!! 0 emit4.
    drop. exec. start.@@ again.
then.

# '\'' prefix -> read next char and emit its ASCII code as literal
dup. '' push. eq. if.
    drop. key. 28 emit1. pc.@@ fix_ch.!! 0 emit4. start.@@ again.
then.

# Digit 0-9 -> decimal number, falling straight through into L_suf
isdig. if.
    0 push. swap.
    begin.
        '0 push. sub. swap. 10 push. mul. add.
        key. isdig.
    while. repeat.
then.

# L_suf: branchless 1-char suffix/command dispatch via shared 64-byte tbl
pc.@@ suf.!!
fix_s1.@@ then.
dup. 32 push. swap. lt.
swap. 3 push. mul. 15 push. add. 63 push. and.
1 emit1. pc.@@ tbl_s.!! 0 emit4.
add. getb.
and.
1 emit1. pc.@@ fix_nop.!! 0 emit4.
add. exec. start.@@ again.

buildtable.
exit lit branch zbranch exec bye dup drop swap over tor fromr get put add sub mul divmod and or xor shl shr eq lt key emit depth

# H_nop (base for L_suf): 1-byte exit for whitespace (offset 0)
pc.@@ hnop.!!
fix_nop.@@ then.
exit.

# H_lit ('\''): falls straight through into H_e1 for <= 95
pc.@@ hlit.!!
fix_ch.@@ then.
dup. 95 push. swap. lt. if. 1 push. 2 emit1. pc.@@ fix_lit.!! 0 emit4. then.
32 push. add.

# H_e1 (','): ( val -- ) emit 1 byte at mem[8] and advance by 1
pc.@@ e1.!!
8 push. get. putb.
8 push. get. 1 push. add. 8 push. put.
exit.

# H_zbr ('?'): falls through into H_op4 -> H_e4
pc.@@ hzbr.!!   3 push.
pc.@@ op4.!!
fix_lit.@@ then.
e1.@@ call.
pc.@@ e4.!!
8 push. get. put.
8 push. get. 4 push. add. 8 push. put.
exit.

# H_call (':'), H_br ('>')
pc.@@ hcall.!!  28 push. op4.@@ again.
pc.@@ hbr.!!    2 push. op4.@@ again.

# H_if ('[') -> H_fwd; H_else ('\\') -> H_then (']')
pc.@@ hif.!!    3 push.
pc.@@ hfwd.!!   e1.@@ call. 8 push. get. 0 push. e4.@@ again.
pc.@@ helse.!!  2 push. hfwd.@@ call. swap.
pc.@@ hthen.!!  8 push. get. swap. put. exit.

# H_cmt ('#'): skip line comment until '\n' (10) or EOF (<0)
pc.@@ hcmt.!!
begin. key. dup. 10 push. eq. swap. 0 push. lt. or. until. exit.

# H_bit7 ('/'): pop exec return addr, set bit 7 on VM op, read key, jump L_suf
pc.@@ hbit7.!!
fromr. drop. 64 push. dup. add. add. key. suf.@@ again.

# H_def ('='), H_con ('@'): store here or TOS into sym_addr saved in mem[24]
pc.@@ hdef.!!   drop. 8 push. get. 24 push. get. put. exit.
pc.@@ hcon.!!   drop. 24 push. get. put. exit.

fillchars.

dumphex.
