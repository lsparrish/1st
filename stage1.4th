# stage1.4th - Pure-Forth generator for line 1 of 1st.4th (509-nibble Stage 1)
# Assembles the 16-op 64-bit nibble-stream Stage 1 bootstrap at org = 128.
# Usage: ./vm repl.rom < stage1.4th

marker -stage1

128  const org
1024 allot const buf
256  allot const fixpc
256  allot const fixlbl
128  allot const opbuf
16   allot const opptr
16   allot const oplen
16   allot const opseen

var pc
var fcnt

def emitnib  15 and pc@ org sub buf add !  pc@ 1 add pc! end
def op       emitnib end

def lit
    1 emitnib
    4 begin dup 64 lt if
        tor dup 1 rget 1 sub shl add rget shr fromr swap
    else 0 then while
        4 add
    repeat
    dup 2 shr 1 sub emitnib
    begin dup while
        4 sub tor dup rget shr emitnib fromr
    repeat
    drop drop
end

def litref
    1 emitnib 2 emitnib
    fcnt@ fixlbl add !
    pc@ fcnt@ fixpc add !
    fcnt@ 1 add fcnt!
    0 emitnib 0 emitnib 0 emitnib
end

def zbr     litref 2 op end
def call    litref 3 op end
def L       pc@ swap ! end

def a.exit    0 op end   def a.dup     4 op end   def a.drop    5 op end
def a.swap    6 op end   def a.tor     7 op end   def a.fromr   8 op end
def a.get     9 op end   def a.put    10 op end   def a.add    11 op end
def a.nand   12 op end   def a.shr    13 op end   def a.lt     14 op end
def a.sys    15 op end
def branch  litref a.tor a.exit end

def resolve
    0 begin dup fcnt@ lt while
        dup fixlbl add @ @
        over fixpc add @ org sub buf add
        over 8 shr 15 and over !
        over 4 shr 15 and over 1 add !
        swap 15 and swap 2 add !
        1 add
    repeat
    drop
end

def readops   # reads 16 op names into opbuf/opptr/oplen
    opbuf
    0 begin dup 16 lt while
        tor
        dup rget opptr add !
        word
        dup rget oplen add !
        begin dup while
            1 sub tor
            dup @ rot
            dup tor !
            1 add fromr 1 add
            swap fromr
        repeat
        drop drop
        fromr 1 add
    repeat
    drop drop
end

def ophash   # ( addr len seed -- h ) h=seed; h=(h<<2)+(h>>2)+c
    swap
    begin dup while
        1 sub tor
        dup dup add dup add swap 2 shr add
        over@ add
        swap 1 add swap
        fromr
    repeat
    drop swap drop
end

def tryseed   # ( seed -- ok ) -1 if all 16 ops map to distinct nibbles
    tor
    0 begin dup 16 lt while
        dup opptr add @ over oplen add @ rget ophash 15 and
        opseen add dup @ rget eq if drop drop fromr drop 0 exit then
        rget swap !
        1 add
    repeat
    drop fromr drop -1
end

def findseed   # ( -- seed ) smallest non-negative MPH seed for the 16 ops
    0 begin dup 16 lt while -1 over opseen add ! 1 add repeat drop
    0 begin dup tryseed zeq while
        1 add
        dup 1048576 lt zeq if -1 sys then
    repeat
end

def buildtable   # ( seed -- T ) computes 64-bit MPH table from the 16 op names
    tor 0
    0 begin dup 16 lt while
        dup opptr add @ over oplen add @ rget ophash 15 and 4 mul
        over swap shl rot or swap
        1 add
    repeat
    drop fromr drop
end

def hexnib dup 9 gt 39 and add '0 add emit end
def dumphex
    0 begin dup pc@ org sub lt while
        dup buf add @ hexnib
        1 add
    repeat
    drop 10 emit
end

# Labels
var loop     var not_eof  var not_ws
var cmt      var cmt_loop var cmt_neof var cmt_eof
var wrd      var wrd_loop var prim     var def_sym  var con_sym
var num      var num_loop
var suf      var suf_exec var suf_call var suf_lit
var emitlit_ var el_loop  var el_done
var suf_comma var emitn_  var sh_loop  var sh_done

# =========================================================================
# Assemble Stage 1 at org = 128
# =========================================================================
readops exit lit zbranch exec dup drop swap tor fromr get put add nand shr lt sys
findseed const opseed
opseed buildtable const optable

org pc! 0 fcnt!

loop L
    loop litref a.tor
    1 lit a.sys
    a.dup 0 lit a.lt not_eof zbr
    a.drop a.fromr a.drop a.exit

not_eof L
    a.dup 33 lit a.lt not_ws zbr
    a.drop a.exit

not_ws L
    a.dup -35 lit a.add cmt zbr
    a.dup 97 lit a.lt wrd zbr
    a.dup 48 lit a.lt num zbr
    suf branch

cmt L
    a.drop
cmt_loop L
    1 lit a.sys
    a.dup 0 lit a.lt cmt_neof zbr
cmt_eof L
    a.drop a.exit
cmt_neof L
    a.dup -10 lit a.add cmt_eof zbr
    cmt branch

wrd L
    opseed lit a.swap
wrd_loop L
    a.tor
    a.dup a.dup a.add a.dup a.add
    a.swap 2 lit a.shr
    a.add a.fromr a.add
    1 lit a.sys
    a.dup 97 lit a.lt wrd_loop zbr

    a.tor
    a.dup 4095 lit a.nand a.dup a.nand
    32768 lit a.add
    a.fromr

    a.dup -61 lit a.add def_sym zbr
    a.dup -64 lit a.add con_sym zbr

    a.tor a.get
    a.dup prim zbr
    a.swap a.drop a.fromr
    suf branch

prim L
    a.drop
    a.dup a.add a.dup a.add
    optable lit a.swap a.shr
    15 lit a.nand a.dup a.nand
    a.fromr
    suf branch

def_sym L
    a.drop a.swap a.drop
    2 lit a.get a.swap a.put a.exit

con_sym L
    a.drop a.swap a.drop
    a.put a.exit

num L
    0 lit a.swap
num_loop L
    -48 lit a.add a.swap
    a.dup a.dup a.add a.dup a.add a.add a.dup a.add a.add
    1 lit a.sys
    a.dup 48 lit a.lt num_loop zbr

suf L
    a.dup -44 lit a.add suf_comma zbr
    a.dup -39 lit a.add suf_lit zbr
    a.dup -58 lit a.add suf_call zbr
    a.dup -33 lit a.add suf_exec zbr
    a.drop a.exit

suf_exec L
    a.drop a.tor a.exit

suf_call L
    a.drop emitlit_ call 3 lit emitn_ litref a.tor a.exit

suf_lit L
    a.drop
emitlit_ L
    1 lit emitn_ call 5 lit emitn_ call
    24 lit
el_loop L
    a.dup el_done zbr
    -4 lit a.add
    a.tor a.dup a.fromr a.dup a.tor a.shr
    emitn_ call
    a.fromr el_loop branch
el_done L
    a.drop a.drop a.exit

suf_comma L
    a.drop
emitn_ L
    15 lit a.nand a.dup a.nand
    2 lit a.get a.dup 1 lit a.add 2 lit a.put
    a.dup 4 lit a.shr a.tor
    a.dup a.nand 15 lit a.nand a.dup a.nand
sh_loop L
    a.dup sh_done zbr
    a.tor a.dup a.add a.dup a.add a.dup a.add a.dup a.add
    a.fromr -1 lit a.add sh_loop branch
sh_done L
    a.drop
    a.fromr a.dup a.tor a.get a.add
    a.fromr a.put a.exit

resolve
dumphex
-stage1