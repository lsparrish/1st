1340047454135bee123f2111f4115d11824116d44b4b4bbb647a18111b411870
13210a011013220a0111f4111b14043321404c83511014041125013210479041
11b8a0a104c111bb012301404493411ae14046f21101110123114044934116e1
40491211ab1101110116140449341210e1404af2111111051100111f14045131
404b425014045131405012132209014044931404f62140435311101405053111
011004111140449314056b241191404493112e140553213200a11404b4313201
a111013202a1132007013200a111013201a1132007051404b434140585211014
058a251210110641405bc2111140449374b4b4b4b1404b43b811014058e250
1321090hhhhjiigqghhghjmmpihhhmmknkrkrkrkrkrkrkrohjkkpjrhhhvkhimh
hjkkpjhihmuhjmhhihhghjltlilhqvvvvvvvvvvsksghhhvhjlthjnhjijgpgkhh
mrpqoknhjkkpjhjmmhihhirpkkrkrkrkrhhghjmjkiolhihgrghhhvkhhhrhjnrn
ikhinohjkkpjhjnqmikhimhhjkkpjhihmuhjnpsihjlthjhjihgpghhvrhhvkssk
skhihgrhjihgqgnhhgoknqgoknhhmrqqhjijgpghhktoknhhirqkohjijgqghhhv
khinqhjkkpjhjnopikhinnhjkkpjhjnkrikhinohjkkpjhjnjqihjksojlhhghjm
vjilhjmiijjhhghjmvjilhjmiijhhhhjkjljhhkhjkjljhjihgknpgkhhkroqgqk
hhjhjkjljhhghjmvjilhhghjkjljhhghjmmpilhhghjmmpilhjmiijjhhghjmmpi
lg3
{ sub    | 4 c 111 b b z }
{ eq     | wsub 110 6 e 4 c z }
{ over   | 7 4 8 6 z }
{ emitu  | 13210 4 7 90 4 111 b 8 a0 a1 z }
{ lit    | 111 wemitu 116 wemitu 13210 4 7 90 4 116 b 8 a0 a6 z }
{ begin  | 13210 90 h11h3230p0q1 z }
{ if     | 111 wemitu 116 wemitu 13210 90 4 116 b 13210 a0 112 wemitu z }
{ then   | 13210 90 6 a6 h11h3230p0q1 z }
{ repeat | 6 110 wlit wlit 112 wemitu 13210 90 6 a6 h11h3230p0q1 z }
{ tok |
    xbegin 111 f 4 13240 a0
        4 123f d xif 5 110 110 0 xthen
        4 1221 e
    xif 5 xrepeat
    13210 90 13100 b 4 7 6
    xbegin wover a2 112 b 111 f 4 13240 a0 4 1221 wsub 12df e xif xrepeat
    5 8 4 7 wsub 111 d 8 6 z }
{ hash |
    111 6
    xbegin 4 xif
        111 wsub 7 wover 92
        4 1240 6 e wover 125b e c 4 c xif 1220 b xthen
        6 4 7 4b4b4b4b4b4b4b 8 wsub b
        6 112 b 6 8
    xrepeat
    5 6 5 1affffffffff c 4 c z }
{ find |
    whash 7 13230 90
    xbegin 4 xif
        4 91 112 weq 4 c xif
            4 116 b 9a 8 4 7 weq xif 8 5 0 xthen
        xthen
        112 b 94 4b4b4b4b
    xrepeat
    8 5 z }
{ reg |
    wtok whash
    13210 90 11f b 11f 4 c c 4 c
    4 1210 b 13210 a0 7
    110 8 4 7 a0
    8 4 7 116 b aa
    8 4 7 a1
    13230 90 114 d 8 4 7 112 b a4
    8 13230 a0 z }
{ def  | 112 wreg 111 13220 a0 z }
{ end  | 110 wemitu 110 13230 90 a1 110 13220 a0 h11h3230p0q1 z }
{ imm  | 111 13230 90 a1 h11h3230p0q1 z }
{ eval |
    wover wover wfind 4 xif
        7 5 5 8 4 1210 b
        6 91 111 weq 13220 90 110 weq 4 c 6 4 c c xif 3 0 xthen
        4 91
        4 119 wsub 112 e xif
            wover 112 b 91 110 weq xif wemitu 111 b 91 wemitu 0 xthen
        xthen
        wover 111 b 91 110 weq xif
            4 112 6 e xif 6 5 wemitu 0 xthen
        xthen
        5 wlit 113 wemitu 0
    xthen 5
    4 111 weq xif
        wover 92 1230 wsub
        4 11a e xif
            7 5 5 8 13220 90 xif wlit xthen 0
        xthen 5
    xthen
    5 5 123f 112 f 11a 112 f 110 13220 a0
    h3230p0h210rh3250q0 z }
{ repl |
    110 13220 a0
    xbegin wtok 4 110 weq xif 5 5 0 xthen 13250 90 3 111 xif xrepeat
    h3230p0h210rh3200q0 z }
xrepl

def word tok end  def emitu4 emitu end  def lit24 lit end
def while if end imm  def exit 0 emitu4 end imm
def prim  0 reg emitu4 0 emitu4 end
3 prim exec   4 prim dup    5 prim drop   6 prim swap
7 prim tor    8 prim fromr  9 0 2 sub sub prim add
9 3 add prim nand  9 4 add prim shr  9 5 add prim lt  9 6 add prim sys
def primw 0 reg swap emitu4 emitu4 0 emitu4 end
9 0 primw get    9 1 primw getu4   9 2 primw getu8
9 1 add 0 primw put  9 1 add 1 primw putu4  9 1 add 2 primw putu8  9 1 add 6 primw patch24
def shl4 dup add dup add dup add dup add end
def immediate 1 2 shl4 3 add shl4 get putu4 end imm

def not    dup nand end
def and    nand not end
def or     not swap not nand end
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
        over over shr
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
def bind     0 reg swap emitlit 0 emitlit emitlit 2 emitu4 end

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
def jump   0 emitlit 'swap compex 2 emitu4 end immediate
def branch
    1 u64 alloc dup tor tri!
    fromr { | tor rget 42 tri@ exec 0 swap lt 21 and fromr swap tri@ jump } bind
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

vocab _boot _boot
1024 const code-start   1470 const code-end
1077 const hexboot-emit-u4  1097 const hexboot-sub  1224 const hexboot-dispatch
var boot-origin  var boot-base
var emit-u4-pc  var sub-pc  var decode-pc  var next-u4-pc  var disp-patch  var exec-patch
var read-hash-pc  var find-word-pc  var outer-loop-pc

def pc      here boot-origin@ sub boot-base@ add end
def op,     'emitu4 bind end   def opw,  { | emitu4 emitu4 } bind end
0 op, exit,  2 op, zbr,   3 op, exec,  4 op, dup,  5 op, drop,  6 op, swap,
7 op, tor,   8 op, fromr, 9 opw, get, 10 opw, put, 11 op, add, 12 op, nand,
13 op, shr, 14 op, lt,   15 op, sys,

def lit,    emitlit end
def shl,    begin dup while dup, add, 1 sub repeat drop end
def key,    1 lit, sys, end         def rget,   fromr, dup, tor, end
def not,    dup, nand, end          def and,    nand, not, end
def @,      0 get, end              def !,      0 put, end
def var@,   lit, @, end             def var!,   lit, !, end

def fwd2,   1 emitu4 2 emitu4 here 0 emitu8 end
def u12,    1 emitu4 3 emitu4 dup 8 shr emitu4 emitu8 end
def u16,    1 emitu4 4 emitu4 dup 8 shr emitu8 emitu8 end
def if,     1 emitu4 3 emitu4 here 0 emitu4 0 emitu8 zbr, end
def if16,   1 emitu4 4 emitu4 here 0 emitu8 0 emitu8 zbr, end
def skip,   0 lit, if, end          def skip16, 0 lit, if16, end
def then,   pc over 1 add putu8  pc 8 shr swap putu4 end
def then16, pc over 2 add putu8  pc 8 shr swap putu8 end
def begin,  pc end                  def again,  0 lit, u12, zbr, end
def again16, 0 lit, u16, zbr, end
def while,  if, swap end            def repeat, again, then, end
def call,   u12, exec, end          def call16, u16, exec, end
def sub,    hexboot-sub call, end   def emit-u4, hexboot-emit-u4 call, end
def case,   dup, lit, sub, if, end  def in-av?, dup, 'a lit, sub, 22 lit, lt, end

def emit-hexboot-stub
    here tor
    code-start lit, dup, tor, dup,
    here rget sub  drop,
        dup, code-end lit, lt, fwd2, zbr,
        key,
        dup, 5 lit, shr, over lit, zbr,
        dup, 6 lit, shr, dup, 3 shl, add, add,
        swap, dup, tor, 1 put, fromr, 1 lit, add,
        dup, swap lit, tor,
    here rget sub swap putu8  exit,
    rget begin dup here lt while dup getu4 1 emithex 1 add repeat
    drop 10 emit  fromr dp!
end

def emit-hexboot-body
    here boot-origin!  code-start boot-base!
    dp var!,  0 lit, state var!,
    begin,
        key, dup, 1 lit, add, if16,
            here 2 add disp-patch!  0 u16, exec,
            drop, swap again16,
    then16, drop, exit,

    pc emit-u4-pc!
        dp lit, dup, tor, @, dup, 1 lit, add, fromr, !, 1 put, exit,

    pc sub-pc!
        dup, nand, 1 lit, add, add, exit,

    pc decode-pc!
        '0 lit, sub-pc@ call16, dup, 10 lit, lt, if16, 0 lit, 1 lit, exit, then16,
        49 lit, sub-pc@ call16, dup, 6 lit, lt, if16, 10 lit, add, 0 lit, 1 lit, exit, then16,
        6 lit, sub-pc@ call16, dup, 16 lit, lt, if16, 1 lit, 1 lit, exit, then16,
        drop, 0 lit, exit,

    pc next-u4-pc!
        begin, key, decode-pc@ call16, u16, zbr, drop, exit,

    disp-patch@ then16,
        decode-pc@ call16, if16,
            state var@, sub-pc@ call16, if16,
                emit-u4-pc@ call16, 1 lit, exit,
            then16,
            here 2 add exec-patch!  0 u16, exec,  1 lit, exit,
        then16, 0 lit, exit,

    exec-patch@ then16,
        dup, 1 lit, sub-pc@ call16, if16,
            dup, 9 lit, sub-pc@ call16, 2 lit, lt, if16,
                entry lit, 1 put,  next-u4-pc@ call16, entry 1 add lit, 1 put,
                0 lit, entry 2 add lit, 1 put,  entry lit, tor, exit,
            then16,
            entry lit, 1 put,  0 lit, entry 1 add lit, 1 put,  entry lit, tor, exit,
        then16,
        drop, next-u4-pc@ call16,
        dup, if16, skip16, swap then16, drop, 16 lit, then16,
        0 lit, swap,
        begin, dup, if16,
            1 lit, sub-pc@ call16, tor,  4 shl,  next-u4-pc@ call16, add,  fromr,
            swap again16,
        then16, drop, exit,
end

def emit-read-hash
    pc read-hash-pc!  1 lit, swap,
    begin, swap, dup, tor, 7 shl, fromr, sub, add,  key, in-av?, while, repeat,
    drop, hmask lit, and, exit,
end

def emit-find-word
    pc find-word-pc!  key, read-hash-pc@ call, tor, latest var@,
    begin, dup, 6 lit, add, 10 get, rget, sub, while, 2 lit, add, 4 get, 4 shl, repeat,
    fromr, drop, 16 lit, add, exit,
end

def emit-open-header
    read-hash-pc@ call,
    dp var@, 15 lit, add, 15 lit, not, and,  dup, 16 lit, add, dp var!,  tor,
    0 lit, rget, !,  rget, 6 lit, add, 10 put,
    latest var@, 4 lit, shr, rget, 2 lit, add, 4 put,  fromr, latest var!,
end

def emit-body-loop
    begin, tor
        key, 'z case, 'w case, 'x case,
        hexboot-dispatch call, drop, rget again,
    then, drop, find-word-pc@ call, exec, rget again,
    then, drop, find-word-pc@ call, 1 lit, emit-u4, 4 lit, emit-u4,
          dp lit, dup, tor, @, dup, 4 lit, add, fromr, !, 4 put, 3 lit, emit-u4, rget again,
    then, drop, 0 lit, emit-u4, fromr drop outer-loop-pc@ again,
end

def emit-gvboot
    here boot-origin!  code-end boot-base!  1 lit, state var!,
    skip, emit-read-hash emit-find-word then,
    pc outer-loop-pc!
        key, dup, 1 lit, add, if, 'x case, in-av?, if,
            emit-open-header emit-body-loop
        then, drop, outer-loop-pc@ again,
        then, drop, find-word-pc@ call, exec, outer-loop-pc@ again,
        then, drop, exit,
end
_boot

def gvboot
    _boot
    here tor emit-gvboot
    s" 1321090" s-type
    boot-origin@ 7
    begin over here lt while
        over getu4 'g add emit
        1 add { dup 64 eq | drop 10 emit 0 }
        swap 1 add swap
    repeat
    '3 emit 10 emit drop drop
    fromr dp!
    _boot
end

def hexboot
    _boot
    emit-hexboot-stub
    here tor emit-hexboot-body
    boot-origin@ 0
    begin over here lt while
        over getu4 1 emithex
        1 add { dup 64 eq | drop 10 emit 0 }
        swap 1 add swap
    repeat
    { 0 eq not | 10 emit } drop
    fromr dp!
    _boot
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
