1340013210a0111f4111b130d0241221e1302f251300c701300c741261e130842412d0b12096e1307a24b4b4b1e000968193a01106d127fc4c130d2b7012d0b0111f130913900111f134186130b23120fc4c1230b4b4b4b4b0744b4b6112db8b111f41261e130b225001308037013210901308d3a00111f412f6b130d02111b130d22130eb7013080316140000b13210904116b13210a0a6113131aa70111f41261e1317e212d0b412096e1316d212d9b41210e130d02131aa3111f1314a701453896130b234b4b105bf0134e2a8d7c966d120fc4c13210904111b13210a0a10
# Stage 2a: 13-symbol bootstrap (fits in Stage 1's 16-u64 MPH table at u4 768, page 3)
# Symbols: subtract equal over emitu literal open bar close repeat token hash lookup register
# Page 2 header slots: 512=entry, 528=dp, 544=state, 560=latest, 576=lastc, 592=evalv, 608=hi, 624=this, 640=vtop.
# Dict entry = 1-u64 node (16-u4 aligned): u4 0=flags, u4 1=0 (node n), u4 2..5=link>>4, u4 6..15=hash (40-bit); xt=entry+16.

=subtract ,dup ,nand ,111 ,add ,add ,exit
=equal    :subtract ,110 ,swap ,lt ,dup ,nand ,exit
=over     ,tor ,dup ,fromr ,swap ,exit

=emitu    ,13210 ,get ,0 ,dup ,111 ,add ,13210 ,put ,0 ,put ,1 ,exit
=literal  ,111 :emitu ,116 :emitu ,13210 ,get ,0 ,dup ,116 ,add ,13210 ,put ,0 ,put ,6 ,exit
=open     ,13210 ,get ,0 ,exit
=bar      ,111 :emitu ,116 :emitu ,13210 ,get ,0 ,dup ,116 ,add ,13210 ,put ,0 ,112 :emitu ,exit
=close    ,13210 ,get ,0 ,swap ,put ,6 ,drop ,exit
=repeat   ,swap ,110 :literal :literal ,112 :emitu ,13210 ,get ,0 ,swap ,put ,6 ,exit

=token
    !open
        ,111 ,sys ,dup ,13240 ,put ,0
        !open ,dup ,123f ,shr !bar ,drop ,110 ,110 ,exit !close
        ,dup ,1221 ,lt !bar ,drop !repeat
    ,13210 ,get ,0 ,13100 ,add ,dup ,tor ,swap
    !open
        :over ,put ,2
        ,112 ,add
        ,111 ,sys ,dup ,13240 ,put ,0
        ,dup ,1221 :subtract ,130df ,lt !bar !repeat
    ,drop ,fromr ,dup ,tor :subtract ,111 ,shr ,fromr ,swap ,exit

=hash
    ,111 ,swap
    !open
        ,dup !bar
            ,111 :subtract ,tor
            :over ,get ,2
            !open
                ,dup ,1240 ,swap ,lt
                :over ,125b ,lt
                ,nand ,dup ,nand
            !bar ,1220 ,add !close
            ,swap ,dup ,tor
            ,dup ,add ,dup ,add ,dup ,add ,dup ,add ,dup ,add ,dup ,add ,dup ,add
            ,fromr :subtract ,add
            ,swap ,112 ,add ,swap
            ,fromr
        !repeat
    ,drop ,swap ,drop ,1b0ffffffffff ,nand ,dup ,nand ,exit

=lookup
    :hash ,tor ,13230 ,get ,0
    !open
        ,dup !bar
            !open ,dup ,get ,1 ,112 :equal ,dup ,nand !bar
                !open ,dup ,116 ,add ,9a ,fromr ,dup ,tor :equal !bar
                    ,fromr ,drop ,exit
                !close
            !close
            ,112 ,add ,get ,4 ,dup ,add ,dup ,add ,dup ,add ,dup ,add
        !repeat
    ,fromr ,drop ,exit

=register
    :token :hash
    ,13210 ,get ,0 ,120f ,add ,120f ,dup ,nand ,nand ,dup ,nand
    ,dup ,1210 ,add ,13210 ,put ,0
    ,tor
    ,fromr ,dup ,tor ,put ,0
    ,fromr ,dup ,tor ,put ,1
    ,13230 ,get ,0 ,114 ,shr ,fromr ,dup ,tor ,112 ,add ,put ,4
    ,fromr ,13230 ,put ,0 ,exit

!open
    !open :over :over :lookup ,dup !bar
        ,tor ,drop ,drop ,fromr
        ,dup ,1210 ,add
        !open ,swap ,get ,1 ,111 :equal ,13220 ,get ,0 ,110 :equal ,dup ,nand ,swap ,dup ,nand ,nand !bar
            ,exec ,exit
        !close
        ,dup ,get ,1
        !open ,dup ,1209 :subtract ,112 ,lt !bar ,drop :literal ,113 :emitu ,exit !close
        !open :over ,111 ,add ,get ,1 ,110 :equal !bar
            !open ,dup ,112 ,swap ,lt !bar ,swap ,drop :emitu ,exit !close
        !close
        ,drop
        :literal ,113 :emitu ,exit
    !close ,drop
    !open ,dup ,111 :equal !bar
        :over ,get ,2 ,1230 :subtract
        !open ,dup ,120a ,lt !bar
            ,tor ,drop ,drop ,fromr
            !open ,13220 ,get ,0 !bar :literal !close ,exit
        !close ,drop
    !close
    ,drop ,drop ,123f ,112 ,sys ,120a ,112 ,sys ,110 ,13220 ,put ,0 ,exit

0 !register put ,put ,0 ,exit

0 !register def       ,112 :register ,111 ,13220 ,put ,0 ,exit
1 !register end       ,110 :emitu ,110 ,13230 ,get ,0 ,put ,1 ,110 ,13220 ,put ,0 ,exit
1 !register immediate ,111 ,13230 ,get ,0 ,put ,1 ,exit
1 !register exit      ,110 :emitu ,exit

0 !register word    :token ,exit
0 !register hash    :hash ,exit
0 !register find    :lookup ,exit
0 !register reg     :register ,exit
0 !register emitu4  :emitu ,exit
0 !register lit24   :literal ,exit
0 !register sub     :subtract ,exit
0 !register eq      :equal ,exit
0 !register over    :over ,exit
1 !register begin   :open ,exit
1 !register while   :bar ,exit
1 !register repeat  :repeat ,exit

0 !register exec    ,exec     ,exit
0 !register dup     ,dup      ,exit
0 !register drop    ,drop     ,exit
0 !register swap    ,swap     ,exit
0 !register tor     ,tor      ,exit
0 !register fromr   ,fromr    ,exit
0 !register get     ,get ,0   ,exit
0 !register getu4   ,get ,1   ,exit
0 !register getu8   ,get ,2   ,exit
0 !register putu4   ,put ,1   ,exit
0 !register putu8   ,put ,2   ,exit
0 !register patch24 ,put ,6   ,exit
0 !register add     ,add      ,exit
0 !register nand    ,nand     ,exit
0 !register shr     ,shr      ,exit
0 !register lt      ,lt       ,exit
0 !register sys     ,sys      ,exit

0 !register repl
    !open
        :token !open ,dup ,110 :equal !bar ,drop ,drop ,exit !close
        ,13250 ,get ,0 ,exec
        ,111 !bar
    !repeat
=repeat ,13250 ,put ,0 ,13230 ,get ,0 ,1210 ,add ,dup ,13200 ,put ,0 ,tor ,exit
!repeat

def not    dup nand end
def and    nand not end
def or     not swap not nand end
def shl4   dup add dup add dup add dup add end
def entry  2 shl4 shl4 end
def dp     2 shl4 1 add shl4 end
def state  2 shl4 2 add shl4 end
def latest 2 shl4 3 add shl4 end
def evalv  2 shl4 5 add shl4 end

def {  dp get state get 0 eq 4 and 1 state put end immediate
def |
    begin dup 4 eq while exit repeat
    begin dup 1 eq while drop 1 emitu4 1 emitu4 0 emitu4 1 emitu4 6 emitu4 dp get dup 6 add dp put 2 emitu4 swap dp get swap patch24 2 exit repeat
    drop
    begin dp get eq while 1 emitu4 1 emitu4 0 emitu4 1 emitu4 6 emitu4 dp get dup 6 add dp put 2 emitu4 dp get 3 exit repeat
    1 emitu4 6 emitu4 dp get dup 6 add dp put 2 emitu4 1
end immediate
def }
    begin dup 4 eq while drop 0 emitu4 0 state put exit repeat
    begin dup 3 eq while drop 0 emitu4 swap dp get swap patch24 lit24 exit repeat
    drop dp get swap patch24
end immediate

def compex
    { state get 0 eq |
        exec exit
    |
        dup getu4
        { dup 9 eq over 9 1 add eq or |
            { over 2 add getu4 0 eq |
                emitu4 1 add getu4 emitu4 exit
            }
            drop lit24 3 emitu4 exit
        }
        { over 1 add getu4 0 eq |
            { dup 2 swap lt | swap drop emitu4 exit }
        }
        drop lit24 3 emitu4
    }
end

def decnum
    { dup 0 eq | drop drop 0 exit }
    0 tor
    { over getu8 2 shl4 9 add 4 add eq |
        swap 2 add swap 1 sub
        { dup 0 eq | drop drop fromr drop 0 exit }
        fromr drop 1 tor
    }
    0 tor
    begin dup while
        over getu8 3 shl4 sub
        { dup 9 1 add lt not |
            drop drop drop fromr drop fromr drop 0 exit
        }
        fromr dup tor dup add dup add fromr add dup add add tor
        swap 2 add swap 1 sub
    repeat
    drop drop fromr { fromr | 0 swap sub }
    0 not
end

def eval0
    { over over find dup |
        tor drop drop fromr
        dup 1 shl4 add
        { swap getu4 1 eq | exec | compex } exit
    } drop
    { over over decnum |
        tor drop drop fromr
        { state get | lit24 } exit
    }
    drop drop 4 shl4 1 sub 2 sys 9 1 add 2 sys 0 state put
end
latest get 1 shl4 add evalv put

def rot    tor swap fromr swap end
def rget   fromr fromr dup tor swap tor end
def align  dp get 15 add 15 not and dp put end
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
    4 begin { dup 64 lt |
        tor dup 1 rget 1 sub shl add rget shr fromr swap
    | 0 } while
        4 add
    repeat
    dup 2 shr emitu4
    begin dup while
        4 sub tor dup rget shr emitu4 fromr
    repeat
    drop drop
end

def here   dp get end
def const  0 reg emitlit 0 emitu4 end

576 const lastc
608 const hi
624 const this
640 const vtop

def recurse latest get 16 add emitlit 3 emitu4 end immediate

def #
    { lastc get 10 eq | exit }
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
        { dup 1 and | over fromr add tor }
        swap dup add swap 1 shr
    repeat
    drop drop fromr
end

def udivmod
    { dup zeq | -1 sys }
    64 tor 0 tor 0
    begin
        dup add rot dup 63 shr swap dup add swap rot or
        rot swap over over
        { swap lt | fromr dup add tor
        | over sub fromr dup add 1 or tor }
        fromr fromr 1 sub dup
    while
        tor tor
    repeat
    drop tor rot drop swap drop fromr
end

def divmod
    over over xor 63 shr tor
    over 63 shr tor
    swap { dup 63 shr | neg }
    swap { dup 63 shr | neg }
    udivmod
    { fromr | swap neg swap }
    { fromr | neg }
end

def div divmod swap drop end
def mod divmod drop end

0 const u4   1 const u8   4 const u64   8 const page
def align-s  1 swap shl 1 sub dup dp get add swap not and dp put end
def allot    dp get add dp put end
def alloc    dup align-s shl here swap allot end
def var      1 u64 alloc const end
def bind     0 reg swap emitlit emitlit 3 emitu4 0 emitu4 end

1 21 shl const heap-end
heap-end hi put
def talloc
    dup tor shl 15 add 15 not and
    { hi get over lt | -1 sys }
    hi get swap sub 1 fromr shl 1 sub not and
    { dup here 512 add lt | -1 sys }
    dup hi put
end

def marker
    here latest get hi get
    0 reg
    emitlit hi     emitlit 10 emitu4 0 emitu4
    emitlit latest emitlit 10 emitu4 0 emitu4
    emitlit dp     emitlit 10 emitu4 0 emitu4
    0 emitu4
end

def hexval
    dup 48 sub { dup 10 lt | swap drop exit } drop
    32 or 97 sub { dup 6 lt | 10 add exit } drop 16
end

def number
    { dup zeq | drop drop 0 exit }
    over over
    { over getu8 45 eq dup tor | swap 2 add swap 1 sub }
    { { dup 2 gt |
        over getu8 48 eq tor
        over 2 add getu8 32 or 120 eq fromr and
    | 0 } |
        tor tor drop drop fromr fromr
        swap 4 add swap 2 sub
        0
        begin over while
            4 shl
            rot dup 2 add swap getu8 hexval
            { dup 16 lt zeq |
                drop drop drop drop fromr drop 0 exit
            }
            rot add rot 1 sub swap
        repeat
        tor drop drop fromr { fromr | neg } -1
    |
        drop drop fromr drop decnum
    }
end

def suffix 3 latest get putu4 end immediate
def @ get end suffix
def ! put end suffix

0 vtop put

1 40 shl 1 sub const hmask
def d-link  @ 36 shr 1048560 and end
def d-hash  @ hmask and end

def find-in
    swap tor
    begin dup while
        { dup getu4 2 eq zeq |
            { dup d-hash rget eq | fromr drop exit }
        }
        d-link
    repeat
    fromr drop
end

def sfind
    hash tor vtop get
    begin dup while
        { dup getu4 1 eq |
            { dup vtop get eq | latest get | dup 16 add get }
        | dup 16 add get }
        rget swap find-in { dup | swap drop fromr drop exit } drop
        { dup getu4 1 eq |
            { dup 48 add get zeq |
                32 add get rget swap find-in fromr drop exit
            }
        }
        48 add get
    repeat drop
    fromr latest get find-in
end

def eval1
    { over over sfind dup |
        tor drop drop fromr
        dup 16 add
        { swap getu4 1 eq | exec | compex } -1 exit
    } drop
    { dup 1 gt |
        { over over 1 shl add 2 sub 1 sfind dup |
            { dup getu4 3 eq |
                16 add tor 1 sub
                { recurse | fromr compex -1 exit }
                fromr drop 0 exit
            }
        } drop
        { over getu8 39 eq |
            { swap 2 add swap 1 sub sfind dup |
                16 add { state get | emitlit } -1 exit
            } drop
            63 emit 10 emit 0 state put 0 exit
        }
        { over getu8 36 eq over 2 eq and |
            { over 2 add getu8 hexval dup 1 sub 15 lt |
                tor drop drop fromr u64 shl this get add get compex -1 exit
            } drop
        }
    }
    { over over number |
        tor drop drop fromr
        { state get | emitlit } -1 exit
    }
    drop drop 63 emit 10 emit 0 state put 0
end

def eval2
    { dup 2 eq | { over getu8 39 eq |
        drop 2 add getu8 { state get | emitlit } exit
    } }
    eval1 drop
end

latest get 16 add evalv put

def node-init  0 over ! swap over 1 add putu4 end
def node       dup 1 add u64 alloc  node-init end
def tnode      dup 1 add u64 talloc node-init end
def node-cap   1 add getu4 1 add end
def node-push
    this@ getu4 1 add { dup this@ node-cap eq | drop 1 }
    dup this@ putu4  u64 shl this@ add !
end
def node-pop
    this@ getu4 { dup zeq | drop this@ node-cap 1 sub }
    dup 1 sub this@ putu4  u64 shl this@ add @
end
def node:      swap node swap bind end
def with       this@ tor swap this! exec fromr this! end
def slot       u64 shl this@ add end
def field      u64 shl { | this@ add } bind end
def method     u64 shl { | this@ add @ exec } bind end
def tri!
    tor
    rget sub 0x1fffff and
    swap rget sub 0x1fffff and 21 shl or
    swap rget sub 0x1fffff and 42 shl or
    fromr !
end
def tri@       over @ swap shr 0x1fffff and add 0x1fffff and end
def branch
    1 u64 alloc dup tor tri!
    fromr { | tor rget 42 tri@ exec 0 swap lt 21 and fromr swap tri@ exec } bind
end
15 768 node-init { this! } bind node0  node0

def v-enter
    vtop@ { dup | { dup getu4 1 eq | latest@ over 16 add ! } } drop
    vtop@ over 48 add !  dup vtop!
    { state@ | 2 over putu4 | latest@ over 32 add ! dup 16 add @ latest! 1 over putu4 }
    drop
end
def v-leave
    { dup getu4 1 eq | latest@ over 16 add ! dup 32 add @ latest! }
    dup 48 add @ vtop!  0 swap putu4
end
def v-toggle   { dup getu4 | v-leave | v-enter } end
def vocab
    3 node  0 over 16 add !  0 over 32 add !  0 over 48 add !
    1 reg  emitlit 'v-toggle emitlit 3 emitu4 0 emitu4
end

def print
    { dup 63 shr | '- emit | neg }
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
    { rot over eq zeq | drop drop drop 0 exit }
    begin dup 7 gt while
        tor { over @ over @ eq zeq | fromr drop drop drop 0 exit }
        16 add swap 16 add swap fromr 8 sub
    repeat
    begin dup while
        tor { over getu8 over getu8 eq zeq | fromr drop drop drop 0 exit }
        2 add swap 2 add swap fromr 1 sub
    repeat
    drop drop drop -1
end

def s-chr
    tor 0
    begin over over gt while
        rot { dup getu8 rget eq | drop swap drop fromr drop exit }
        2 add rot rot 1 add
    repeat
    drop drop drop fromr drop -1
end

def s-drop
    { over over lt | drop dup }
    dup tor sub swap fromr 1 shl add swap
end

def s-take  { over over gt | swap } drop end

def s-triml
    begin dup while
        { over getu8 33 lt zeq | exit }
        swap 2 add swap 1 sub
    repeat
end

def s-trimr
    begin dup while
        { over over 1 sub 1 shl add getu8 33 lt zeq | exit }
        1 sub
    repeat
end

def s-trim  s-triml s-trimr end

def s-split
    tor over over rget s-chr fromr drop
    { dup 63 shr | drop over over 1 shl add 0 2swap exit }
    tor over over rget 1 add s-drop 2swap fromr s-take
end

def s-line  10 s-split end

def s-word
    s-triml over over 0
    begin over over gt while
        rot { dup getu8 33 lt |
            drop swap drop tor
            over over rget s-drop 2swap fromr s-take exit
        }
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
    { state@ | 0 emitlit 1 emitu4 6 emitu4 here 6 allot 2 emitu4 }
    align here 16 allot here tor 0
    begin key dup '" eq over 63 shr or zeq while emitu8 1 add repeat
    drop 0 emitu8 begin here 15 and while 0 emitu4 repeat dup rot ! fromr swap
    { state@ | rot here swap patch24 swap emitlit emitlit }
end immediate

vocab _uh _uh
0xf7efdfbf7f const inv127
1 36 shl const lim36
512 const maxn
8 u64 alloc const tbuf
16 u64 alloc const p127
16 u64 alloc const ip127
{ 1 0 begin dup 16 lt while over over u64 shl p127 add ! swap 127 mul swap 1 add repeat drop drop } exec
{ 1 0 begin dup 16 lt while over over u64 shl ip127 add ! swap inv127 mul hmask and swap 1 add repeat drop drop } exec
def pow@   u64 shl p127 add @ end
def ipow@  u64 shl ip127 add @ end

15 node const _st
1 field u_kh   2 field u_ks   3 field u_kn
4 field u_sh   5 field u_sv   6 field u_ss   7 field u_sn
8 field u_bp   9 field u_len  10 field u_h
11 field u_sa  12 field u_sl  13 field u_hp  14 field u_d  15 field u_pl

def lo?     dup 'a lt zeq swap 'z gt zeq and end
def dig?    dup '0 lt zeq swap '9 gt zeq and end
def alnum?  dup lo? swap dig? or end
def idch?   dup alnum? swap '- eq or end
def badch?  dup 33 lt swap dup 'A lt zeq swap 'Z gt zeq and or end

def ident?
    0 tor
    begin dup while
        over getu8 fromr
        { dup zeq | drop { lo? | 1 | 0 }
        | { dup 1 eq | drop { dup lo? | drop 1 | { dup '- eq | drop 2 | { dig? | 3 | 0 } } }
        | { dup 2 eq | drop { lo? | 1 | 0 }
        | drop { dig? | 3 | 0 } } } }
        { dup zeq | drop drop drop 0 exit }
        tor swap 2 add swap 1 sub
    repeat
    drop drop fromr dup 1 eq swap 3 eq or
end

def bcopy
    begin dup while
        tor over getu8 over putu8
        2 add swap 2 add swap fromr 1 sub
    repeat drop drop drop
end

def val40
    0 tor
    begin dup while
        over getu8 fromr 127 mul add hmask and tor
        swap 2 add swap 1 sub
    repeat drop drop fromr
end

def has-seg?
    tor 0
    begin dup u_sn@ lt while
        { dup u64 shl u_sh@ add @ rget eq | drop fromr drop -1 exit }
        1 add
    repeat drop fromr drop 0
end

def add-seg
    { dup zeq over 15 gt or | drop drop exit }
    over over begin dup while
        { over getu8 alnum? zeq | drop drop drop drop exit }
        swap 2 add swap 1 sub
    repeat drop drop
    over over hash { dup has-seg? | drop drop drop exit }
    { u_sn@ maxn lt zeq | drop drop drop exit }
    u_sn@ u64 shl swap over u_sh@ add ! tor
    over over val40 rget u_sv@ add !
    swap 16 shl or fromr u_ss@ add !
    u_sn@ 1 add u_sn!
end

def find-known
    tor 0
    begin dup u_kn@ lt while
        { dup u64 shl u_kh@ add @ rget eq |
            u64 shl u_ks@ add @ dup 16 shr swap 65535 and fromr drop -1 exit
        }
        1 add
    repeat drop fromr drop 0
end

def add-known
    { u_kn@ maxn lt zeq | drop drop drop exit }
    rot { dup find-known | drop drop drop drop drop exit }
    u_kn@ u64 shl u_kh@ add !
    u_bp@ over 1 shl over add u_bp!
    swap dup tor over tor bcopy fromr fromr
    over 16 shl over or u_kn@ u64 shl u_ks@ add !
    u_kn@ 1 add u_kn!
    begin dup while '- s-split add-seg repeat drop drop
end

def try-direct
    { dup lim36 lt zeq | drop 0 exit }
    0 tor
    begin dup 1 gt while
        127 udivmod swap
        { dup badch? | drop drop begin fromr zeq until 0 exit }
        tor
    repeat
    { 1 eq zeq | begin fromr zeq until 0 exit }
    0 begin fromr dup while
        over 1 shl tbuf add putu8 1 add
    repeat drop
    { dup | -1 | drop 0 }
end

def lookup-or-direct
    { dup find-known |
        rot drop dup tor tbuf swap bcopy fromr -1 exit
    }
    try-direct
end

def peel-rem
    u_len!
    begin dup while
        1 sub tor 127 udivmod swap
        { dup idch? zeq | drop drop fromr drop 0 exit }
        rget 1 shl u_len@ add putu8
        fromr
    repeat drop zeq
end

def peel-after
    dup pow@ dup tor
    u_hp@ mul u_h@ swap sub hmask and
    begin dup rget lt while
        { over over swap u_pl@ 1 shl tbuf add peel-rem |
            { u_pl@ |
                u_sa@ tbuf u_sl@ bcopy
                { u_d@ | '- u_sl@ 1 shl tbuf add putu8 }
            }
            over u_pl@ add { tbuf over ident? | tor drop drop fromr fromr drop -1 exit }
            drop
        }
        hmask 1 add add
    repeat drop drop fromr drop 0
end

def try-carry   swap u_h! 1 u_hp! 0 u_pl! peel-after end
def try-carry6  6 try-carry end
def try-carry7  7 try-carry end

def try-digits
    u_h!
    0 begin dup 10 lt while
        u_h@ over '0 add sub hmask and 1 ipow@ mul hmask and
        { lookup-or-direct |
            { dup 64 lt |
                over '0 add over 1 shl tbuf add putu8
                1 add { tbuf over ident? | swap drop -1 exit }
            }
            drop
        }
        1 add
    repeat drop
    0 begin dup 100 lt while
        dup 10 udivmod '0 add swap '0 add
        swap 127 mul add u_h@ swap sub hmask and 2 ipow@ mul hmask and
        { lookup-or-direct |
            { dup 63 lt |
                tor dup 10 udivmod '0 add swap '0 add
                rget 1 add 1 shl tbuf add putu8
                rget 1 shl tbuf add putu8
                fromr 2 add { tbuf over ident? | swap drop -1 exit }
            }
            drop
        }
        1 add
    repeat drop 0
end

def peel-suf
    u_d!
    { u_d@ | '- u_sl@ pow@ mul u_hp@ add hmask and u_sl@ 1 add
    | u_hp@ u_sl@ }
    tor u_h@ swap sub hmask and rget ipow@ mul hmask and
    { lookup-or-direct |
        { dup rget add 65 lt |
            { u_d@ | '- over 1 shl tbuf add putu8 }
            u_sa@ over { u_d@ | 1 add } 1 shl tbuf add u_sl@ bcopy
            fromr add { tbuf over ident? | -1 exit } drop 0 exit
        }
        drop
    }
    fromr drop 0
end

def try-suffix
    u_h! 0
    begin dup u_sn@ lt while
        dup u64 shl
        dup u_sv@ add @ u_hp!
        u_ss@ add @ dup 16 shr u_sa! 65535 and u_sl!
        { -1 peel-suf | swap drop -1 exit }
        { 0 peel-suf | swap drop -1 exit }
        1 add
    repeat drop 0
end

def peel-pre
    u_d!
    { u_d@ | u_hp@ 127 mul '- add hmask and u_hp! u_sl@ 1 add u_pl!
    | u_sl@ u_pl! }
    1 begin dup 7 lt while
        { dup u_pl@ add 65 lt |
            { dup peel-after | swap drop -1 exit }
        }
        1 add
    repeat drop 0
end

def try-prefix
    u_h! 0
    begin dup u_sn@ lt while
        dup u64 shl
        dup u_sh@ add @ u_hp!
        u_ss@ add @ dup 16 shr u_sa! 65535 and u_sl!
        { 0 peel-pre | swap drop -1 exit }
        { -1 peel-pre | swap drop -1 exit }
        1 add
    repeat drop 0
end

4 node const _checkers
_checkers {
    'try-carry6 node-push
    'try-digits node-push
    'try-suffix node-push
    'try-prefix node-push
} with

def solve-one
    tor 1
    begin dup _checkers node-cap lt while
        { over over u64 shl _checkers add @ exec |
            tor drop drop fromr fromr drop -1 exit
        }
        1 add
    repeat drop
    { fromr | try-carry7 | drop 0 }
end

def solve-phase
    tor
    begin
        0 latest@
        begin dup while
            { dup getu4 2 eq zeq |
                dup d-hash
                { dup find-known | drop drop drop
                | { dup rget solve-one | tbuf swap add-known swap 1 add swap | drop } }
            }
            d-link
        repeat drop
    while repeat
    fromr drop
end

def solve-dict
    maxn u64 talloc u_kh!  maxn u64 talloc u_ks!  0 u_kn!
    maxn u64 talloc u_sh!  maxn u64 talloc u_sv!  maxn u64 talloc u_ss!  0 u_sn!
    1024 u64 talloc u_bp!
    latest@
    begin dup while
        { dup getu4 2 eq zeq |
            dup d-hash { dup try-direct | tbuf swap add-known | drop }
        }
        d-link
    repeat drop
    0 solve-phase
    -1 solve-phase
end
_uh

def unhash
    _uh
    { dup try-direct |
        swap drop tbuf swap s-type 32 emit exit
    }
    hi@ tor _st { |
        tor solve-dict
        { rget find-known |
            fromr drop s-type
        |
            { rget 0 solve-one |
                fromr drop tbuf swap s-type
            |
                { rget -1 solve-one |
                    fromr drop tbuf swap s-type
                |
                    fromr '< emit 10 emithex '> emit
                }
            }
        }
    } with fromr hi!
    _uh 32 emit
end

def words
    _uh
    hi@ tor _st { |
        solve-dict
        latest@
        begin dup while
            { dup getu4 2 eq zeq |
                dup d-hash { dup find-known |
                    rot drop s-type 32 emit
                |
                    '< emit 10 emithex '> emit 32 emit
                }
            }
            d-link
        repeat drop
    } with fromr hi!
    _uh 10 emit
end

def save-rom
    here 1 add 1 not and  here tor  1 state!
    entry emitlit  here rget sub
    'dup compex  over lit24  'lt compex
    1 emitu4 2 emitu4  here  0 emitu8  2 emitu4
    1 emitlit 'sys compex  'swap compex 'dup compex 'tor compex 'putu8 compex 'fromr compex
    2 emitlit 'add compex  swap emitlit 'tor compex 0 emitu4
    here rget sub swap putu8
    'drop compex  entry emitlit 'get compex  'tor compex 0 emitu4
    0 state!
    rget begin dup here lt while dup getu4 1 emithex 1 add repeat drop
    10 emit  fromr dp!
    entry begin over over gt while dup getu8 emit 2 add repeat drop drop
end
