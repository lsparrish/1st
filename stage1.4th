# stage1.4th - Pure-Forth generator for line 1 of 1st.4th (509-nibble Stage 1)
# Assembles the 16-op 64-bit nibble-stream Stage 1 bootstrap at org = 128.
# Usage: ./vm repl.rom < stage1.4th

4096 arena

128   const. org
16384 const. buf
19456 const. fixpc
20480 const. fixlbl
24576 const. vp
24577 vp.!!
25600 const. opbuf
26000 const. opptr
26016 const. oplen
26032 const. opseen

def. var
    vp.@@ dup 1 add vp.!!
    word hash align here@@ 64 add latest@@ 0 mkentry
    emitlit 0,
.end

var. pc
var. fcnt

def. emitnib  15 and pc.@@ org. sub buf. add !!  pc.@@ 1 add pc.!! .end
def. op       emitnib. .end

def. lit
    1 emitnib.
    1 begin dup 16 lt while
        dup 4 mul tor
        over 1 rget 1 sub shl add rget shr zeq
        if
            1 sub emitnib.
            fromr 4 sub
            begin dup 0 ge while
                tor dup rget shr emitnib. fromr 4 sub
            repeat
            drop drop exit
        then
        fromr drop 1 add
    repeat
    drop 15 emitnib.
    60 begin dup 0 ge while
        tor dup rget shr emitnib. fromr 4 sub
    repeat
    drop drop
.end

def. litref
    1 emitnib. 2 emitnib.
    fcnt.@@ fixlbl. add !!
    pc.@@ fcnt.@@ fixpc. add !!
    fcnt.@@ 1 add fcnt.!!
    0 emitnib. 0 emitnib. 0 emitnib.
.end

def. zbr     litref. 2 op. .end
def. call    litref. 3 op. .end
def. L       pc.@@ swap !! .end

def. exit    0 op. .end   def. dup     4 op. .end   def. drop    5 op. .end
def. swap    6 op. .end   def. tor     7 op. .end   def. fromr   8 op. .end
def. get     9 op. .end   def. put    10 op. .end   def. add    11 op. .end
def. nand   12 op. .end   def. shr    13 op. .end   def. lt     14 op. .end
def. sys    15 op. .end
def. branch  litref. tor. exit. .end

def. resolve
    0 begin dup fcnt.@@ lt while
        dup fixlbl. add @@ @@
        over fixpc. add @@ org. sub buf. add
        over 8 shr 15 and over !!
        over 4 shr 15 and over 1 add !!
        swap 15 and swap 2 add !!
        1 add
    repeat
    drop
.end

def. readops   # reads 16 op names into opbuf/opptr/oplen
    opbuf.
    0 begin dup 16 lt while
        tor
        dup rget opptr. add !!
        word
        dup rget oplen. add !!
        begin dup while
            1 sub tor
            dup @@ rot
            dup tor !!
            1 add fromr 1 add
            swap fromr
        repeat
        drop drop
        fromr 1 add
    repeat
    drop drop
.end

def. ophash   # ( addr len seed -- h ) h=seed; h=(h<<2)+(h>>2)+c
    swap
    begin dup while
        1 sub tor
        dup dup add dup add swap 2 shr add
        over@ add
        swap 1 add swap
        fromr
    repeat
    drop swap drop
.end

def. tryseed   # ( seed -- ok ) -1 if all 16 ops map to distinct nibbles
    tor
    0 begin dup 16 lt while
        dup opptr. add @@ over oplen. add @@ rget ophash. 15 and
        opseen. add dup @@ rget eq if drop drop fromr drop 0 exit then
        rget swap !!
        1 add
    repeat
    drop fromr drop -1
.end

def. findseed   # ( -- seed ) smallest non-negative MPH seed for the 16 ops
    0 begin dup 16 lt while -1 over opseen. add !! 1 add repeat drop
    0 begin dup tryseed. zeq while
        1 add
        dup 1048576 lt zeq if 999999 get drop then
    repeat
.end

def. buildtable   # ( seed -- T ) computes 64-bit MPH table from the 16 op names
    tor 0
    0 begin dup 16 lt while
        dup opptr. add @@ over oplen. add @@ rget ophash. 15 and 4 mul
        over swap shl rot or swap
        1 add
    repeat
    drop fromr drop
.end

def. hexnib dup 9 gt 39 and add '0 add emit .end
def. dumphex
    0 begin dup pc.@@ org. sub lt while
        dup buf. add @@ hexnib.
        1 add
    repeat
    drop 10 emit
.end

# Labels
var. loop     var. not_eof  var. not_ws
var. cmt      var. cmt_loop var. cmt_neof var. cmt_eof
var. wrd      var. wrd_loop var. prim     var. def_sym  var. con_sym
var. num      var. num_loop
var. suf      var. suf_exec var. suf_call var. suf_lit
var. emitlit_ var. el_loop  var. el_done
var. suf_comma var. emitn   var. sh_loop  var. sh_done

# =========================================================================
# Assemble Stage 1 at org = 128
# =========================================================================
readops. exit lit zbranch exec dup drop swap tor fromr get put add nand shr lt sys
findseed. const. opseed
opseed. buildtable. const. optable

org. pc.!! 0 fcnt.!!

loop. L.
    loop. litref. tor.
    1 lit. sys.
    dup. 0 lit. lt. not_eof. zbr.
    drop. fromr. drop. exit.

not_eof. L.
    dup. 33 lit. lt. not_ws. zbr.
    drop. exit.

not_ws. L.
    dup. -35 lit. add. cmt. zbr.
    dup. 97 lit. lt. wrd. zbr.
    dup. 48 lit. lt. num. zbr.
    suf. branch.

cmt. L.
    drop.
cmt_loop. L.
    1 lit. sys.
    dup. 0 lit. lt. cmt_neof. zbr.
cmt_eof. L.
    drop. exit.
cmt_neof. L.
    dup. -10 lit. add. cmt_eof. zbr.
    cmt. branch.

wrd. L.
    opseed. lit. swap.
wrd_loop. L.
    tor.
    dup. dup. add. dup. add.
    swap. 2 lit. shr.
    add. fromr. add.
    1 lit. sys.
    dup. 97 lit. lt. wrd_loop. zbr.

    tor.
    dup. 4095 lit. nand. dup. nand.
    32768 lit. add.
    fromr.

    dup. -61 lit. add. def_sym. zbr.
    dup. -64 lit. add. con_sym. zbr.

    tor. get.
    dup. prim. zbr.
    swap. drop. fromr.
    suf. branch.

prim. L.
    drop.
    dup. add. dup. add.
    optable. lit. swap. shr.
    15 lit. nand. dup. nand.
    fromr.
    suf. branch.

def_sym. L.
    drop. swap. drop.
    2 lit. get. swap. put. exit.

con_sym. L.
    drop. swap. drop.
    put. exit.

num. L.
    0 lit. swap.
num_loop. L.
    -48 lit. add. swap.
    dup. dup. add. dup. add. add. dup. add. add.
    1 lit. sys.
    dup. 48 lit. lt. num_loop. zbr.

suf. L.
    dup. -44 lit. add. suf_comma. zbr.
    dup. -39 lit. add. suf_lit. zbr.
    dup. -58 lit. add. suf_call. zbr.
    dup. -33 lit. add. suf_exec. zbr.
    drop. exit.

suf_exec. L.
    drop. tor. exit.

suf_call. L.
    drop. emitlit_. call. 3 lit. emitn. litref. tor. exit.

suf_lit. L.
    drop.
emitlit_. L.
    1 lit. emitn. call. 5 lit. emitn. call.
    24 lit.
el_loop. L.
    dup. el_done. zbr.
    -4 lit. add.
    tor. dup. fromr. dup. tor. shr.
    emitn. call.
    fromr. el_loop. branch.
el_done. L.
    drop. drop. exit.

suf_comma. L.
    drop.
emitn. L.
    15 lit. nand. dup. nand.
    2 lit. get. dup. 1 lit. add. 2 lit. put.
    dup. 4 lit. shr. tor.
    dup. nand. 15 lit. nand. dup. nand.
sh_loop. L.
    dup. sh_done. zbr.
    tor. dup. add. dup. add. dup. add. dup. add.
    fromr. -1 lit. add. sh_loop. branch.
sh_done. L.
    drop.
    fromr. dup. tor. get. add.
    fromr. put. exit.

resolve.
dumphex.
