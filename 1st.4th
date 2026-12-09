19062018032b0000000700067f081803820000006008082b100e19067f0818034900000002360000003c0d0601fc3f00001201000001000e06380d0c0822165f1201db0000000e8c092017060a12133c0c0641180b1203bc00000007040220000000064717039600000007191c1c01000002200000000650142116251803bc0000002008500f082a100e190650142116251803bc00000002a4000000064008180823102f0e5f1201db0000000e8c12011b0100000e0402200000000816170001116cff19320dff1cff0c7307ff0e12ff1b18ff02ffff03601306ff380fff46ff0b4dffffff0514ff1210ff01ff0aff04ff1aff52ffff09ff2cff1500067f0818032b010000210238010000400e280c8d280c210e280d00231c2d010000280c0d280c240e280d003c0238010000220238010000231c2d010000280c20023d010000221c5401000008280c080d0019062a1708201813036d010000000b0760060e0e1902bc00000007280c380c0d0007380c0d00
# VM header, scratch slots, and word pad
4 entry@ 8 here@ 12 state@ 16 latest@ 20 lastc@ 28 target@ 28 callop@
768 xtf@ 772 affixt@ 776 tgtf@ 780 tdef@ 784 sstate@ 800 pad@
1024 here put

# rget: ( -- x ) copy top of return stack
rget= fromr, fromr, dup, tor, swap, tor, exit,

# rot: ( a b c -- b c a )
rot= tor, swap, fromr, swap, exit,

# emitb / emitw: append 1 byte or 4-byte cell at here
emitb= here' get, put/, here' get, 1' add, here' put, exit,
emitw= here' get, put, here' get, 4' add, here' put, exit,

# emitlit: ( n -- ) emit push (0..95) or lit + u32
emitlit= dup, 5' shr, 3' lt, [ 32' add, emitb: \ lit' emitb: emitw: ] exit,

# word: ( -- addr len ) read whitespace-delimited token into pad
word=
    key, dup, lastc' put, dup, 0' lt, [ drop, pad' 0' exit, ]
    dup, '! lt, [ drop, word> ]
    0' swap,
wloop=
    over, pad' add, put/, 1' add,
    key, dup, lastc' put, dup, '! lt, wloop?
    drop, pad' swap, exit,

# hashstep / hashpad: base-31 case-folding FNV-like word hash
hashstep= dup, 'A sub, 1' shr, 13' lt, 32' and, or, swap, 31' mul, add, exit,
hashpad=
    0' swap,
hloop=
    dup, [ 1' sub, tor, over, rget: add, get/, hashstep: fromr, hloop> ]
    drop, swap, drop, exit,

# mkentry / regword / regprims: dictionary registration
mkentry= here' get, tor, latest' get, emitw: rot: emitw: swap, emitw: emitw: fromr, latest' put, exit,
regword= word: hashpad: rot: rot: mkentry: exit,
regprims= dup, 28' eq, [ drop, drop, exit, ] over, over, shr, 1' and, [ dup, 0' regword: ] 1' add, regprims: exit,

# findin / find / number: dictionary lookup and signed decimal parser
findin=
    swap, tor,
floop=
    dup, [
        dup, 12' add, get, 2' eq, 0' eq, [
            dup, 4' add, get, rget: eq, [ fromr, drop, exit, ]
        ]
        get, floop>
    ]
    fromr, drop, exit,

find= hashpad: dup, latest' get, findin: dup, [ swap, drop, exit, ] drop, tgtf' get, [ target' get, 4' add, get, findin: exit, ] drop, 0' exit,

number=
    dup, 0' eq, [ drop, drop, 0' exit, ]
    over, get/, '- eq, [
        swap, 1' add, swap, 1' sub,
        dup, 0' eq, [ drop, drop, 0' exit, ]
        1' tor,
    \
        0' tor,
    ]
    0' tor,
nloop=
    dup, [
        over, get/, '0 sub, dup, 1' shr, 4' swap, lt, [
            drop, drop, drop, fromr, drop, fromr, drop, 0' exit,
        ]
        fromr, 10' mul, add, tor, swap, 1' add, swap, 1' sub, nloop>
    ]
    drop, drop, fromr, fromr, [ 0' swap, sub, ] 1' exit,

# def / end / immediate / compile-or-exec / target arena swaps
def= word: hashpad: here' get, latest' add, 2' mkentry: 1' state' put, exit,
end= exit' emitb: 0' latest' get, 12' add, put, 0' state' put, exit,
imm= 1' latest' get, 12' add, put, exit,
compex= state' get, 0' eq, [ exec, \ dup, 8' shr, [ callop' emitb: emitw: \ emitb: ] ] exit,
swaplat= target' get, 4' add, dup, get, tor, latest' get, swap, put, fromr, latest' put, exit,
swaphere= target' get, dup, get, tor, here' get, swap, put, fromr, here' put, exit,

# affix: ( addr len -- addr' len' ) strip @/@@/!/!!/,/,, and '/. affixes
affix=
    0' xtf' put, 0' tgtf' put, 0' affixt' put,
    over, over, add, 1' sub, get/, dup,
    '@ eq, over, '! eq, or, over, ', eq, or, [
        swap, 1' sub, dup, [
            tor, over, rget: add, 1' sub, get/, over, eq, [
                fromr, 1' sub, 1'
            \
                fromr, 0'
            ]
        \
            0'
        ]
        tor, swap,
        dup, '@ eq, [ drop, 1' fromr, sub, 7' shl, get' or, \
        dup, '! eq, [ drop, 1' fromr, sub, 7' shl, put' or, \
        drop, fromr, [ emitw' \ emitb' ] ] ]
        affixt' put,
    \
        drop,
    ]
    dup, 1' swap, lt, [
        over, get/, '' eq, [
            1' xtf' put, swap, 1' add, swap, 1' sub,
        \
            over, over, add, 1' sub, get/, '' eq, [
                1' xtf' put, 1' sub,
            ]
        ]
    ]
    dup, [
        over, get/, '. eq, [
            1' tgtf' put, swap, 1' add, swap, 1' sub,
        \
            over, over, add, 1' sub, get/, '. eq, [
                1' tgtf' put, 1' sub,
            ]
        ]
    ]
    exit,

# repl: Stage 2 interpret/compile loop ('c char, 'w/w' xt, affixes)
repl=
    word: dup, 0' eq, [ drop, drop, exit, ]
    dup, 2' eq, [ over, get/, '' eq, [
        drop, 1' add, get/,
        state' get, [ emitlit: ]
        repl>
    ] ]
    affix:
    tgtf' get, [
        swaplat: state' get, 0' eq, dup, sstate' put, [ swaphere: ]
    ]
    dup, [
        over, over, find: dup, [
            tor, drop, drop, fromr,
            dup, 8' add, get,
            xtf' get, [
                swap, drop,
                state' get, [ emitlit: ]
            \
                swap, 12' add, get, 1' eq, [ exec, \ compex: ]
            ]
        \
            drop,
            xtf' get, 0' eq, [ over, over, number: \ 0' ] [
                tor, drop, drop, fromr,
                state' get, [ emitlit: ]
            \
                drop, drop, '? emit, 10' emit,
                0' state' put, 0' affixt' put,
                tdef' get, [ 0' tdef' put, swaphere: ]
            ]
        ]
    \
        drop, drop,
    ]
    affixt' get, dup, [ compex: \ drop, ]
    tgtf' get, [
        swaplat: sstate' get, [
            state' get, [ 1' tdef' put, \ swaphere: ]
        \
            tdef' get, [ state' get, 0' eq, [ 0' tdef' put, swaphere: ] ]
        ]
    ]
    repl>

# init: zero vars, register Stage 2 words & 28 VM ops, run repl
init=
    0' latest' put, 0' state' put, 0' target' put, 0' tdef' put,
    def' 0' regword: end' 1' regword: imm' 1' regword: emitlit' 0' regword:
    word' 0' regword: hashpad' 0' regword: mkentry' 0' regword:
    268423153' 0' regprims: repl' entry' put, repl: exit,
init exec
def end immediate emitlit word hashpad mkentry
exit exec bye dup drop swap over tor fromr add sub mul divmod and or xor shl shr eq lt key emit depth

def const
    word hashpad 8@@ 16 add 0 mkentry
    emitlit exit',
end

8  const here
12 const state
16 const latest
20 const lastc
28 const target

def arena dup 8 add over !! 0 over 4 add !! target!! end

def if      3, here@@ 0,, end immediate
def then    here@@ swap !! end immediate
def else    2, here@@ 0,, swap here@@ swap !! end immediate
def begin   here@@ end immediate
def until   3, ,, end immediate
def again   2, ,, end immediate
def while   3, here@@ 0,, end immediate
def repeat  2, swap ,, here@@ swap !! end immediate
def recurse 28, latest@@ 8 add @@ ,, end immediate

def #
    lastc@@ 10 eq if exit then
    begin key dup 10 eq swap 0 lt or until
end immediate

# Plain Forth core words

def neg  0 swap sub end
def zeq  0 eq end
def gt   swap lt end
def ge   lt zeq end
def le   gt zeq end
def div  divmod swap drop end
def mod  divmod drop end

def print
    dup 0 lt if '- emit else neg then
    0 tor
    begin 10 divmod swap neg '0 add tor dup zeq until drop
    begin fromr dup if emit 1 else drop 0 then while repeat
    32 emit
end

def pstack1 dup zeq if drop exit then 1 sub swap tor recurse fromr dup print end
def stack   '< emit depth dup print '> emit 32 emit pstack1 10 emit end
