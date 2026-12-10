12380102a101f41121e120a42100e120892012089741161e1218124113ae120ce241130e1211c24b4b4b1d333473584840386d117fc4c121b6b70101f41161e1218921211c70101f41161e121812100611d0b644b4bb4bb101f41130e12120250101f14098a56121613110fc4c12028b0744b4b6102db8b101f41161e121612501214539013538961216134b4b1f5bf0134e2a8d7c966d110fc4c01210c31715000000b111c74847d1222f3810cb4100e121cb25501029121413a01210c370121b631031222f70101f411f6b1213f2100e1220e20120f53110fc4c10294101b102a4104d74c110fc4c4b4b41226c264b610fb122567058479b8a0
# Stage 2a: 16-symbol bootstrap (fits in Stage 1's 16-cell MPH table at initial here)
# Symbols: subtract equal putnibble emitnibble patch literal if then begin repeat
#          token hash lookup register decimal scratch
# Header slots: 1=entry, 2=here, 3=state, 4=latest, 5=lastc, 6=evalv; 128000=pad.

=subtract ,dup ,nand '1 ,add ,add ,exit
=equal :subtract ,dup '0 ,lt ,swap '0 ,swap ,lt ,dup ,nand ,swap ,dup ,nand ,nand ,dup ,nand ,exit

=scratch ,drop ,exit
=emitnibble ,dup 'scratch ,zbranch ,tor ,dup ,add ,dup ,add ,dup ,add ,dup ,add ,fromr '1 :subtract '0 'emitnibble ,zbranch
=putnibble
    ,tor '15 ,nand ,dup ,nand
    ,fromr ,dup ,tor '15 ,nand ,dup ,nand
    ,dup ,nand '16 ,add
    ,dup ,tor
    :emitnibble
    '15 ,fromr :emitnibble ,dup ,nand
    ,fromr '4 ,shr ,dup ,tor ,get
    ,nand ,dup ,nand
    ,swap ,dup ,nand ,swap ,dup ,nand ,nand
    ,fromr ,put ,exit

=emitnibble '2 ,get ,dup '1 ,add '2 ,put :putnibble ,exit

=scratch ,drop ,drop ,drop ,exit
=patch ,swap '20
=literal
    ,dup '0 ,lt ,dup ,nand 'scratch ,zbranch
    ,tor
    ,dup ,fromr ,dup ,tor ,shr
    ,tor ,swap ,fromr ,swap ,dup '1 ,add ,tor :putnibble
    ,fromr ,swap
    ,fromr '4 :subtract
    '0 'literal ,zbranch

=literal '1 :emitnibble '5 :emitnibble '2 ,get ,dup '6 ,add '2 ,put :patch ,exit
=if      '1 :emitnibble '5 :emitnibble '2 ,get ,dup '6 ,add '2 ,put '2 :emitnibble ,exit
=then    '2 ,get ,swap :patch ,exit
=begin   '2 ,get ,exit
=repeat  ,swap '0 :literal :literal '2 :emitnibble :then ,exit

=token
    !begin
        '1 ,sys ,dup '5 ,put
        ,dup '0 ,lt !if ,drop '128000 '0 ,exit !then
        ,dup '33 ,lt !if ,drop !repeat
    '0 ,swap
    !begin
        ,tor ,dup ,fromr ,swap '128000 ,add ,put
        '1 ,add
        '1 ,sys ,dup '5 ,put
        ,dup '33 ,lt ,dup ,nand !if !repeat
    ,drop '128000 ,swap ,exit

=hash
    '5381 ,swap
    !begin
        ,dup !if
            '1 :subtract ,tor
            ,tor ,dup ,fromr ,swap ,get
            ,dup '64 ,swap ,lt
            ,tor ,dup ,fromr ,swap '91 ,lt
            ,nand ,dup ,nand
            !if '32 ,add !then
            ,swap ,dup ,tor
            ,dup ,add ,dup ,add ,dup ,add ,dup ,add ,dup ,add
            ,fromr ,add ,add
            ,swap '1 ,add ,swap
            ,fromr
        !repeat
    ,drop ,swap ,drop ,exit

=lookup
    :hash ,tor '4 ,get
    !begin
        ,dup !if
            ,dup '3 ,add ,get '2 :equal ,dup ,nand !if
                ,dup '1 ,add ,get ,fromr ,dup ,tor :equal !if
                    ,fromr ,drop ,exit
                !then
            !then
            ,get
        !repeat
    ,fromr ,drop ,exit

=register
    :token :hash
    '2 ,get '15 ,add '4 ,shr
    ,dup '4 ,add ,dup ,add ,dup ,add ,dup ,add ,dup ,add '2 ,put
    ,tor
    '4 ,get ,fromr ,dup ,tor ,put
    ,fromr ,dup ,tor '1 ,add ,put
    ,fromr ,dup ,tor '3 ,add ,put
    ,fromr ,dup ,tor '2 ,add ,put
    ,fromr '4 ,put ,exit

=decimal
    ,dup '0 :equal !if ,drop ,drop '0 ,exit !then
    '0 ,tor
    ,tor ,dup ,fromr ,swap ,get '45 :equal !if
        ,swap '1 ,add ,swap '1 :subtract
        ,dup '0 :equal !if ,drop ,drop ,fromr ,drop '0 ,exit !then
        ,fromr ,drop '1 ,tor
    !then
    '0 ,tor
    !begin
        ,dup !if
            ,tor ,dup ,fromr ,swap ,get
            ,dup '47 ,swap ,lt
            ,tor ,dup ,fromr ,swap '58 ,lt
            ,nand ,dup ,nand
            ,dup ,nand !if
                ,drop ,drop ,drop ,fromr ,drop ,fromr ,drop '0 ,exit
            !then
            '48 :subtract
            ,fromr ,dup ,tor
            ,dup ,add ,dup ,add ,fromr ,add ,dup ,add ,add ,tor
            ,swap '1 ,add ,swap '1 :subtract
        !repeat
    ,drop ,drop ,fromr ,fromr !if '0 ,swap :subtract !then
    '0 ,dup ,nand ,exit

=scratch
    ,tor ,dup ,fromr ,swap ,tor ,dup ,fromr ,swap :lookup ,dup !if
        ,tor ,drop ,drop ,fromr
        ,dup '2 ,add ,get
        ,swap '3 ,add ,get '1 :equal '3 ,get '0 :equal ,dup ,nand ,swap ,dup ,nand ,nand !if
            ,exec ,exit
        !then
        ,dup '0 :equal !if :emitnibble ,exit !then
        ,dup ,dup '4 ,shr ,get ,swap '15 ,nand ,dup ,nand ,dup ,nand '16 ,add ,dup ,add ,dup ,add ,shr '15 ,nand ,dup ,nand
        ,tor ,dup '1 ,add ,dup '4 ,shr ,get ,swap '15 ,nand ,dup ,nand ,dup ,nand '16 ,add ,dup ,add ,dup ,add ,shr '15 ,nand ,dup ,nand
        '0 :equal !if
            ,fromr ,dup '2 ,swap ,lt !if ,swap ,drop :emitnibble ,exit !then ,tor
        !then
        ,fromr ,drop
        :literal '3 :emitnibble ,exit
    !then ,drop
    ,tor ,dup ,fromr ,swap ,tor ,dup ,fromr ,swap :decimal !if
        ,tor ,drop ,drop ,fromr
        '3 ,get !if :literal !then ,exit
    !then
    ,drop ,drop '63 '2 ,sys '10 '2 ,sys '0 '3 ,put ,exit
scratch 6
=scratch ,put ,exit
!scratch
scratch 0 !register put

=scratch '2 ,get '15 ,add '15 ,dup ,nand ,nand ,dup ,nand '64 ,add '2 :register '1 '3 ,put ,exit
scratch 0 !register def
=scratch '0 :emitnibble '0 '4 ,get '3 ,add ,put '0 '3 ,put ,exit
scratch 1 !register end
=scratch '1 '4 ,get '3 ,add ,put ,exit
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
=scratch ,exec  ,exit   scratch 0 !register exec
=scratch ,dup   ,exit   scratch 0 !register dup
=scratch ,drop  ,exit   scratch 0 !register drop
=scratch ,swap  ,exit   scratch 0 !register swap
=scratch ,tor   ,exit   scratch 0 !register tor
=scratch ,fromr ,exit   scratch 0 !register fromr
=scratch ,get   ,exit   scratch 0 !register get
=scratch ,add   ,exit   scratch 0 !register add
=scratch ,nand  ,exit   scratch 0 !register nand
=scratch ,shr   ,exit   scratch 0 !register shr
=scratch ,lt    ,exit   scratch 0 !register lt
=scratch ,sys   ,exit   scratch 0 !register sys

=scratch
    !begin
        :token ,dup '0 :equal !if ,drop ,drop ,exit !then
        '6 ,get ,exec
        '1 !if
    !repeat
scratch 0 !register repl
!scratch

4 get 2 add get 1 put

def over  tor dup fromr swap end
def else  0 litsix 1 emitn 5 emitn 2 get dup 6 add 2 put 2 emitn swap 2 get swap patch6 end immediate
def getn
    dup 4 shr get
    swap 15 nand dup nand
    dup nand 16 add
    dup add dup add
    shr 15 nand dup nand
end
def compex
    3 get 0 eq if
        exec exit
    else
        dup 0 eq if emitn exit then
        dup getn
        over 1 add getn 0 eq if
            dup 2 swap lt if swap drop emitn exit then
        then
        drop litsix 3 emitn
    then
end
def eval
    over over find dup if
        tor drop drop fromr
        dup 2 add get
        swap 3 add get 1 eq if exec else compex then
    else
        drop
        over over decnum if
            tor drop drop fromr
            3 get if litsix then
        else
            drop drop 63 2 sys 10 2 sys 0 3 put
        then
    then
end
4 get 2 add get 6 put

def rot    tor swap fromr swap end
def rget   fromr fromr dup tor swap tor end
def align  2 get 15 add 15 dup nand nand dup nand 2 put end
def emitc  align 2 get 4 shr dup 1 add dup add dup add dup add dup add 2 put put end
def mkentry
    align 2 get 4 shr tor
    tor emitc swap emitc emitc fromr emitc
    fromr 4 put
end
def findin
    swap tor
    begin dup while
        dup 3 add get 2 eq dup nand if
            dup 1 add get rget eq if
                fromr drop exit
            then
        then
        get
    repeat
    fromr drop
end
def until  litsix 2 emitn end immediate
def again  0 litsix litsix 2 emitn end immediate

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
