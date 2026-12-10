133501220a0111f41221e130a62110e1308b201308b741261e1318b24123ae130d0241230e1311e24b4b4b1e2526684d3d352c6d127fc4c131c1b70111f41261e1319421311e70111f41261e1318b2110612d0b644b4bb4bb111f41230e13122250111f15098a561316b3120fc4c4b4b4b4b13250b0744b4b6112db8b111f41261e1316b25013147390014538961316b34b4b105bf0134e2a8d7c966d120fc4c01310e31816000000b12209041208b1220a0a80122090131433a001310e370131c131131322f70111f412f6b131412110e1320e20130f731220904111b1220a0a10
# Stage 2a: 16-symbol bootstrap (fits in Stage 1's 16-cell MPH table at initial here)
# Symbols: subtract equal putnibble emitnibble patch literal if then begin repeat
#          token hash lookup register decimal scratch
# Header nibble slots: 16=entry, 32=here, 48=state, 64=latest, 80=lastc, 96=evalv; 2048000=pad.

=subtract ,dup ,nand '1 ,add ,add ,exit
=equal :subtract ,dup '0 ,lt ,swap '0 ,swap ,lt ,dup ,nand ,swap ,dup ,nand ,nand ,dup ,nand ,exit

=putnibble ,put ,1 ,exit
=emitnibble '32 ,get ,0 ,dup '1 ,add '32 ,put ,0 ,put ,1 ,exit
=patch ,put ,6 ,exit
=literal '1 :emitnibble '6 :emitnibble '32 ,get ,0 ,dup '6 ,add '32 ,put ,0 ,put ,6 ,exit
=if      '1 :emitnibble '6 :emitnibble '32 ,get ,0 ,dup '6 ,add '32 ,put ,0 '2 :emitnibble ,exit
=then    '32 ,get ,0 ,swap ,put ,6 ,exit
=begin   '32 ,get ,0 ,exit
=repeat  ,swap '0 :literal :literal '2 :emitnibble :then ,exit

=token
    !begin
        '1 ,sys ,dup '80 ,put ,0
        ,dup '0 ,lt !if ,drop '2048000 '0 ,exit !then
        ,dup '33 ,lt !if ,drop !repeat
    '0 ,swap
    !begin
        ,tor ,dup ,fromr ,swap '2048000 ,add ,put ,2
        '2 ,add
        '1 ,sys ,dup '80 ,put ,0
        ,dup '33 ,lt ,dup ,nand !if !repeat
    ,drop '2048000 ,swap '1 ,shr ,exit

=hash
    '5381 ,swap
    !begin
        ,dup !if
            '1 :subtract ,tor
            ,tor ,dup ,fromr ,swap ,get ,2
            ,dup '64 ,swap ,lt
            ,tor ,dup ,fromr ,swap '91 ,lt
            ,nand ,dup ,nand
            !if '32 ,add !then
            ,swap ,dup ,tor
            ,dup ,add ,dup ,add ,dup ,add ,dup ,add ,dup ,add
            ,fromr ,add ,add
            ,swap '2 ,add ,swap
            ,fromr
        !repeat
    ,drop ,swap ,drop ,exit

=lookup
    :hash ,tor '64 ,get ,0
    !begin
        ,dup !if
            ,dup '48 ,add ,get ,0 '2 :equal ,dup ,nand !if
                ,dup '16 ,add ,get ,0 ,fromr ,dup ,tor :equal !if
                    ,fromr ,drop ,exit
                !then
            !then
            ,get ,0
        !repeat
    ,fromr ,drop ,exit

=register
    :token :hash
    '32 ,get ,0 '15 ,add '4 ,shr
    ,dup ,dup ,add ,dup ,add ,dup ,add ,dup ,add ,tor
    '4 ,add ,dup ,add ,dup ,add ,dup ,add ,dup ,add '32 ,put ,0
    '64 ,get ,0 ,fromr ,dup ,tor ,put ,0
    ,fromr ,dup ,tor '16 ,add ,put ,0
    ,fromr ,dup ,tor '48 ,add ,put ,0
    ,fromr ,dup ,tor '32 ,add ,put ,0
    ,fromr '64 ,put ,0 ,exit

=decimal
    ,dup '0 :equal !if ,drop ,drop '0 ,exit !then
    '0 ,tor
    ,tor ,dup ,fromr ,swap ,get ,2 '45 :equal !if
        ,swap '2 ,add ,swap '1 :subtract
        ,dup '0 :equal !if ,drop ,drop ,fromr ,drop '0 ,exit !then
        ,fromr ,drop '1 ,tor
    !then
    '0 ,tor
    !begin
        ,dup !if
            ,tor ,dup ,fromr ,swap ,get ,2
            ,dup '47 ,swap ,lt
            ,tor ,dup ,fromr ,swap '58 ,lt
            ,nand ,dup ,nand
            ,dup ,nand !if
                ,drop ,drop ,drop ,fromr ,drop ,fromr ,drop '0 ,exit
            !then
            '48 :subtract
            ,fromr ,dup ,tor
            ,dup ,add ,dup ,add ,fromr ,add ,dup ,add ,add ,tor
            ,swap '2 ,add ,swap '1 :subtract
        !repeat
    ,drop ,drop ,fromr ,fromr !if '0 ,swap :subtract !then
    '0 ,dup ,nand ,exit

=scratch
    ,tor ,dup ,fromr ,swap ,tor ,dup ,fromr ,swap :lookup ,dup !if
        ,tor ,drop ,drop ,fromr
        ,dup '32 ,add ,get ,0
        ,swap '48 ,add ,get ,0 '1 :equal '48 ,get ,0 '0 :equal ,dup ,nand ,swap ,dup ,nand ,nand !if
            ,exec ,exit
        !then
        ,dup '0 :equal !if :emitnibble ,exit !then
        ,dup ,get ,1
        ,dup '9 :equal !if
            ,swap ,dup '2 ,add ,get ,1 '0 :equal !if
                '1 ,add ,get ,1 ,swap :emitnibble :emitnibble ,exit
            !then
            ,swap ,drop :literal '3 :emitnibble ,exit
        !then
        ,dup '10 :equal !if
            ,swap ,dup '2 ,add ,get ,1 '0 :equal !if
                '1 ,add ,get ,1 ,swap :emitnibble :emitnibble ,exit
            !then
            ,swap ,drop :literal '3 :emitnibble ,exit
        !then
        ,tor ,dup '1 ,add ,get ,1 '0 :equal !if
            ,fromr ,dup '2 ,swap ,lt !if ,swap ,drop :emitnibble ,exit !then ,tor
        !then
        ,fromr ,drop
        :literal '3 :emitnibble ,exit
    !then ,drop
    ,tor ,dup ,fromr ,swap ,tor ,dup ,fromr ,swap :decimal !if
        ,tor ,drop ,drop ,fromr
        '48 ,get ,0 !if :literal !then ,exit
    !then
    ,drop ,drop '63 '2 ,sys '10 '2 ,sys '0 '48 ,put ,0 ,exit
scratch 96
=scratch ,put ,0 ,exit
!scratch
scratch 0 !register put

=scratch '32 ,get ,0 '15 ,add '15 ,dup ,nand ,nand ,dup ,nand '64 ,add '32 :register '1 '48 ,put ,0 ,exit
scratch 0 !register def
=scratch '0 :emitnibble '0 '64 ,get ,0 '48 ,add ,put ,0 '0 '48 ,put ,0 ,exit
scratch 1 !register end
=scratch '1 '64 ,get ,0 '48 ,add ,put ,0 ,exit
scratch 1 !register immediate

token      0 !register word
hash       0 !register hash
lookup     0 !register find
decimal    0 !register decnum
register   0 !register reg
emitnibble 0 !register emitn
putnibble  0 !register putn
patch      0 !register patch6
literal    0 !register litsix
subtract   0 !register sub
equal      0 !register eq
if         1 !register if
then       1 !register then
begin      1 !register begin
if         1 !register while
repeat     1 !register repeat

0 0 !register exit
=scratch ,exec     ,exit   scratch 0 !register exec
=scratch ,dup      ,exit   scratch 0 !register dup
=scratch ,drop     ,exit   scratch 0 !register drop
=scratch ,swap     ,exit   scratch 0 !register swap
=scratch ,tor      ,exit   scratch 0 !register tor
=scratch ,fromr    ,exit   scratch 0 !register fromr
=scratch ,get ,0   ,exit   scratch 0 !register get
=scratch ,get ,1   ,exit   scratch 0 !register getn
=scratch ,get ,2   ,exit   scratch 0 !register getb
=scratch ,put ,2   ,exit   scratch 0 !register putb
=scratch ,add      ,exit   scratch 0 !register add
=scratch ,nand     ,exit   scratch 0 !register nand
=scratch ,shr      ,exit   scratch 0 !register shr
=scratch ,lt       ,exit   scratch 0 !register lt
=scratch ,sys      ,exit   scratch 0 !register sys

=scratch
    !begin
        :token ,dup '0 :equal !if ,drop ,drop ,exit !then
        '96 ,get ,0 ,exec
        '1 !if
    !repeat
scratch 0 !register repl
!scratch

64 get 32 add get 16 put

def over  tor dup fromr swap end
def not   dup nand end
def and   nand not end
def or    not swap not nand end
def else  0 litsix 1 emitn 6 emitn 32 get dup 6 add 32 put 2 emitn swap 32 get swap patch6 end immediate
def compex
    48 get 0 eq if
        exec exit
    else
        dup 0 eq if emitn exit then
        dup getn
        dup 9 eq over 10 eq or if
            over 2 add getn 0 eq if
                emitn 1 add getn emitn exit
            then
            drop litsix 3 emitn exit
        then
        over 1 add getn 0 eq if
            dup 2 swap lt if swap drop emitn exit then
        then
        drop litsix 3 emitn
    then
end

def rot    tor swap fromr swap end
def rget   fromr fromr dup tor swap tor end
def align  32 get 15 add 15 not and 32 put end
def until  litsix 2 emitn end immediate
def again  0 litsix litsix 2 emitn end immediate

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
    dup 2 shr emitn
    begin dup while
        4 sub tor dup rget shr emitn fromr
    repeat
    drop drop
end

def const align 32 get 64 add 0 reg emitlit 0 emitn end

16 const entry
32 const here
48 const state
64 const latest
80 const lastc
96 const evalv

def recurse latest get 32 add get emitlit 3 emitn end immediate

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

def allot align here get dup rot add here put end
def var   16 allot const end

def marker
    here get latest get
    align 32 get 64 add 0 reg
    emitlit 64 emitlit 10 emitn 0 emitn
    emitlit 32 emitlit 10 emitn 0 emitn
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
    over getb 45 eq dup tor if swap 2 add swap 1 sub then
    dup 2 gt if
        over getb 48 eq tor
        over 2 add getb 32 or 120 eq fromr and
    else 0 then
    if
        tor tor drop drop fromr fromr
        swap 4 add swap 2 sub
        0
        begin over while
            4 shl
            rot dup 2 add swap getb digit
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

def suffix 3 latest get 48 add put end immediate
def @ get end suffix
def ! put end suffix

def eval1
    over over find dup if
        tor drop drop fromr
        dup 32 add get
        swap 48 add get 1 eq if exec else compex then -1 exit
    then drop
    dup 1 gt if
        over over 1 shl add 2 sub 1 find dup if
            dup 48 add get 3 eq if
                32 add get tor 1 sub recurse
                if fromr compex -1 exit then
                fromr drop 0 exit
            then
        then drop
        over getb 39 eq if
            swap 2 add swap 1 sub find dup if
                32 add get state get if emitlit then -1 exit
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
    dup 2 eq if over getb 39 eq if
        drop 2 add getb state get if emitlit then exit
    then then
    eval1 drop
end

latest get 32 add get evalv put

def print
    dup 0 lt if '- emit else neg then
    0 tor
    begin 10 divmod swap neg '0 add tor dup zeq until drop
    begin fromr dup while emit repeat drop
    32 emit
end
