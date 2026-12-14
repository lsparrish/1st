1340057545135bec123fd111f5115b118d5116b5595959996573181119511870
13210301101322030111f51119140433d1404c8e4110140411d4013210572051
1198303105a1119901230140449e511ac14046fd11011101231140449e5116c1
40491d11a91101110116140449e51210c1404afd111111041100111f140451e1
404b4d40140451e140501d1322020140449e1404f6d140435e1110140505e111
011005111140449e14056bd5112140449e112c140553d13200311404b4e13201
311101320231132007013200311101320131132007041404b4e5140585d11014
058ad41210110651405bcd111140449e7595959591404b4e9811014058ed40
1321020hhhhjiigjghhghjmmpthhhmmlnlplplplplplplpohjkkpuphhhvlhimh
hjkkpuhihmshjmhhthhghjltltkhqvvvvvvvvvvqlqghhhvhjlthunhjijgiglhh
mpiqolnhjkkpuhjmmhthhipiklplplplphhghjmjktokhihgpghhhvlhhhphjnrn
tlhinohjkkpuhjnqmtlhimhhjkkpuhihmshjnpsthjlthuhjihgighhvphhvlqql
qlhihgphjihgjgnhhgolnjgolnhhmpjqhjijgighhkrolnhhipjkohjijgjghhhv
lhinqhjkkpuhjnoptlhinnhjkkpuhjnkrtlhinohjkkpuhjnjqthjksoukhhghjm
vjtkhjmiiuuhhghjmvjtkhjmiiuhhhhjkjluhhkhjkjluhjihglniglhhkpojgjk
hhuhjkjluhhghjmvjtkhhghjkjluhhghjmmptkhhghjmmptkhjmiiuuhhghjmmpt
kge
{ sub    | 5 a 111 9 9 z }
{ eq     | wsub 110 6 c 5 a z }
{ over   | 7 5 8 6 z }
{ dp     | 13210 z }
{ bump   | wdp 5 7 20 5 7 9 8 6 8 30 z }
{ put    | 111 wbump 31 z }
{ lit    | 111 wput 116 wput 116 wbump 36 z }
{ begin  | wdp 20 h11h3230i0j1 z }
{ if     | 111 wput 116 wput 116 wbump 11d wput z }
{ then   | wdp 20 6 36 h11h3230i0j1 z }
{ repeat | 6 110 wlit wlit 11d wput wdp 20 6 36 h11h3230i0j1 z }
{ tok |
    xbegin 111 f 5 13240 30
        5 123f b xif 4 110 110 0 xthen
        5 1221 c
    xif 4 xrepeat
    wdp 20 13100 9 5 7 6
    xbegin wover 32 112 9 111 f 5 13240 30 5 1221 wsub 12df c xif xrepeat
    4 8 5 7 wsub 111 b 8 6 z }
{ hash |
    111 6
    xbegin 5 xif
        111 wsub 7 wover 22
        5 1240 6 c wover 125b c a 5 a xif 1220 9 xthen
        6 5 7 59595959595959 8 wsub 9
        6 112 9 6 8
    xrepeat
    4 6 4 1affffffffff a 5 a z }
{ find |
    whash 7 13230 20
    xbegin 5 xif
        5 21 112 weq 5 a xif
            5 116 9 2a 8 5 7 weq xif 8 4 0 xthen
        xthen
        112 9 24 59595959
    xrepeat
    8 4 z }
{ reg |
    wtok whash
    wdp 20 11f 9 11f 5 a a 5 a
    5 1210 9 wdp 30 7
    110 8 5 7 30
    8 5 7 116 9 3a
    8 5 7 31
    13230 20 114 b 8 5 7 112 9 34
    8 13230 30 z }
{ def  | 112 wreg 111 13220 30 z }
{ end  | 110 wput 110 13230 20 31 110 13220 30 h11h3230i0j1 z }
{ imm  | 111 13230 20 31 h11h3230i0j1 z }
{ eval |
    wover wover wfind 5 xif
        7 4 4 8 5 1210 9
        6 21 111 weq 13220 20 110 weq 5 a 6 5 a a xif e 0 xthen
        5 21
        5 112 wsub 112 c xif
            wover 112 9 21 110 weq xif wput 111 9 21 wput 0 xthen
        xthen
        wover 111 9 21 110 weq xif
            5 113 6 c xif 6 4 wput 0 xthen
        xthen
        4 wlit 11e wput 0
    xthen 4
    5 111 weq xif
        wover 22 1230 wsub
        5 11a c xif
            7 4 4 8 13220 20 xif wlit xthen 0
        xthen 4
    xthen
    4 4 123f 112 f 11a 112 f 110 13220 30
    h3230i0h210ph3250j0 z }
{ repl |
    110 13220 30
    xbegin wtok 5 110 weq xif 4 4 0 xthen 13250 20 e 111 xif xrepeat
    h3230i0h210ph3200j0 z }
xrepl

def word tok end  def writeu4 put end  def lit24 lit end
def while if end imm  def exit 0 writeu4 end imm
def prim  0 reg writeu4 0 writeu4 end
4 prim drop   5 prim dup    6 prim swap   7 prim tor    8 prim fromr
9 prim add    9 1 add prim nand  9 2 add prim shr  9 3 add prim lt
9 5 add prim exec  9 6 add prim sys
def primw 0 reg swap writeu4 writeu4 0 writeu4 end
2 0 primw get    2 1 primw getu4   2 2 primw getu8
3 0 primw put    3 1 primw putu4   3 2 primw putu8   3 6 primw patch24   3 9 1 add primw putu40
def shl4 dup add dup add dup add dup add end
def not    dup nand end
def and    nand not end
def or     not swap not nand end
def rename word find 6 add word hash swap putu40 end
rename imm immediate
def entry  2 shl4 shl4 end
def dp     2 shl4 1 add shl4 end
def state  2 shl4 2 add shl4 end
def latest 2 shl4 3 add shl4 end
def evalv  2 shl4 5 add shl4 end

def {  dp get state get 0 eq 4 and 1 state put end immediate
def |
    begin dup 4 eq while exit repeat
    begin dup 1 eq while drop 1 writeu4 1 writeu4 0 writeu4 1 writeu4 6 writeu4 dp get dup 6 add dp put 9 4 add writeu4 swap dp get swap patch24 2 exit repeat
    drop
    begin dp get eq while 1 writeu4 1 writeu4 0 writeu4 1 writeu4 6 writeu4 dp get dup 6 add dp put 9 4 add writeu4 dp get 3 exit repeat
    1 writeu4 6 writeu4 dp get dup 6 add dp put 9 4 add writeu4 1
end immediate
def }
    begin dup 4 eq while drop 0 writeu4 0 state put exit repeat
    begin dup 3 eq while drop 0 writeu4 swap dp get swap patch24 lit24 exit repeat
    drop dp get swap patch24
end immediate

def compex
    { state get 0 eq |
        exec exit
    |
        dup getu4
        { dup 2 sub 2 lt |
            { over 2 add getu4 0 eq |
                writeu4 1 add getu4 writeu4 exit
            }
            drop lit24 9 5 add writeu4 exit
        }
        { over 1 add getu4 0 eq |
            { dup 3 swap lt | swap drop writeu4 exit }
        }
        drop lit24 9 5 add writeu4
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
def until  lit24 13 writeu4 end immediate
def again  0 lit24 lit24 13 writeu4 end immediate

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

def writelit
    1 writeu4
    4 begin { dup 64 lt |
        over over shr
    | 0 } while
        4 add
    repeat
    dup 2 shr writeu4
    begin dup while
        4 sub tor dup rget shr writeu4 fromr
    repeat
    drop drop
end

def here   dp get end
def const  0 reg writelit 0 writeu4 end

576 const lastc
608 const hi
624 const this
640 const vtop

def recurse latest get 16 add writelit 14 writeu4 end immediate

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
def bind     0 reg swap writelit 0 writelit writelit 13 writeu4 end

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
    writelit hi     writelit 3 writeu4 0 writeu4
    writelit latest writelit 3 writeu4 0 writeu4
    writelit dp     writelit 3 writeu4 0 writeu4
    0 writeu4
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
                16 add { state get | writelit } -1 exit
            } drop
            63 emit 10 emit 0 state put 0 exit
        }
        { over getu8 126 eq |
            { swap 2 add swap 1 sub sfind dup |
                dup 16 add
                { swap getu4 1 eq | compex | exec } -1 exit
            } drop
            63 emit 10 emit 0 state put 0 exit
        }
        { over getu8 36 eq over 2 eq and |
            { over 2 add getu8 hexval dup 1 sub this get 1 add getu4 lt |
                u64 shl this get add get
                { dup | tor drop drop fromr compex -1 exit }
            } drop
            drop drop 63 emit 10 emit 0 state put 0 exit
        }
    }
    { over over number |
        tor drop drop fromr
        { state get | writelit } -1 exit
    }
    drop drop 63 emit 10 emit 0 state put 0
end

def eval2
    { dup 2 eq | { over getu8 39 eq |
        drop 2 add getu8 { state get | writelit } exit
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
def jump   0 writelit 'swap compex 13 writeu4 end immediate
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
    1 reg  writelit 'v-toggle writelit 14 writeu4 0 writeu4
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

def writeu8 dup 4 shr writeu4 writeu4 end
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
    begin dup while over getu8 writeu8 swap 2 add swap 1 sub repeat
    drop drop 0 writeu8 begin here 15 and while 0 writeu4 repeat fromr
end

def s"
    { state@ | 0 writelit 1 writeu4 6 writeu4 here 6 allot 13 writeu4 }
    align here 16 allot here tor 0
    begin key dup '" eq over 63 shr or zeq while writeu8 1 add repeat
    drop 0 writeu8 begin here 15 and while 0 writeu4 repeat dup rot ! fromr swap
    { state@ | rot here swap patch24 swap writelit writelit }
end immediate

vocab _unhash _unhash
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

var known-hashes   var known-strs   var known-count
var seg-hashes   var seg-vals   var seg-strs   var seg-count
var cand-hashes   var cand-strs   var cand-count
var cand-h   var cand-a   var cand-l   var seg-h   var seg-v
var buf-ptr   var peel-dst   var target-hash
var seg-addr   var seg-len   var part-hash   var with-dash   var prefix-len

def lo?     'a sub 26 lt end
def dig?    '0 sub 10 lt end
def alnum?  dup lo? swap dig? or end
def idch?   dup alnum? swap '- eq or end
def badch?  dup 33 lt swap 'A sub 26 lt or end

def ident?
    0 tor
    begin dup while
        over getu8 fromr
        { dup zeq | drop { dup lo? | drop 1 | { badch? | 0 | 2 } }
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
    begin dup seg-count@ lt while
        { dup u64 shl seg-hashes@ add @ rget eq | drop fromr drop -1 exit }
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
    { seg-count@ maxn lt zeq | drop drop drop exit }
    seg-count@ u64 shl swap over seg-hashes@ add ! tor
    over over val40 rget seg-vals@ add !
    swap 16 shl or fromr seg-strs@ add !
    seg-count@ 1 add seg-count!
end

def find-known
    tor 0
    begin dup known-count@ lt while
        { dup u64 shl known-hashes@ add @ rget eq |
            u64 shl known-strs@ add @ dup 16 shr swap 65535 and fromr drop -1 exit
        }
        1 add
    repeat drop fromr drop 0
end

def add-known
    { known-count@ maxn lt zeq | drop drop drop exit }
    rot { dup find-known | drop drop drop drop drop exit }
    known-count@ u64 shl known-hashes@ add !
    buf-ptr@ over 1 shl over add buf-ptr!
    swap dup tor over tor bcopy fromr fromr
    over 16 shl over or known-count@ u64 shl known-strs@ add !
    known-count@ 1 add known-count!
    { dup 1 gt | { over getu8 lo? zeq | swap 2 add swap 1 sub } }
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
    peel-dst!
    begin dup while
        1 sub tor 127 udivmod swap
        { dup idch? zeq |
            { rget prefix-len@ or zeq over badch? zeq and zeq |
                drop drop fromr drop 0 exit
            }
        }
        rget 1 shl peel-dst@ add putu8
        fromr
    repeat drop zeq
end

def peel-after
    dup pow@ dup tor
    part-hash@ mul target-hash@ swap sub hmask and
    begin dup rget lt while
        { over over swap prefix-len@ 1 shl tbuf add peel-rem |
            { prefix-len@ |
                seg-addr@ tbuf seg-len@ bcopy
                { with-dash@ | '- seg-len@ 1 shl tbuf add putu8 }
            }
            over prefix-len@ add { tbuf over ident? | tor drop drop fromr fromr drop -1 exit }
            drop
        }
        hmask 1 add add
    repeat drop drop fromr drop 0
end

def try-carry   swap target-hash! 1 part-hash! 0 prefix-len! peel-after end
def try-carry6  6 try-carry end
def try-carry7  7 try-carry end

def try-digits
    target-hash!
    0 begin dup 10 lt while
        target-hash@ over '0 add sub hmask and 1 ipow@ mul hmask and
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
        swap 127 mul add target-hash@ swap sub hmask and 2 ipow@ mul hmask and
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
    with-dash!
    { with-dash@ | '- seg-len@ pow@ mul part-hash@ add hmask and seg-len@ 1 add
    | part-hash@ seg-len@ }
    tor target-hash@ swap sub hmask and rget ipow@ mul hmask and
    { lookup-or-direct |
        { dup rget add 65 lt |
            { with-dash@ | '- over 1 shl tbuf add putu8 }
            seg-addr@ over { with-dash@ | 1 add } 1 shl tbuf add seg-len@ bcopy
            fromr add { tbuf over ident? | -1 exit } drop 0 exit
        }
        drop
    }
    fromr drop 0
end

def try-suffix
    target-hash! 0
    begin dup seg-count@ lt while
        dup u64 shl
        dup seg-vals@ add @ part-hash!
        seg-strs@ add @ dup 16 shr seg-addr! 65535 and seg-len!
        { -1 peel-suf | swap drop -1 exit }
        { 0 peel-suf | swap drop -1 exit }
        1 add
    repeat drop 0
end

def peel-pre
    with-dash!
    { with-dash@ | part-hash@ 127 mul '- add hmask and part-hash! seg-len@ 1 add prefix-len!
    | seg-len@ prefix-len! }
    1 begin dup 7 lt while
        { dup prefix-len@ add 65 lt |
            { dup peel-after | swap drop -1 exit }
        }
        1 add
    repeat drop 0
end

def try-prefix
    target-hash! 0
    begin dup seg-count@ lt while
        dup u64 shl
        dup seg-hashes@ add @ part-hash!
        seg-strs@ add @ dup 16 shr seg-addr! 65535 and seg-len!
        { 0 peel-pre | swap drop -1 exit }
        { -1 peel-pre | swap drop -1 exit }
        1 add
    repeat drop 0
end

4 node const _checkers
_checkers {
    'try-carry6 node-push
    'try-suffix node-push
    'try-prefix node-push
    'try-digits node-push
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
            dup d-hash
            { dup find-known | drop drop drop
            | { dup rget solve-one | tbuf swap add-known swap 1 add swap | drop } }
            d-link
        repeat drop
    while repeat
    fromr drop
end

def add-cand
    { cand-count@ maxn lt zeq | drop drop drop exit }
    rot cand-count@ u64 shl cand-hashes@ add !
    buf-ptr@ over 1 shl over add buf-ptr!
    swap dup tor over tor bcopy fromr fromr
    swap 16 shl or cand-count@ u64 shl cand-strs@ add !
    cand-count@ 1 add cand-count!
end

def collect-carry7
    target-hash! 1 part-hash! 0 prefix-len!
    7 pow@ dup tor
    target-hash@ swap sub hmask and
    begin dup rget lt while
        { dup 7 tbuf peel-rem |
            { tbuf 7 ident? | target-hash@ tbuf 7 add-cand }
        }
        hmask 1 add add
    repeat drop fromr drop
end

def try-corrob-word
    target-hash!
    seg-v@ part-hash!
    { -1 peel-suf | -1 exit }
    { 0 peel-suf | -1 exit }
    seg-h@ part-hash!
    { 0 peel-pre | -1 exit }
    { -1 peel-pre | -1 exit }
    0
end

def corroborate-seg
    { dup 2 lt | drop drop 0 exit }
    over over begin dup while
        { over getu8 alnum? zeq | drop drop drop drop 0 exit }
        swap 2 add swap 1 sub
    repeat drop drop
    seg-len! seg-addr!
    seg-addr@ seg-len@ hash seg-h!
    seg-addr@ seg-len@ val40 seg-v!
    latest@
    begin dup while
        { dup getu4 2 eq zeq |
            dup d-hash
            { dup cand-h@ eq | drop
            | { dup find-known | drop drop drop
              | { dup try-corrob-word |
                  tbuf swap add-known
                  cand-h@ cand-a@ cand-l@ add-known
                  drop -1 exit
              | drop } } }
        }
        d-link
    repeat drop 0
end

def corroborate
    0 tor 0
    begin dup cand-count@ lt while
        dup u64 shl
        dup cand-hashes@ add @ cand-h!
        cand-strs@ add @ dup 16 shr cand-a! 65535 and cand-l!
        { cand-h@ find-known | drop drop
        |
            cand-a@ cand-l@
            { dup 1 gt | { over getu8 lo? zeq | swap 2 add swap 1 sub } }
            begin dup while
                { '- s-split corroborate-seg | drop drop fromr 1 add tor 0 0 }
            repeat drop drop
        }
        1 add
    repeat drop fromr
end

def promote-unique
    0 begin dup cand-count@ lt while
        dup u64 shl
        dup cand-hashes@ add @ cand-h!
        cand-strs@ add @ dup 16 shr cand-a! 65535 and cand-l!
        { cand-h@ find-known | drop drop
        |
            { cand-a@ getu8 lo? |
                0 0 begin dup cand-count@ lt while
                    { dup u64 shl cand-hashes@ add @ cand-h@ eq | swap 1 add swap }
                    1 add
                repeat drop
                { 1 eq | cand-h@ cand-a@ cand-l@ add-known }
            }
        }
        1 add
    repeat drop
end

def solve-spec
    0 cand-count!
    latest@
    begin dup while
        { dup getu4 2 eq zeq |
            dup d-hash
            { dup find-known | drop drop drop
            | collect-carry7 }
        }
        d-link
    repeat drop
    corroborate
end

def solve-dict
    maxn u64 talloc known-hashes!  maxn u64 talloc known-strs!  0 known-count!
    maxn u64 talloc seg-hashes!  maxn u64 talloc seg-vals!  maxn u64 talloc seg-strs!  0 seg-count!
    maxn u64 talloc cand-hashes!  maxn u64 talloc cand-strs!  0 cand-count!
    2048 u64 talloc buf-ptr!
    latest@
    begin dup while
        dup d-hash { dup try-direct | tbuf swap add-known | drop }
        d-link
    repeat drop
    begin
        0 solve-phase
        solve-spec
    while repeat
    promote-unique
    0 solve-phase
end

def write-entry
    align { here 0x100000 lt zeq | 0 sys }
    swap 60 shl latest@ 4 shr 40 shl or or
    here dup 16 add dp !
    dup tor ! fromr latest!
end

def has-hash?
    latest@ begin dup while
        { over over d-hash eq | drop drop -1 exit }
        d-link
    repeat drop drop 0
end

def add-stubs
    { dup 6 gt |
        5 begin over over gt while
            tor over rget hash
            { dup has-hash? zeq | 2 swap write-entry 0 writeu4 | drop }
            fromr 5 add
        repeat drop
    }
    drop drop
end

def reg-hook
    word over over add-stubs hash write-entry
end
1 'reg putu4  1 'reg 1 add putu4  0 'reg 2 add putu4
1 'reg 3 add putu4  6 'reg 4 add putu4
'reg-hook 'reg 5 add patch24  13 'reg 11 add putu4
_unhash
{ | word _unhash add-stubs _unhash } exec immediate

def unhash
    _unhash
    { dup try-direct |
        swap drop tbuf swap s-type 32 emit exit
    }
    hi@ tor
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
    fromr hi!
    _unhash 32 emit
end

def words
    _unhash
    hi@ tor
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
    fromr hi!
    _unhash 10 emit
end

vocab _boot _boot
1024 const code-start   1470 const code-end
1077 const hexboot-write-u4  1097 const hexboot-sub  1224 const hexboot-dispatch
var boot-origin  var boot-base
var write-u4-pc  var sub-pc  var decode-pc  var next-u4-pc  var disp-patch  var exec-patch
var read-hash-pc  var find-word-pc  var outer-loop-pc

def pc      here boot-origin@ sub boot-base@ add end
def op,     'writeu4 bind end   def opw,  { | writeu4 writeu4 } bind end
0 op, exit,  2 opw, get,  3 opw, put,  4 op, drop, 5 op, dup,   6 op, swap,
7 op, tor,   8 op, fromr, 9 op, add,  10 op, nand, 11 op, shr, 12 op, lt,
13 op, zbr, 14 op, exec, 15 op, sys,

def lit,    writelit end
def shl,    begin dup while dup, add, 1 sub repeat drop end
def key,    1 lit, sys, end         def rget,   fromr, dup, tor, end
def not,    dup, nand, end          def and,    nand, not, end
def @,      0 get, end              def !,      0 put, end
def var@,   lit, @, end             def var!,   lit, !, end

def fwd2,   1 writeu4 2 writeu4 here 0 writeu8 end
def u12,    1 writeu4 3 writeu4 dup 8 shr writeu4 writeu8 end
def u16,    1 writeu4 4 writeu4 dup 8 shr writeu8 writeu8 end
def if,     1 writeu4 3 writeu4 here 0 writeu4 0 writeu8 zbr, end
def if16,   1 writeu4 4 writeu4 here 0 writeu8 0 writeu8 zbr, end
def skip,   0 lit, if, end          def skip16, 0 lit, if16, end
def then,   pc over 1 add putu8  pc 8 shr swap putu4 end
def then16, pc over 2 add putu8  pc 8 shr swap putu8 end
def begin,  pc end                  def again,  0 lit, u12, zbr, end
def again16, 0 lit, u16, zbr, end
def while,  if, swap end            def repeat, again, then, end
def call,   u12, exec, end          def call16, u16, exec, end
def sub,    hexboot-sub call, end   def write-u4, hexboot-write-u4 call, end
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

def write-hexboot-body
    here boot-origin!  code-start boot-base!
    dp var!,  0 lit, state var!,
    begin,
        key, dup, 1 lit, add, if16,
            here 2 add disp-patch!  0 u16, exec,
            drop, swap again16,
    then16, drop, exit,

    pc write-u4-pc!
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
                write-u4-pc@ call16, 1 lit, exit,
            then16,
            here 2 add exec-patch!  0 u16, exec,  1 lit, exit,
        then16, 0 lit, exit,

    exec-patch@ then16,
        dup, 1 lit, sub-pc@ call16, if16,
            dup, 2 lit, sub-pc@ call16, 2 lit, lt, if16,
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

def write-read-hash
    pc read-hash-pc!  1 lit, swap,
    begin, swap, dup, tor, 7 shl, fromr, sub, add,  key, in-av?, while, repeat,
    drop, hmask lit, and, exit,
end

def write-find-word
    pc find-word-pc!  key, read-hash-pc@ call, tor, latest var@,
    begin, dup, 6 lit, add, 10 get, rget, sub, while, 2 lit, add, 4 get, 4 shl, repeat,
    fromr, drop, 16 lit, add, exit,
end

def write-open-header
    read-hash-pc@ call,
    dp var@, 15 lit, add, 15 lit, not, and,  dup, 16 lit, add, dp var!,  tor,
    0 lit, rget, !,  rget, 6 lit, add, 10 put,
    latest var@, 4 lit, shr, rget, 2 lit, add, 4 put,  fromr, latest var!,
end

def write-body-loop
    begin, tor
        key, 'z case, 'w case, 'x case,
        hexboot-dispatch call, drop, rget again,
    then, drop, find-word-pc@ call, exec, rget again,
    then, drop, find-word-pc@ call, 1 lit, write-u4, 4 lit, write-u4,
          dp lit, dup, tor, @, dup, 4 lit, add, fromr, !, 4 put, 14 lit, write-u4, rget again,
    then, drop, 0 lit, write-u4, fromr drop outer-loop-pc@ again,
end

def write-gvboot
    here boot-origin!  code-end boot-base!  1 lit, state var!,
    skip, write-read-hash write-find-word then,
    pc outer-loop-pc!
        key, dup, 1 lit, add, if, 'x case, in-av?, if,
            write-open-header write-body-loop
        then, drop, outer-loop-pc@ again,
        then, drop, find-word-pc@ call, exec, outer-loop-pc@ again,
        then, drop, exit,
end
_boot

def gvboot
    _boot
    here tor write-gvboot
    s" 1321020" s-type
    boot-origin@ 7
    begin over here lt while
        over getu4 'g add emit
        1 add { dup 64 eq | drop 10 emit 0 }
        swap 1 add swap
    repeat
    'e emit 10 emit drop drop
    fromr dp!
    _boot
end

def hexboot
    _boot
    emit-hexboot-stub
    here tor write-hexboot-body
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
    entry writelit  here rget sub
    'dup compex  over lit24  'lt compex
    1 writeu4 2 writeu4  here  0 writeu8  13 writeu4
    1 writelit 'sys compex  'swap compex 'dup compex 'tor compex 'putu8 compex 'fromr compex
    2 writelit 'add compex  swap writelit 'tor compex 0 writeu4
    here rget sub swap putu8
    'drop compex  entry writelit 'get compex  'tor compex 0 writeu4
    0 state!
    rget begin dup here lt while dup getu4 1 emithex 1 add repeat drop
    10 emit  fromr dp!
    entry begin over over gt while dup getu8 emit 2 add repeat drop drop
end
