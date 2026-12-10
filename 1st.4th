120807101f4100e120992585041121e120a7250411ddb120d2241161e120f7241130e121922121b5705101f4100e120e4250411f6b120e22120d2701353896744b4b6102db8b101f41161e120fe274130fffc4c1408000b8411c3b121832411c0b1218d27941215b2658121b57054b4b1f5bf0134e2a8d7c966d110fc4c8121b57056510296a0565a0100611d0b644b4bb4bb101f41130e121962411d4b122342411d9b121fb2411c6b121ea2411dfb121e72505705121fc3103122357051011223531051223531118412231210cb74847d122353812212705505110fc4c10294101b102a4104d74c110fc4c412274274b4b4b4b810fb122587058479b8a0
# Stage 2: Clean symbolic bootstrap into plain Forth (nibble-addressed)
1 entry@ 2 here@ 3 state@ 4 latest@ 5 lastc@ 6 evalv@ 128000 pad@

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

litsix=
    1' emitn: 5' emitn:
    here' get, dup, 6' add, here' put,
    patchsix: exit,

emitcall= litsix: 3' emitn: exit,
align= here' get, 15' add, 15' dup, nand, nand, dup, nand, here' put, exit,
emitc= align: here' get, 4' shr, dup, 1' add, dup, add, dup, add, dup, add, dup, add, here' put, put, exit,

if= 1' emitn: 5' emitn: here' get, dup, 6' add, here' put, 2' emitn: exit,
then= here' get, swap, patchsix: exit,
else= 0' litsix: 1' emitn: 5' emitn: here' get, dup, 6' add, here' put, 2' emitn: swap, here' get, swap, patchsix: exit,
begin= here' get, exit,
until= litsix: 2' emitn: exit,
again= 0' litsix: litsix: 2' emitn: exit,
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

decnum=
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

reg= word: hash: swap, tor, swap, latest' get, fromr, mkentry: exit,
def= align: here' get, 64' add, 2' reg: 1' state' put, exit,
end= 0' emitn: 0' latest' get, 3' add, put, 0' state' put, exit,
imm= 1' latest' get, 3' add, put, exit,
compex=
    state' get, 0' eq: if!
        exec, exit,
    else!
        dup, 0' eq: if! emitn: exit, then!
        dup, getn:
        over: 1' add, getn: 0' eq: if!
            dup, 2' swap, lt, if! swap, drop, emitn: exit, then!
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
        over: over: decnum: if!
            tor, drop, drop, fromr,
            state' get, if! litsix: then!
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
opdup= 4, 0,   opdrop= 5, 0,  opswap= 6, 0,  optor= 7, 0,
opfromr= 8, 0, opget= 9, 0,   opput= 10, 0,  opadd= 11, 0,
opnand= 12, 0, opshr= 13, 0,  oplt= 14, 0,   opsys= 15, 0,

eval evalv opput!
repl entry opput!

def 0 reg! def       end 1 reg! end        imm 1 reg! immediate
word 0 reg! word     hash 0 reg! hash      find 0 reg! find
findin 0 reg! findin decnum 0 reg! decnum  reg 0 reg! reg
mkentry 0 reg! mkentry emitn 0 reg! emitn  emitc 0 reg! emitc
compex 0 reg! compex repl 0 reg! repl      getn 0 reg! getn
putn 0 reg! putn     align 0 reg! align    patchsix 0 reg! patch6
over 0 reg! over     rot 0 reg! rot        rget 0 reg! rget
sub 0 reg! sub       eq 0 reg! eq
if 1 reg! if         then 1 reg! then      else 1 reg! else
begin 1 reg! begin   until 1 reg! until    again 1 reg! again
if 1 reg! while      repeat 1 reg! repeat
0 0 reg! exit        execstub 0 reg! exec
opdup 0 reg! dup     opdrop 0 reg! drop    opswap 0 reg! swap   optor 0 reg! tor
opfromr 0 reg! fromr opget 0 reg! get      opput 0 reg! put     opadd 0 reg! add
opnand 0 reg! nand   opshr 0 reg! shr      oplt 0 reg! lt       opsys 0 reg! sys
repl!

def not   dup nand end
def and   nand not end
def or    not swap not nand end
def neg   not 1 add end
def zeq   dup 0 lt swap 0 swap lt or not end
def gt    swap lt end
def ge    lt not end
def le    gt not end
def bye   0 exec end
def key   1 sys end
def emit  2 sys end

def shl
    63 and
    begin dup while swap dup add swap 1 sub repeat
    drop
end

def emitlit
    1 emitn
    4 begin dup 64 lt if
        tor dup 1 rget 1 sub shl add rget shr fromr swap
    else 0 then while
        4 add
    repeat
    dup 2 shr 1 sub emitn
    begin dup while
        4 sub tor dup rget shr emitn fromr
    repeat
    drop drop
end

def const align 2 get 64 add 0 reg emitlit 0 emitn end

1 const entry
2 const here
3 const state
4 const latest
5 const lastc
6 const evalv

def recurse latest get 2 add get emitlit 3 emitn end immediate

def #
    lastc get 10 eq if exit then
    begin key dup 10 eq swap 0 lt or until
end immediate

# Stage 3: Complete 64-bit Forth stdlib, markers, suffixes, and I/O

def xor   over over nand tor or fromr and end
def ult   over over xor 0 lt if swap drop 0 lt exit then lt end

def mul
    0 tor
    begin dup while
        dup 1 and if over fromr add tor then
        swap dup add swap 1 shr
    repeat
    drop drop fromr
end

def udivmod
    dup zeq if -1 sys then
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

def allot align here get 4 shr dup rot add 16 mul here put end
def var   1 allot const end

def marker
    here get latest get
    align 2 get 64 add 0 reg
    emitlit 4 emitlit 10 emitn
    emitlit 2 emitlit 10 emitn
    0 emitn
end

def digit
    dup 48 sub dup 10 ult if swap drop exit then drop
    32 or 97 sub dup 6 ult if 10 add exit then drop
    -1
end

def number
    dup zeq if drop drop 0 exit then
    over over
    over get 45 eq dup tor if swap 1 add swap 1 sub then
    dup 2 gt if
        over get 48 eq tor
        over 1 add get 32 or 120 eq fromr and
    else 0 then
    if
        tor tor drop drop fromr fromr
        swap 2 add swap 2 sub
        0
        begin over while
            4 shl
            rot dup 1 add swap get digit
            dup 16 ult zeq if
                drop drop drop drop fromr drop 0 exit
            then
            rot add rot 1 sub swap
        repeat
        tor drop drop fromr fromr if neg then -1
    else
        drop drop fromr drop decnum
    then
end

def suffix 3 latest get 3 add put end immediate
def @ get end suffix
def ! put end suffix

def eval1
    over over find dup if
        tor drop drop fromr
        dup 2 add get
        swap 3 add get 1 eq if exec else compex then -1 exit
    then drop
    dup 1 gt if
        over over add 1 sub 1 find dup if
            dup 3 add get 3 eq if
                2 add get tor 1 sub recurse
                if fromr compex -1 exit then
                fromr drop 0 exit
            then
        then drop
        over get 39 eq if
            swap 1 add swap 1 sub find dup if
                2 add get state get if emitlit then -1 exit
            then drop
            63 emit 10 emit 0 state put 0 exit
        then
    then
    over over number if
        tor drop drop fromr
        state get if emitlit then -1 exit
    then
    drop drop 63 emit 10 emit 0 state put 0
end

def eval2
    dup 2 eq if over get 39 eq if
        drop 1 add get state get if emitlit then exit
    then then
    eval1 drop
end

latest get 2 add get evalv put

def print
    dup 0 lt if '- emit else neg then
    0 tor
    begin 10 divmod swap neg '0 add tor dup zeq until drop
    begin fromr dup while emit repeat drop
    32 emit
end
