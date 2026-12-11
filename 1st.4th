135301220a0132f334117d132a821280b1328b201328b7412096e1336a24116d1330f211fb4b118c4c1e070e08366207176d127fc4c13363b70111f130ffc4c1240b4b920132f331331e3900132f3315378406133423120fc4c4b4b4b4b13430b0744b4b6112db8b132f334116d1334225013309370122090133183a00111f412f6b1336124c1336a21337a7013309316140000b1220904116b1220a0a61131341c70132f334120ae133f021341c3132f334114d133d725014584661334234b4b107c965bf0134e2a8d6d120fc4c1220904111b1220a0a10
# Stage 2a: 16-symbol bootstrap (fits in Stage 1's 16-u64 MPH table at initial here)
# Symbols: subtract equal putu emitu patch literal if then begin repeat
#          token hash lookup register decimal scratch
# Header u4 slots: 16=entry, 32=here, 48=state, 64=latest, 80=lastc, 96=evalv, 128=c8chars; pad=here+256.

=subtract ,dup ,nand ,111 ,add ,add ,exit
=equal :subtract ,110 ,swap ,lt ,dup ,nand ,exit

=putu ,put ,1 ,exit
=emitu ,1220 ,get ,0 ,dup ,111 ,add ,1220 ,put ,0 ,put ,1 ,exit
=patch ,put ,6 ,exit
=literal ,111 :emitu ,116 :emitu ,1220 ,get ,0 ,dup ,116 ,add ,1220 ,put ,0 ,put ,6 ,exit
=if      ,111 :emitu ,116 :emitu ,1220 ,get ,0 ,dup ,116 ,add ,1220 ,put ,0 ,112 :emitu ,exit
=then    ,1220 ,get ,0 ,swap ,put ,6 ,exit
=begin   ,1220 ,get ,0 ,exit
=repeat  ,swap ,110 :literal :literal ,112 :emitu :then ,exit

=token
    !begin
        ,111 ,sys ,dup ,1250 ,put ,0
        ,dup ,123f ,shr !if ,drop ,110 ,110 ,exit !then
        ,dup ,1221 ,lt !if ,drop !repeat
    ,1220 ,get ,0 ,13100 ,add ,dup ,tor ,swap
    !begin
        ,tor ,dup ,fromr ,swap ,put ,2
        ,112 ,add
        ,111 ,sys ,dup ,1250 ,put ,0
        ,dup ,1221 :subtract ,130df ,lt !if !repeat
    ,drop ,fromr ,dup ,tor :subtract ,111 ,shr ,fromr ,swap ,exit

=hash
    ,111 ,swap
    !begin
        ,dup !if
            ,111 :subtract ,tor
            ,tor ,dup ,fromr ,swap ,get ,2
            ,dup ,1240 ,swap ,lt
            ,tor ,dup ,fromr ,swap ,125b ,lt
            ,nand ,dup ,nand
            !if ,1220 ,add !then
            ,swap ,dup ,tor
            ,dup ,add ,dup ,add ,dup ,add ,dup ,add ,dup ,add
            ,fromr ,add ,add
            ,swap ,112 ,add ,swap
            ,fromr
        !repeat
    ,drop ,swap ,drop ,exit

=lookup
    :hash ,tor ,1240 ,get ,0
    !begin
        ,dup !if
            ,dup ,1230 ,add ,get ,0 ,112 :equal ,dup ,nand !if
                ,dup ,1210 ,add ,get ,0 ,fromr ,dup ,tor :equal !if
                    ,fromr ,drop ,exit
                !then
            !then
            ,get ,0
        !repeat
    ,fromr ,drop ,exit

=register
    :token :hash
    ,1220 ,get ,0 ,120f ,add ,114 ,shr
    ,dup ,dup ,add ,dup ,add ,dup ,add ,dup ,add ,tor
    ,114 ,add ,dup ,add ,dup ,add ,dup ,add ,dup ,add ,1220 ,put ,0
    ,1240 ,get ,0 ,fromr ,dup ,tor ,put ,0
    ,fromr ,dup ,tor ,1210 ,add ,put ,0
    ,fromr ,dup ,tor ,1230 ,add ,put ,0
    ,fromr ,dup ,tor ,1220 ,add ,put ,0
    ,fromr ,1240 ,put ,0 ,exit

=decimal
    ,dup ,110 :equal !if ,drop ,drop ,110 ,exit !then
    ,110 ,tor
    ,tor ,dup ,fromr ,swap ,get ,2 ,122d :equal !if
        ,swap ,112 ,add ,swap ,111 :subtract
        ,dup ,110 :equal !if ,drop ,drop ,fromr ,drop ,110 ,exit !then
        ,fromr ,drop ,111 ,tor
    !then
    ,110 ,tor
    !begin
        ,dup !if
            ,tor ,dup ,fromr ,swap ,get ,2
            ,dup ,add ,13080 ,add ,get ,2
            ,dup ,120a ,lt ,dup ,nand !if
                ,drop ,drop ,drop ,fromr ,drop ,fromr ,drop ,110 ,exit
            !then
            ,fromr ,dup ,tor
            ,dup ,add ,dup ,add ,fromr ,add ,dup ,add ,add ,tor
            ,swap ,112 ,add ,swap ,111 :subtract
        !repeat
    ,drop ,drop ,fromr ,fromr !if ,110 ,swap :subtract !then
    ,110 ,dup ,nand ,exit

=scratch
    ,tor ,dup ,fromr ,swap ,tor ,dup ,fromr ,swap :lookup ,dup !if
        ,tor ,drop ,drop ,fromr
        ,dup ,1220 ,add ,get ,0
        ,swap ,1230 ,add ,get ,0 ,111 :equal ,1230 ,get ,0 ,110 :equal ,dup ,nand ,swap ,dup ,nand ,nand !if
            ,exec ,exit
        !then
        ,dup ,110 :equal !if :emitu ,exit !then
        ,dup ,get ,1
        ,dup ,1209 :equal !if
            ,swap ,dup ,112 ,add ,get ,1 ,110 :equal !if
                ,111 ,add ,get ,1 ,swap :emitu :emitu ,exit
            !then
            ,swap ,drop :literal ,113 :emitu ,exit
        !then
        ,dup ,120a :equal !if
            ,swap ,dup ,112 ,add ,get ,1 ,110 :equal !if
                ,111 ,add ,get ,1 ,swap :emitu :emitu ,exit
            !then
            ,swap ,drop :literal ,113 :emitu ,exit
        !then
        ,tor ,dup ,111 ,add ,get ,1 ,110 :equal !if
            ,fromr ,dup ,112 ,swap ,lt !if ,swap ,drop :emitu ,exit !then ,tor
        !then
        ,fromr ,drop
        :literal ,113 :emitu ,exit
    !then ,drop
    ,tor ,dup ,fromr ,swap ,tor ,dup ,fromr ,swap :decimal !if
        ,tor ,drop ,drop ,fromr
        ,1230 ,get ,0 !if :literal !then ,exit
    !then
    ,drop ,drop ,123f ,112 ,sys ,120a ,112 ,sys ,110 ,1230 ,put ,0 ,exit
scratch
=scratch ,1260 ,put ,0 ,exit
!scratch
=scratch ,put ,0 ,exit
scratch 0 !register put

=scratch ,1220 ,get ,0 ,120f ,add ,120f ,dup ,nand ,nand ,dup ,nand ,1240 ,add ,1220 :register ,111 ,1230 ,put ,0 ,exit
scratch 0 !register def
=scratch ,110 :emitu ,110 ,1240 ,get ,0 ,1230 ,add ,put ,0 ,110 ,1230 ,put ,0 ,exit
scratch 1 !register end
=scratch ,111 ,1240 ,get ,0 ,1230 ,add ,put ,0 ,exit
scratch 1 !register immediate

token    0 !register word
hash     0 !register hash
lookup   0 !register find
decimal  0 !register decnum
register 0 !register reg
emitu    0 !register emitu4
putu     0 !register putu4
patch    0 !register patch24
literal  0 !register lit24
subtract 0 !register sub
equal    0 !register eq
if       1 !register if
then     1 !register then
begin    1 !register begin
if       1 !register while
repeat   1 !register repeat

0 0 !register exit
=scratch ,exec     ,exit   scratch 0 !register exec
=scratch ,dup      ,exit   scratch 0 !register dup
=scratch ,drop     ,exit   scratch 0 !register drop
=scratch ,swap     ,exit   scratch 0 !register swap
=scratch ,tor      ,exit   scratch 0 !register tor
=scratch ,fromr    ,exit   scratch 0 !register fromr
=scratch ,get ,0   ,exit   scratch 0 !register get
=scratch ,get ,1   ,exit   scratch 0 !register getu4
=scratch ,get ,2   ,exit   scratch 0 !register getu8
=scratch ,put ,2   ,exit   scratch 0 !register putu8
=scratch ,add      ,exit   scratch 0 !register add
=scratch ,nand     ,exit   scratch 0 !register nand
=scratch ,shr      ,exit   scratch 0 !register shr
=scratch ,lt       ,exit   scratch 0 !register lt
=scratch ,sys      ,exit   scratch 0 !register sys

=scratch
    !begin
        :token ,dup ,110 :equal !if ,drop ,drop ,exit !then
        ,1260 ,get ,0 ,exec
        ,111 !if
    !repeat
scratch 0 !register repl
!scratch

64 get 32 add get 16 put

def over  tor dup fromr swap end
def not   dup nand end
def and   nand not end
def or    not swap not nand end
def else  0 lit24 1 emitu4 6 emitu4 32 get dup 6 add 32 put 2 emitu4 swap 32 get swap patch24 end immediate
def compex
    48 get 0 eq if
        exec exit
    else
        dup 0 eq if emitu4 exit then
        dup getu4
        dup 9 eq over 10 eq or if
            over 2 add getu4 0 eq if
                emitu4 1 add getu4 emitu4 exit
            then
            drop lit24 3 emitu4 exit
        then
        over 1 add getu4 0 eq if
            dup 2 swap lt if swap drop emitu4 exit then
        then
        drop lit24 3 emitu4
    then
end

def rot    tor swap fromr swap end
def rget   fromr fromr dup tor swap tor end
def align  32 get 15 add 15 not and 32 put end
def until  lit24 2 emitu4 end immediate
def again  0 lit24 lit24 2 emitu4 end immediate

def neg   not 1 add end
def zeq   0 swap lt not end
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
    1 emitu4
    4 begin dup 64 lt if
        tor dup 1 rget 1 sub shl add rget shr fromr swap
    else 0 then while
        4 add
    repeat
    dup 2 shr emitu4
    begin dup while
        4 sub tor dup rget shr emitu4 fromr
    repeat
    drop drop
end

def const align 32 get 64 add 0 reg emitlit 0 emitu4 end

16 const entry
32 const here
48 const state
64 const latest
80 const lastc
96 const evalv
128 const c8chars

def recurse latest get 32 add get emitlit 3 emitu4 end immediate

def #
    lastc get 10 eq if exit then
    begin key dup 10 eq swap 63 shr or until
end immediate

# Stage 3: Complete 64-bit Forth stdlib, markers, suffixes, and I/O

def xor   over over nand tor or fromr and end
1 63 shl const msb
def slt   msb add swap msb add swap lt end
def sgt   swap slt end
def sge   slt not end
def sle   sgt not end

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
        rot swap over over swap lt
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
    over over xor 63 shr tor
    over 63 shr tor
    swap dup 63 shr if neg then
    swap dup 63 shr if neg then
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
    emitlit 64 emitlit 10 emitu4 0 emitu4
    emitlit 32 emitlit 10 emitu4 0 emitu4
    0 emitu4
end

def c8encode  dup 256 lt if dup add c8chars add getu8 else drop 255 then end

def number
    dup zeq if drop drop 0 exit then
    over over
    over getu8 45 eq dup tor if swap 2 add swap 1 sub then
    dup 2 gt if
        over getu8 48 eq tor
        over 2 add getu8 32 or 120 eq fromr and
    else 0 then
    if
        tor tor drop drop fromr fromr
        swap 4 add swap 2 sub
        0
        begin over while
            4 shl
            rot dup 2 add swap getu8 c8encode
            dup 16 lt zeq if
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
        over getu8 39 eq if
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
    dup 2 eq if over getu8 39 eq if
        drop 2 add getu8 state get if emitlit then exit
    then then
    eval1 drop
end

latest get 32 add get evalv put

def print
    dup 63 shr if '- emit else neg then
    0 tor
    begin 10 divmod swap neg '0 add tor dup zeq until drop
    begin fromr dup while emit repeat drop
    32 emit
end
