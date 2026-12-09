120807101f4100e120992585041121e120a7250411ddb120d2241161e120f7241130e121922121b5705101f4100e120e4250411f6b120e22120d2701353896744b4b6102db8b101f41161e120fe274130fffc4c1408000b8411c3b121832411c0b1218d27941215b2658121b57054b4b1f5bf0134e2a8d7c966d110fc4c8121b57056510296a0565a0100611d0b644b4bb4bb101f41130e121962411d4b122342411d9b121fb2411c6b121ea2411dfb121e72505705121fc3103122357051011223531051223531118412231210cb74847d122353812212705505110fc4c10294101b102a4104d74c110fc4c412274274b4b4b4b810fb122587058479b8a0
# Stage 2: Clean symbolic bootstrap into plain Forth (nibble-addressed)
1 entry@ 2 here@ 3 state@ 4 latest@ 5 lastc@ 6 target@ 7 evalv@ 128000 pad@

over= tor, dup, fromr, swap, exit,
rot= tor, swap, fromr, swap, exit,
rget= fromr, fromr, dup, tor, swap, tor, exit,
sub= dup, nand, 1' add, add, exit,
eq= over: over: lt, tor, swap, lt, dup, nand, fromr, dup, nand, nand, dup, nand, exit,

shdone= drop, exit,
shlfour= dup, shdone' zbranch, tor, dup, add, dup, add, dup, add, dup, add, fromr, 1' sub: 0' shlfour' zbranch,

getn=
    dup, 4' shr, get,
    swap, 15' nand, dup, nand,
    dup, nand, 16' add,
    dup, add, dup, add,
    shr, 15' nand, dup, nand, exit,

putn=
    tor, 15' nand, dup, nand,
    rget: 15' nand, dup, nand,
    dup, nand, 16' add,
    dup, tor,
    shlfour:
    15' fromr, shlfour: dup, nand,
    fromr, 4' shr, dup, tor, get,
    nand, dup, nand,
    swap, dup, nand, swap, dup, nand, nand,
    fromr, put, exit,

emitn= here' get, dup, 1' add, here' put, putn: exit,

patchdone= drop, drop, drop, exit,
patchsix= swap, 20'
patchloop=
    dup, 0' lt, dup, nand, patchdone' zbranch,
    tor,
    dup, rget: shr,
    rot: dup, 1' add, tor, putn:
    fromr, swap,
    fromr, 4' sub:
    0' patchloop' zbranch,

emitlit=
    1' emitn: 5' emitn:
    here' get, dup, 6' add, here' put,
    patchsix: exit,

emitcall= emitlit: 3' emitn: exit,
align= here' get, 15' add, 15' dup, nand, nand, dup, nand, here' put, exit,
emitc= align: here' get, 4' shr, dup, 1' add, dup, add, dup, add, dup, add, dup, add, here' put, put, exit,

if= 1' emitn: 5' emitn: here' get, dup, 6' add, here' put, 2' emitn: exit,
then= here' get, swap, patchsix: exit,
else= 0' emitlit: 1' emitn: 5' emitn: here' get, dup, 6' add, here' put, 2' emitn: swap, here' get, swap, patchsix: exit,
begin= here' get, exit,
until= emitlit: 2' emitn: exit,
again= 0' emitlit: emitlit: 2' emitn: exit,
repeat= swap, again: then: exit,

word=
    begin!
        1' sys, dup, lastc' put,
        dup, 0' lt, if! drop, pad' 0' exit, then!
        dup, 33' lt, if! drop, repeat!
    0' swap,
    begin!
        over: pad' add, put,
        1' add,
        1' sys, dup, lastc' put,
        dup, 33' lt, if! drop, pad' swap, exit, then!
    again!

hash=
    5381' swap,
    begin!
        dup, if!
            1' sub: tor,
            over: get,
            dup, 64' swap, lt,
            over: 91' lt,
            nand, dup, nand,
            if! 32' add, then!
            swap, dup, tor,
            dup, add, dup, add, dup, add, dup, add, dup, add,
            fromr, add, add,
            swap, 1' add, swap,
            fromr,
        repeat!
    drop, swap, drop, exit,

mkentry=
    align: here' get, 4' shr, tor,
    tor, emitc: swap, emitc: emitc: fromr, emitc:
    fromr, latest' put, exit,

findin=
    swap, tor,
    begin!
        dup, if!
            dup, 3' add, get, 2' eq: dup, nand, if!
                dup, 1' add, get, rget: eq: if!
                    fromr, drop, exit,
                then!
            then!
            get,
        repeat!
    fromr, drop, exit,

find= hash: latest' get, findin: exit,

number=
    dup, 0' eq: if! drop, drop, 0' exit, then!
    over: get, 45' eq: if!
        swap, 1' add, swap, 1' sub:
        dup, 0' eq: if! drop, drop, 0' exit, then!
        1' tor,
    else!
        0' tor,
    then!
    0' tor,
    begin!
        dup, if!
            over: get,
            dup, 47' swap, lt,
            over: 58' lt,
            nand, dup, nand,
            dup, nand, if!
                drop, drop, drop, fromr, drop, fromr, drop, 0' exit,
            then!
            48' sub:
            fromr, dup, tor,
            dup, add, dup, add, fromr, add, dup, add, add, tor,
            swap, 1' add, swap, 1' sub:
        repeat!
    drop, drop, fromr, fromr, if! 0' swap, sub: then!
    0' dup, nand, exit,

def= word: hash: align: here' get, 64' add, latest' get, 2' mkentry: 1' state' put, exit,
end= 0' emitn: 0' latest' get, 3' add, put, 0' state' put, exit,
imm= 1' latest' get, 3' add, put, exit,
compex=
    state' get, 0' eq: if!
        exec, exit,
    else!
        dup, 0' eq: if! emitn: exit, then!
        dup, getn:
        over: 1' add, getn: 0' eq: if!
            dup, 3' eq: if! swap, drop, emitn: exit, then!
            dup, 3' swap, lt, if! swap, drop, emitn: exit, then!
        then!
        drop, emitcall:
    then!
    exit,

eval=
    over: over: find: dup, if!
        tor, drop, drop, fromr,
        dup, 2' add, get,
        swap, 3' add, get, 1' eq: if! exec, else! compex: then!
    else!
        drop,
        over: over: number: if!
            tor, drop, drop, fromr,
            state' get, if! emitlit: then!
        else!
            drop, drop, 63' 2' sys, 10' 2' sys, 0' state' put,
        then!
    then!
    exit,

repl=
    begin!
        word: dup, 0' eq: if! drop, drop, exit, then!
        evalv' get, exec,
    again!

execstub= 3, 0,
regword= word: hash: swap, tor, swap, latest' get, fromr, mkentry: exit,

init=
    0' latest' put, 0' state' put, 0' target' put,
    eval' evalv' put, repl' entry' put,
    def' 0' regword: end' 1' regword: imm' 1' regword:
    word' 0' regword: hash' 0' regword: find' 0' regword:
    findin' 0' regword: number' 0' regword: mkentry' 0' regword:
    emitn' 0' regword: emitc' 0' regword: compex' 0' regword:
    repl' 0' regword: getn' 0' regword: putn' 0' regword:
    align' 0' regword: patchsix' 0' regword:
    over' 0' regword: rot' 0' regword: rget' 0' regword:
    sub' 0' regword: eq' 0' regword: emitlit' 0' regword:
    if' 1' regword: then' 1' regword: else' 1' regword:
    begin' 1' regword: until' 1' regword: again' 1' regword:
    if' 1' regword: repeat' 1' regword:
    0' 0' regword: execstub' 0' regword:
    4' begin! dup, 16' lt, if!
        here' get, over: emitn: 0' emitn:
        0' regword:
        1' add,
    repeat!
    drop,
    repl' tor, exit,
init!
def end immediate word hash find findin number mkentry emitn emitc compex repl
getn putn align patch6
over rot rget sub eq emitlit
if then else begin until again while repeat
exit exec
dup drop swap tor fromr get put add nand shr lt sys

def not   dup nand end
def and   nand not end
def or    not swap not nand end
def neg   not 1 add end
def zeq   dup 0 lt swap 0 swap lt or not end
def gt    swap lt end
def ge    lt not end
def le    gt not end
def bye   0 sys end
def key   1 sys end
def emit  2 sys end
def depth 3 sys end

def const word hash align 2 get 64 add 4 get 0 mkentry emitlit 0 emitn end

1 const entry
2 const here
3 const state
4 const latest
5 const lastc
6 const target
7 const evalv

def recurse latest get 2 add get emitlit 3 emitn end immediate

def #
    lastc get 10 eq if exit then
    begin key dup 10 eq swap 0 lt or until
end immediate

# Stage 3: Complete 64-bit Forth stdlib, affixes, target arenas, and I/O

def xor   over over nand tor or fromr and end
def ult   over over xor 0 lt if swap drop 0 lt exit then lt end

def shl
    63 and
    begin dup while swap dup add swap 1 sub repeat
    drop
end

def mul
    0 tor
    begin dup while
        dup 1 and if over fromr add tor then
        swap dup add swap 1 shr
    repeat
    drop drop fromr
end

def emitlit
    1 emitn
    1 begin dup 16 lt while
        dup 4 mul tor
        over 1 rget 1 sub shl add rget shr zeq
        if
            1 sub emitn
            fromr 4 sub
            begin dup 0 ge while
                tor dup rget shr emitn fromr 4 sub
            repeat
            drop drop exit
        then
        fromr drop 1 add
    repeat
    drop 15 emitn
    60 begin dup 0 ge while
        tor dup rget shr emitn fromr 4 sub
    repeat
    drop drop
end

def const word hash align here get 64 add latest get 0 mkentry emitlit 0 emitn end

def udivmod
    dup zeq if 999999 get drop exit then
    64 tor 0 tor 0
    begin
        dup add rot dup 63 shr swap dup add swap rot or
        rot swap over over swap ult
        if   fromr dup add tor
        else over sub fromr dup add 1 or tor
        then
        fromr fromr 1 sub dup
    while
        tor tor
    repeat
    drop tor rot drop swap drop fromr
end

def divmod
    over over xor 0 lt tor
    over 0 lt tor
    swap dup 0 lt if neg then
    swap dup 0 lt if neg then
    udivmod
    fromr if swap neg swap then
    fromr if neg then
end

def div divmod swap drop end
def mod divmod drop end

def var
    align here get 4 shr dup 1 add 16 mul here put
    word hash align here get 64 add latest get 0 mkentry
    emitlit 0 emitn
end

def ['] word find 2 add get emitlit end immediate

var xtf
var affixt
var tgtf
var tdef
var sstate

def arena dup 2 add 16 mul over put 0 over 1 add put target put end
def swaplat  target get 1 add dup get tor latest get swap put fromr latest put end
def swaphere target get dup get tor here get swap put fromr here put end

def rep8  dup 8 shl or dup 16 shl or dup 32 shl or end
def +b    swap 8 shl or end

1   rep8 const sw_lo
127 rep8 const sw_7f
128 rep8 const sw_80
sw_lo dup mul const sw_mul

def findb
    swap sw_lo mul xor
    dup sw_7f and sw_7f add or not sw_80 and
    7 shr sw_mul mul 56 shr
end

0 64 +b 33 +b 44 +b 40 shl -1 24 shr or const af_ch
0 48 +b 49 +b 50 +b 51 +b 52 +b 53 +b 54 +b 55 +b const dig_lo
0 56 +b 57 +b 97 +b 98 +b 99 +b 100 +b 101 +b 102 +b const dig_hi

def xtc word find 2 add get emitc end
align here get 4 shr
0 emitc  xtc get  xtc put  xtc emitn  xtc emitc
const af_xt

def endc  dup 1 sub swap zeq sub add get end

def strip1
    swap if
        tor
        over over endc rget eq
        rot dup get fromr eq
        rot over not and
        over or
        tor sub swap rget add fromr
    else drop 0 then
end

def affix
    0 xtf put 0 affixt put 0 tgtf put
    dup if
        over over endc dup af_ch findb dup if
            tor tor 1 sub
            over over endc fromr eq over 0 gt and
            dup tor add
            fromr fromr dup 3 eq rot and sub
            af_xt add get affixt put
        else drop drop then
    then
    dup 1 gt 39 strip1 xtf put
    dup 0 gt 46 strip1 tgtf put
end

def find2
    hash dup latest get findin
    dup if swap drop exit then
    drop tgtf get if target get 1 add get findin exit then
    drop 0
end

def digit
    32 or
    dup dig_lo findb swap dig_hi findb
    dup 0 gt 8 and add add 1 sub
end

def number
    dup zeq if drop drop 0 exit then
    over get 45 eq dup tor
    rot over sub rot rot add
    dup zeq if drop drop fromr drop 0 exit then
    dup 2 gt rot dup get 48 eq
    over 1 add get 32 or 120 eq and rot and
    dup 6 and 10 add tor
    2 and dup tor add swap fromr sub
    0
    begin over while
        rget mul
        rot dup 1 add swap get digit
        dup rget ult zeq if
            drop drop drop drop fromr drop fromr drop 0 exit
        then
        rot add rot 1 sub swap
    repeat
    tor drop drop fromr fromr drop fromr if neg then -1
end

def eval2
    dup 2 eq if over get 39 eq if
        drop 1 add get
        state get if emitlit then
        exit
    then then
    affix
    tgtf get if
        swaplat state get zeq dup sstate put if swaphere then
    then
    dup if
        over over find2 dup if
            tor drop drop fromr
            dup 2 add get
            xtf get if
                swap drop
                state get if emitlit then
            else
                swap 3 add get 1 eq if exec else compex then
            then
        else
            drop
            xtf get zeq if over over number else 0 then
            if
                tor drop drop fromr
                state get if emitlit then
            else
                drop drop 63 emit 10 emit
                0 state put 0 affixt put
                tdef get if 0 tdef put swaphere then
            then
        then
    else
        drop drop
    then
    affixt get dup if compex else drop then
    tgtf get if
        swaplat sstate get if
            state get if 1 tdef put else swaphere then
        else
            tdef get if state get zeq if 0 tdef put swaphere then then
        then
    then
end

latest get 2 add get evalv put

def print
    dup 0 lt if '- emit else neg then
    0 tor
    begin 10 divmod swap neg '0 add tor dup zeq until drop
    begin fromr dup while emit repeat drop
    32 emit
end

def pstack1 dup zeq if drop exit then 1 sub swap tor recurse fromr dup print end
def stack   '< emit depth dup print '> emit 32 emit pstack1 10 emit end
