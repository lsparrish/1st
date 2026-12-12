1340013210a0111f4111b130d2241221e1302f251300c701300c741261e130842412d0b12096e1307a24b4b4b1e000968193a01106d127fc4c130d4b7012d0b0111f130913900111f15134786130b43120fc4c1230b4b4b4b4b0744b4b6112db8b111f41261e130b425001308037013210901308d3a00111f412f6b130d22111b130d42130ed7013080316140000b13210904116b13210a0a6113131ac70111f41261e13180212d0b412096e1316f212d9b41210e130d22131ac3111f1314c701453896130b434b4b105bf0134e2a8d7c966d120fc4c13210904111b13210a0a10
# Stage 2a: 15-symbol bootstrap (fits in Stage 1's 16-u64 MPH table at u4 768, page 3)
# Symbols: subtract equal over emitu literal if then begin repeat
#          token hash lookup register decimal scratch
# Page 2 header slots: 512=entry, 528=dp, 544=state, 560=latest, 576=lastc, 592=evalv, 608=hi, 624=this, 640=vtop.

=subtract ,dup ,nand ,111 ,add ,add ,exit
=equal    :subtract ,110 ,swap ,lt ,dup ,nand ,exit
=over     ,tor ,dup ,fromr ,swap ,exit

=emitu    ,13210 ,get ,0 ,dup ,111 ,add ,13210 ,put ,0 ,put ,1 ,exit
=literal  ,111 :emitu ,116 :emitu ,13210 ,get ,0 ,dup ,116 ,add ,13210 ,put ,0 ,put ,6 ,exit
=if       ,111 :emitu ,116 :emitu ,13210 ,get ,0 ,dup ,116 ,add ,13210 ,put ,0 ,112 :emitu ,exit
=then     ,13210 ,get ,0 ,swap ,put ,6 ,exit
=begin    ,13210 ,get ,0 ,exit
=repeat   ,swap ,110 :literal :literal ,112 :emitu :then ,exit

=token
    !begin
        ,111 ,sys ,dup ,13240 ,put ,0
        ,dup ,123f ,shr !if ,drop ,110 ,110 ,exit !then
        ,dup ,1221 ,lt !if ,drop !repeat
    ,13210 ,get ,0 ,13100 ,add ,dup ,tor ,swap
    !begin
        :over ,put ,2
        ,112 ,add
        ,111 ,sys ,dup ,13240 ,put ,0
        ,dup ,1221 :subtract ,130df ,lt !if !repeat
    ,drop ,fromr ,dup ,tor :subtract ,111 ,shr ,fromr ,swap ,exit

# scratch = shl4 (reused by hash and register)
=scratch ,dup ,add ,dup ,add ,dup ,add ,dup ,add ,exit

=hash
    ,111 ,swap
    !begin
        ,dup !if
            ,111 :subtract ,tor
            :over ,get ,2
            ,dup ,1240 ,swap ,lt
            :over ,125b ,lt
            ,nand ,dup ,nand
            !if ,1220 ,add !then
            ,swap ,dup ,tor
            :scratch ,dup ,add ,dup ,add ,dup ,add
            ,fromr :subtract ,add
            ,swap ,112 ,add ,swap
            ,fromr
        !repeat
    ,drop ,swap ,drop ,exit

=lookup
    :hash ,tor ,13230 ,get ,0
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
    ,13210 ,get ,0 ,120f ,add ,114 ,shr
    ,dup :scratch ,tor
    ,114 ,add :scratch ,13210 ,put ,0
    ,13230 ,get ,0 ,fromr ,dup ,tor ,put ,0
    ,fromr ,dup ,tor ,1210 ,add ,put ,0
    ,fromr ,dup ,tor ,1230 ,add ,put ,0
    ,fromr ,dup ,tor ,1220 ,add ,put ,0
    ,fromr ,13230 ,put ,0 ,exit

# scratch = mul10
=scratch ,dup ,tor ,dup ,add ,dup ,add ,fromr ,add ,dup ,add ,exit

=decimal
    ,dup ,110 :equal !if ,drop ,drop ,110 ,exit !then
    ,110 ,tor
    :over ,get ,2 ,122d :equal !if
        ,swap ,112 ,add ,swap ,111 :subtract
        ,dup ,110 :equal !if ,drop ,drop ,fromr ,drop ,110 ,exit !then
        ,fromr ,drop ,111 ,tor
    !then
    ,110 ,tor
    !begin
        ,dup !if
            :over ,get ,2
            ,1230 :subtract
            ,dup ,120a ,lt ,dup ,nand !if
                ,drop ,drop ,drop ,fromr ,drop ,fromr ,drop ,110 ,exit
            !then
            ,fromr :scratch ,add ,tor
            ,swap ,112 ,add ,swap ,111 :subtract
        !repeat
    ,drop ,drop ,fromr ,fromr !if ,110 ,swap :subtract !then
    ,110 ,dup ,nand ,exit

# scratch = inline 2-u4 get/put primitive if `<op> <w> exit`, else compile call
=scratch
    ,swap ,dup ,112 ,add ,get ,1 ,110 :equal !if
        ,111 ,add ,get ,1 ,swap :emitu :emitu ,exit
    !then
    ,swap ,drop :literal ,113 :emitu ,exit

!begin
    :over :over :lookup ,dup !if
        ,tor ,drop ,drop ,fromr
        ,dup ,1220 ,add ,get ,0
        ,swap ,1230 ,add ,get ,0 ,111 :equal ,13220 ,get ,0 ,110 :equal ,dup ,nand ,swap ,dup ,nand ,nand !if
            ,exec ,exit
        !then
        ,dup ,110 :equal !if :emitu ,exit !then
        ,dup ,get ,1
        ,dup ,1209 :equal !if :scratch ,exit !then
        ,dup ,120a :equal !if :scratch ,exit !then
        :over ,111 ,add ,get ,1 ,110 :equal !if
            ,dup ,112 ,swap ,lt !if ,swap ,drop :emitu ,exit !then
        !then
        ,drop
        :literal ,113 :emitu ,exit
    !then ,drop
    :over :over :decimal !if
        ,tor ,drop ,drop ,fromr
        ,13220 ,get ,0 !if :literal !then ,exit
    !then
    ,drop ,drop ,123f ,112 ,sys ,120a ,112 ,sys ,110 ,13220 ,put ,0 ,exit
=scratch ,13250 ,put ,0 ,exit
!scratch
=scratch ,put ,0 ,exit
scratch 0 !register put

=scratch ,13210 ,get ,0 ,120f ,add ,120f ,dup ,nand ,nand ,dup ,nand ,1240 ,add ,1220 :register ,111 ,13220 ,put ,0 ,exit
scratch 0 !register def
=scratch ,110 :emitu ,110 ,13230 ,get ,0 ,1230 ,add ,put ,0 ,110 ,13220 ,put ,0 ,exit
scratch 1 !register end
=scratch ,111 ,13230 ,get ,0 ,1230 ,add ,put ,0 ,exit
scratch 1 !register immediate

token    0 !register word
hash     0 !register hash
lookup   0 !register find
decimal  0 !register decnum
register 0 !register reg
emitu    0 !register emitu4
literal  0 !register lit24
subtract 0 !register sub
equal    0 !register eq
over     0 !register over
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
=scratch ,put ,1   ,exit   scratch 0 !register putu4
=scratch ,put ,2   ,exit   scratch 0 !register putu8
=scratch ,put ,6   ,exit   scratch 0 !register patch24
=scratch ,add      ,exit   scratch 0 !register add
=scratch ,nand     ,exit   scratch 0 !register nand
=scratch ,shr      ,exit   scratch 0 !register shr
=scratch ,lt       ,exit   scratch 0 !register lt
=scratch ,sys      ,exit   scratch 0 !register sys

=scratch
    !begin
        :token ,dup ,110 :equal !if ,drop ,drop ,exit !then
        ,13250 ,get ,0 ,exec
        ,111 !if
    !repeat
scratch 0 !register repl
!scratch

560 get 32 add get 512 put

def not   dup nand end
def and   nand not end
def or    not swap not nand end
def else  0 lit24 1 emitu4 6 emitu4 528 get dup 6 add 528 put 2 emitu4 swap 528 get swap patch24 end immediate
def compex
    544 get 0 eq if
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
def align  528 get 15 add 15 not and 528 put end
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

def const align 528 get 64 add 0 reg emitlit 0 emitu4 end

512 const entry
528 const dp
def here  dp get end
544 const state
560 const latest
576 const lastc
592 const evalv
608 const hi
624 const this
640 const vtop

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

0 const u4   1 const u8   4 const u64   6 const tri   7 const oct   8 const page
def align-s  1 swap shl 1 sub dup dp get add swap not and dp put end
def allot    dp get add dp put end
def alloc    dup align-s shl here swap allot end
def var      1 u64 alloc const end
def bind     align here 64 add 0 reg swap emitlit emitlit 3 emitu4 0 emitu4 end

1 21 shl const heap-end
heap-end hi put
def talloc
    dup tor shl 15 add 15 not and
    hi get over lt if -1 sys then
    hi get swap sub 1 fromr shl 1 sub not and
    dup here 512 add lt if -1 sys then
    dup hi put
end

def marker
    here latest get hi get
    align here 64 add 0 reg
    emitlit hi     emitlit 10 emitu4 0 emitu4
    emitlit latest emitlit 10 emitu4 0 emitu4
    emitlit dp     emitlit 10 emitu4 0 emitu4
    0 emitu4
end

def hexval
    dup 48 sub dup 10 lt if swap drop exit then drop
    32 or 97 sub dup 6 lt if 10 add exit then drop 16
end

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
            rot dup 2 add swap getu8 hexval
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

0 vtop put

def find-in
    swap tor
    begin dup while
        dup 48 add get 2 eq zeq if
            dup 16 add get rget eq if fromr drop exit then
        then
        get
    repeat
    fromr drop
end

def sfind
    hash tor vtop get
    begin dup while
        dup getu4 1 eq if
            dup vtop get eq if latest get else dup 16 or get then
        else dup 16 or get then
        rget swap find-in dup if swap drop fromr drop exit then drop
        dup getu4 1 eq if
            dup 48 or get zeq if
                32 or get rget swap find-in fromr drop exit
            then
        then
        48 or get
    repeat drop
    fromr latest get find-in
end

def eval1
    over over sfind dup if
        tor drop drop fromr
        dup 32 add get
        swap 48 add get 1 eq if exec else compex then -1 exit
    then drop
    dup 1 gt if
        over over 1 shl add 2 sub 1 sfind dup if
            dup 48 add get 3 eq if
                32 add get tor 1 sub recurse
                if fromr compex -1 exit then
                fromr drop 0 exit
            then
        then drop
        over getu8 39 eq if
            swap 2 add swap 1 sub sfind dup if
                32 add get state get if emitlit then -1 exit
            then drop
            63 emit 10 emit 0 state put 0 exit
        then
        over getu8 36 eq over 2 eq and if
            over 2 add getu8 hexval dup 1 sub 15 lt if
                tor drop drop fromr u64 shl this get or get compex -1 exit
            then drop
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

def node-init  0 over ! swap over 1 add putu4 end
def node       dup 1 swap alloc  node-init end
def tnode      dup 1 swap talloc node-init end
def node-cap   1 add getu4 u64 sub 1 swap shl end
def node-push
    this@ getu4 1 add dup this@ node-cap eq if drop 1 then
    dup this@ putu4  u64 shl this@ or !
end
def node-pop
    this@ getu4 dup zeq if drop this@ node-cap 1 sub then
    dup 1 sub this@ putu4  u64 shl this@ or @
end
def node:      swap node swap bind end
def with       this@ tor swap this! exec fromr this! end
def slot       u64 shl this@ or end
def {
    state@ if
        0 emitlit 1 emitu4 6 emitu4 here 6 allot 2 emitu4
        here 1
    else
        here 0 1 state!
    then
end immediate
def }
    0 emitu4
    if
        swap here swap patch24 emitlit
    else
        0 state!
    then
end immediate
def field      u64 shl { this@ or } bind end
def method     u64 shl { this@ or @ exec } bind end
def branch
    tri node tor
    rget 48 or !  rget 32 or !  rget 16 or !
    fromr { tor rget 16 or @ exec if 32 else 48 then fromr or @ exec } bind
end
page 768 node-init { this! } bind node0  node0

def v-enter
    vtop@ dup if dup getu4 1 eq if latest@ over 16 or ! then then drop
    vtop@ over 48 or !  dup vtop!
    state@ if 2 over putu4 else latest@ over 32 or ! dup 16 or @ latest! 1 over putu4 then
    @ dup 0x1fffff and swap 21 shr 255 and over 64 add add swap 32 add !
end
def v-leave
    dup getu4 1 eq if latest@ over 16 or ! dup 32 or @ latest! then
    dup 48 or @ vtop!  0 over putu4
    @ 0x1fffff and dup 64 add swap 32 add !
end
def vocab
    tri node  0 over 16 or !  0 over 32 or !  0 over 48 or !
    align here 64 add 1 reg
    dup emitlit 'v-enter emitlit 3 emitu4 0 emitu4
    here latest@ 64 add sub 21 shl latest@ or over @ or over !
    emitlit 'v-leave emitlit 3 emitu4 0 emitu4
end

def print
    dup 63 shr if '- emit else neg then
    0 tor
    begin 10 divmod swap neg '0 add tor dup zeq until drop
    begin fromr dup while emit repeat drop
    32 emit
end

def emithex
    begin dup while
        1 sub tor dup rget 2 shl shr 15 and
        dup 9 gt 39 and add '0 add emit fromr
    repeat drop drop
end

def emitu8  dup 4 shr emitu4 emitu4 end
def 2swap   rot tor rot fromr end

def zlen    dup begin dup getu8 while 2 add repeat swap sub 1 shr end
def z>s     dup zlen end
def c>s     dup 16 add swap @ end
def s>s     dup 16 sub @ end

def s-type
    begin dup while over getu8 emit swap 2 add swap 1 sub repeat
    drop drop
end

def s-eq
    rot over eq zeq if drop drop drop 0 exit then
    begin dup 7 gt while
        tor over @ over @ eq zeq if fromr drop drop drop 0 exit then
        16 add swap 16 add swap fromr 8 sub
    repeat
    begin dup while
        tor over getu8 over getu8 eq zeq if fromr drop drop drop 0 exit then
        2 add swap 2 add swap fromr 1 sub
    repeat
    drop drop drop -1
end

def s-chr
    tor 0
    begin over over gt while
        rot dup getu8 rget eq if drop swap drop fromr drop exit then
        2 add rot rot 1 add
    repeat
    drop drop drop fromr drop -1
end

def s-drop
    over over lt if drop dup then
    dup tor sub swap fromr 1 shl add swap
end

def s-take  over over gt if swap then drop end

def s-triml
    begin dup while
        over getu8 33 lt zeq if exit then
        swap 2 add swap 1 sub
    repeat
end

def s-trimr
    begin dup while
        over over 1 sub 1 shl add getu8 33 lt zeq if exit then
        1 sub
    repeat
end

def s-trim  s-triml s-trimr end

def s-split
    tor over over rget s-chr fromr drop
    dup 63 shr if drop over over 1 shl add 0 2swap exit then
    tor over over rget 1 add s-drop 2swap fromr s-take
end

def s-line  10 s-split end

def s-word
    s-triml over over 0
    begin over over gt while
        rot dup getu8 33 lt if
            drop swap drop tor
            over over rget s-drop 2swap fromr s-take exit
        then
        2 add rot rot 1 add
    repeat
    drop drop drop over over 1 shl add 0 2swap
end

def s-save
    align dup here ! 16 allot here tor
    begin dup 7 gt while over @ here ! 16 allot swap 16 add swap 8 sub repeat
    begin dup while over getu8 emitu8 swap 2 add swap 1 sub repeat
    drop drop 0 emitu8 begin here 15 and while 0 emitu4 repeat fromr
end

def s"
    state@ if 0 emitlit 'if exec then
    align here 16 allot here tor 0
    begin key dup '" eq over 63 shr or zeq while emitu8 1 add repeat
    drop 0 emitu8 begin here 15 and while 0 emitu4 repeat dup rot ! fromr swap
    state@ if rot 'then exec swap emitlit emitlit then
end immediate

def unhash
    dup 0 tor
    begin dup 1 gt while
        127 udivmod swap dup 33 lt if
            drop drop begin fromr zeq until
            '< emit 16 emithex '> emit 32 emit exit
        then
        tor
    repeat
    1 eq if
        drop begin fromr dup while emit repeat drop
    else
        begin fromr zeq until
        '< emit 16 emithex '> emit
    then
    32 emit
end

def words
    latest@
    begin dup while
        dup 48 add @ 2 eq zeq if dup 16 add @ unhash then
        @
    repeat
    drop 10 emit
end

def save-rom
    here 1 add 1 not and  here tor  1 state!
    entry emitlit  here rget sub
    'dup compex  over lit24  'lt compex
    1 emitu4 2 emitu4  here  0 emitu8  2 emitu4
    1 emitlit 'sys compex  'swap compex 'dup compex 'tor compex 'putu8 compex 'fromr compex
    2 emitlit 'add compex  swap emitlit 'tor compex 'exit compex
    here rget sub swap putu8
    'drop compex  entry emitlit 'get compex  'tor compex 'exit compex
    0 state!
    rget begin dup here lt while dup getu4 1 emithex 1 add repeat drop
    10 emit  fromr dp!
    entry begin over over gt while dup getu8 emit 2 add repeat drop drop
end
