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
def shl4 4 begin dup while 5 writeu4 9 writeu4 1 sub repeat drop end imm
def not    dup nand end
def and    nand not end
def or     not swap not nand end
def rename word find 6 add word hash swap putu40 end
rename imm immediate
def sysvar 3 reg 1 writeu4 3 writeu4 2 writeu4 writeu4 0 writeu4 0 writeu4 end
0 sysvar entry  1 sysvar dp  2 sysvar state  3 sysvar latest  5 sysvar evalv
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

def inline  3 latest get putu4 end immediate
def compex
    { state get 0 eq |
        exec exit
    |
        { dup 1 shl4 sub getu4 3 eq |
            begin dup getu4 dup while
                dup writeu4
                { dup 1 eq |
                    drop 1 add dup getu4 dup writeu4
                    { dup 0 eq | drop 1 shl4 }
                    begin dup while swap 1 add dup getu4 writeu4 swap 1 sub repeat drop
                | { 2 sub 2 lt | 1 add dup getu4 writeu4 } }
                1 add
            repeat drop drop exit
        }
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
latest get 8 dup add add evalv put

def rot    tor swap fromr swap end
def rget   fromr dup tor end inline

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

def until  writelit 13 writeu4 end immediate
def again  0 writelit writelit 13 writeu4 end immediate

def neg   not 1 add end
def zeq   0 swap lt not end
def gt    swap lt end inline
def ge    lt not end inline
def le    gt not end inline
def bye   0 exec end
def key   1 sys end
def emit  2 sys end

def here   dp get end inline
def const  dup 1 24 shl lt 3 and reg writelit 0 writeu4 end

576 const lastc
608 const hi
624 const this
640 const vtop

def recurse latest get 16 add writelit 14 writeu4 end immediate

def #
    { lastc get 10 eq | exit }
    begin key dup 10 eq swap 63 shr or until
end immediate

# Stage 3: Complete 64-bit Forth stdlib, affixes, markers, and I/O

0 const u4   1 const u8   4 const u64   8 const page
def align-s  1 swap shl 1 sub dup dp get add swap not and dp put end   def align  u64 align-s end
def allot    dp get add dp put end
def alloc    dup align-s shl here swap allot end
def var      1 u64 alloc const end

var t-off  0 t-off put  var t-w  6 t-w put
def pc       here t-off get add end
def u,       1 writeu4 t-w get writeu4 t-w get begin dup while 1 sub tor dup rget 2 shl shr writeu4 fromr repeat drop drop end
def fwd,     1 writeu4 t-w get writeu4 here t-w get allot 13 writeu4 end
def patch   pc swap t-w get begin dup while 1 sub tor over rget 2 shl shr over putu4 1 add fromr repeat drop drop drop end
def {        pc state get zeq 4 and 1 state put end immediate
def |
    { dup 4 eq | exit }
    { dup 1 eq | drop 0 writelit fwd, swap patch 2 exit }
    drop { pc eq | 0 writelit fwd, pc 3 exit }
    fwd, 1
end immediate
def }
    { dup 4 eq | drop 0 writeu4 0 state put exit }
    { dup 3 eq | drop 0 writeu4 swap patch u, exit }
    drop patch
end immediate
def begin    pc end immediate
def while    fwd, end immediate
def repeat   swap 0 writelit u, 13 writeu4 patch end immediate
def until    { t-w get 6 eq | writelit | u, } 13 writeu4 end immediate
def again    0 writelit { t-w get 6 eq | writelit | u, } 13 writeu4 end immediate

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

0 vtop put

1 40 shl 1 sub const hmask
def d-link  get 36 shr 1048560 and end
def d-hash  get hmask and end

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

def bind       0 reg swap writelit 0 writelit writelit 13 writeu4 end
def node-init  0 over put swap over 1 add putu4 end
def node       dup 1 add u64 alloc  node-init end

def v-enter
    vtop get { dup | { dup getu4 1 eq | latest get over 16 add put } } drop
    vtop get over 48 add put  dup vtop put
    { state get | 2 over putu4 | latest get over 32 add put dup 16 add get latest put 1 over putu4 }
    drop
end
def v-leave
    { dup getu4 1 eq | latest get over 16 add put dup 32 add get latest put }
    dup 48 add get vtop put  0 swap putu4
end
def v-toggle   { dup getu4 | v-leave | v-enter } end
latest get 16 add { |
    tor 3 node  0 over 16 add put  0 over 32 add put  0 over 48 add put
    1 reg  writelit fromr writelit 14 writeu4 0 writeu4
} bind vocab

{ | { over over sfind dup | tor drop drop fromr dup 16 add { swap getu4 1 eq | exec | compex } exit } drop eval0 } evalv put

vocab _eval _eval
var pfx-head  0 pfx-head put
2 u64 alloc const prefixes  0 prefixes put  0 prefixes 16 add put
2 u64 alloc const suffixes  0 suffixes put  0 suffixes 16 add put

def lc        { dup 65 sub 26 lt | 32 add } end
def bit-addr  swap dup 6 shr u64 shl rot add swap 1 swap shl end
def bit-has   { over 128 lt zeq | drop drop 0 exit } bit-addr swap get and end
def bit-set   { over 128 lt zeq | drop drop exit } bit-addr tor dup get fromr or swap put end

def eval1
    { over over sfind dup |
        tor drop drop fromr
        dup 16 add
        { swap getu4 1 eq | exec | compex } -1 exit
    } drop
    { dup 1 gt |
        { over getu8 lc prefixes bit-has over 2 eq and zeq |
            { over over 1 shl add 2 sub getu8 lc suffixes bit-has |
                { over over 1 shl add 2 sub 1 sfind dup |
                    16 add tor 1 sub
                    { recurse | fromr compex -1 exit }
                    fromr drop 0 exit
                } drop
            }
        }
        { over getu8 lc prefixes bit-has |
            { over 1 hash pfx-head get find-in dup |
                16 add tor
                swap 2 add swap 1 sub fromr exec exit
            } drop
        }
    }
    { over over number |
        tor drop drop fromr
        { state get | writelit } -1 exit
    }
    over tor dup
    begin dup { dup | drop dup 1 sub 1 shl rget add getu8 48 sub 10 lt } while 1 sub repeat
    fromr drop
    { dup { dup | drop over over gt } |
        tor over rget sfind
        { dup |
            fromr swap tor swap over sub rot rot 1 shl add swap decnum drop
            fromr dup 16 add
            { swap getu4 1 eq | exec | tor { state get | writelit } fromr compex } -1 exit
        } drop
        { rget 1 gt |
            { over rget 1 sub 1 shl add getu8 lc 117 eq |
                { over rget 1 sub sfind dup |
                    fromr swap tor swap over sub rot rot 1 shl add swap decnum drop
                    fromr dup 16 add
                    { { dup getu4 2 sub 2 lt | dup 1 add getu8 zeq | 0 } |
                        swap drop getu4 swap 2 shr 15 and
                        { state get | swap writeu4 writeu4
                        | here 240 add tor swap rget putu4 rget 1 add putu4 0 rget 2 add putu4 fromr exec } -1 exit
                    }
                    { swap getu4 1 eq | exec | tor { state get | writelit } fromr compex } -1 exit
                } drop
            }
        }
        fromr
    } drop
    drop drop 63 emit 10 emit 0 state put 0
end
_eval

{ | _eval eval1 _eval drop } evalv put

def prefix
    latest get
    dup d-link latest put
    _eval
    dup get 65535 40 shl not and  pfx-head get 36 shl or  over put
    dup pfx-head put
    d-hash 127 sub prefixes bit-set
    _eval
end immediate

def suffix
    latest get d-hash 127 sub
    _eval suffixes bit-set _eval
end immediate

def @ get end suffix
def ! put end suffix
def ' { dup 1 eq | drop getu8 { state@ | writelit } -1 exit } sfind { dup | 16 add { state@ | writelit } -1 exit } drop 63 emit 10 emit 0 state! 0 end prefix
def ~ sfind { dup | dup 16 add { swap getu4 1 eq | compex | exec } -1 exit } drop '? emit 10 emit 0 state! 0 end prefix
def put-u4s
    begin dup while
        1 sub tor over rget 2 shl shr over putu4 1 add fromr
    repeat drop drop drop
end
def write  2 shr here swap dup allot put-u4s end
def lit
    { dup zeq | drop 4 begin { dup 64 lt | over over shr | 0 } while 4 add repeat }
    2 shr 1 writeu4 dup 15 and writeu4 here swap dup allot put-u4s
end
2 'shl4 16 sub putu4  2 'sysvar 16 sub putu4
2 'getu4 16 sub putu4  2 'getu8 16 sub putu4  2 'putu4 16 sub putu4  2 'putu8 16 sub putu4  2 'putu40 16 sub putu4
2 'writeu4 16 sub putu4  2 'lit24 16 sub putu4

vocab _unhash _unhash
def write-entry  align { here 0x100000 lt zeq | 0 sys } swap 60 shl latest@ 4 shr 40 shl or or here dup 16 add dp! dup tor ! fromr latest! end
def has-hash?    latest@ begin dup while { over over d-hash eq | drop drop -1 exit } d-link repeat drop drop 0 end
def add-stubs    { dup 5 gt | 5 begin over over gt while tor over rget hash { dup has-hash? zeq | 2 swap write-entry 0 writeu4 | drop } fromr 5 add repeat drop } drop drop end
def reg-hook     word over over add-stubs hash write-entry end
1 'reg putu4  1 'reg 1 add putu4  0 'reg 2 add putu4  1 'reg 3 add putu4  6 'reg 4 add putu4  'reg-hook 'reg 5 add patch24  13 'reg 11 add putu4
_unhash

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


1 21 shl const heap-end
heap-end hi!
def talloc
    dup tor shl 15 add 15 not and
    { hi@ over lt | -1 sys }
    hi@ swap sub 1 fromr shl 1 sub not and
    { dup here 512 add lt | -1 sys }
    dup hi!
end

def marker
    here latest@ hi@
    0 reg
    writelit hi     writelit 3 writeu4 0 writeu4
    writelit latest writelit 3 writeu4 0 writeu4
    writelit dp     writelit 3 writeu4 0 writeu4
    ~exit
end

def tnode      dup 1 add u64 talloc node-init end
def node-cap   1 add getu4 1 add end
def $
    { dup 1 eq |
        drop getu8 hexval
        { dup 1 sub this@ 1 add getu4 lt |
            u64 shl this@ add @
            { dup | compex -1 exit }
        } drop
    | drop drop }
    '? emit 10 emit 0 state! 0
end prefix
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

_unhash
1 36 shl const lim36   512 const maxn
8 u64 alloc const tbuf   16 u64 alloc const p127
{ 1 0 begin dup 16 lt while over over u64 shl p127 add ! swap 127 mul swap 1 add repeat drop drop } exec
def pow@    u64 shl p127 add @ end

var t-known  var _tb  var _fh  var buf-ptr  var peel-dst  var target-hash
var seg-addr var seg-len  var part-hash  var prefix-len  var is-stub

def lo?     'a sub 26 lt end
def dig?    '0 sub 10 lt end
def idch?   dup lo? over dig? or swap '- eq or end
def badch?  dup 33 lt swap 'A sub 26 lt or end
def cls     { dup lo? | drop 0 | { dup dig? | drop 1 | '- eq 3 add } } end

def ident?
    0 tor
    begin dup while
        over getu8 { dup badch? | drop drop drop fromr drop 0 exit }
        cls fromr 2 shl or 2 shl 0x0030000102312221 swap shr 15 and
        { dup zeq | drop drop drop 0 exit }
        tor swap 2 add swap 1 sub
    repeat drop drop fromr 1 and
end

def bcopy   begin dup while tor over getu8 over putu8 2 add swap 2 add swap fromr 1 sub repeat drop drop drop end

def tbl-new
    3 u64 talloc dup 0 swap !
    maxn u64 talloc over 16 add !
    maxn u64 talloc over 32 add !
end
def tbl-h@  16 add @ swap u64 shl add @ end
def tbl-s@  32 add @ swap u64 shl add @ dup 16 shr swap 65535 and end

def tbl-find  # ( h tbl -- i -1 | 0 )
    swap _fh! dup 16 add @ tor @ 0
    begin over over gt while
        { dup u64 shl rget add @ _fh@ eq | swap drop fromr drop -1 exit }
        1 add
    repeat drop drop fromr drop 0
end

def add-known  # ( h a l -- )
    { rot dup t-known@ tbl-find | drop drop drop drop exit }
    rot rot  t-known@ _tb! { _tb@ @ maxn lt zeq | drop drop drop exit }
    buf-ptr@ over 1 shl over add buf-ptr! swap dup tor over tor bcopy fromr fromr
    swap 16 shl or  _tb@ @ u64 shl
    dup _tb@ 32 add @ add rot swap !
    _tb@ 16 add @ add !
    _tb@ dup @ 1 add swap !
end

def find-known  t-known@ tbl-find { dup | drop t-known@ tbl-s@ -1 } end

def try-direct
    { dup lim36 lt zeq | drop 0 exit }
    0 tor
    begin dup 1 gt while
        127 udivmod swap
        { dup badch? | drop drop begin fromr zeq until 0 exit }
        tor
    repeat
    { 1 eq zeq | begin fromr zeq until 0 exit }
    0 begin fromr dup while over 1 shl tbuf add putu8 1 add repeat drop
    { dup | -1 | drop 0 }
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
        rget 1 shl peel-dst@ add putu8  fromr
    repeat drop zeq
end

def peel-after  # ( k -- len -1 | 0 )
    dup pow@ dup tor
    part-hash@ mul target-hash@ swap sub hmask and
    begin dup rget lt while
        { over over swap prefix-len@ 1 shl tbuf add peel-rem |
            { prefix-len@ | seg-addr@ tbuf seg-len@ bcopy }
            over prefix-len@ add
            { is-stub@ { dup zeq | drop tbuf over ident? } |
                tor drop drop fromr fromr drop -1 exit
            } drop
        }
        hmask 1 add add
    repeat drop drop fromr drop 0
end

def try-carry  swap target-hash! 1 part-hash! 0 prefix-len! 0 is-stub! peel-after end

def try-ext  # ( h stub? -- len -1 | 0 )
    is-stub! target-hash! 0
    begin dup t-known@ @ lt while
        dup t-known@ tbl-s@ seg-len! seg-addr!
        { seg-len@ 5 mod zeq |
            dup t-known@ tbl-h@ part-hash!  seg-len@ prefix-len!
            1 begin dup 6 lt while
                { dup prefix-len@ add 65 lt | { dup peel-after | swap drop swap drop -1 exit } }
                1 add
            repeat drop
        }
        1 add
    repeat drop 0
end

def solve-dict
    tbl-new t-known!  2048 u64 talloc buf-ptr!
    latest@ begin dup while dup d-hash { dup try-direct | tbuf swap add-known | drop } d-link repeat drop
    begin
        0 latest@
        begin dup while
            dup d-hash
            { dup find-known | drop drop drop
            | over getu4 2 eq { over swap try-ext | tbuf swap add-known swap 1 add swap | drop } }
            d-link
        repeat drop
    while repeat
    latest@ begin dup while
        { dup getu4 2 eq zeq |
            dup d-hash { dup find-known | drop drop drop
            | { dup 6 try-carry | tbuf swap add-known
              | { dup 7 try-carry | tbuf swap add-known | drop } } }
        } d-link
    repeat drop
end
'add-stubs _unhash
dup s" immediate" rot exec  dup s" writelit" rot exec  dup s" node-init" rot exec  s" v-toggle" rot exec

def unhash
    _unhash
    { dup try-direct | swap drop tbuf swap s-type 32 emit exit }
    hi@ tor tor solve-dict
    { rget find-known | fromr drop s-type
    | { rget 6 try-carry | fromr drop tbuf swap s-type
      | { rget 7 try-carry | fromr drop tbuf swap s-type
        | fromr '< emit 10 emithex '> emit } } }
    fromr hi! _unhash 32 emit
end

def words
    _unhash hi@ tor solve-dict latest@
    begin dup while
        { dup getu4 2 eq zeq |
            dup d-hash { dup find-known | rot drop s-type 32 emit | '< emit 10 emithex '> emit 32 emit }
        } d-link
    repeat drop fromr hi! _unhash 10 emit
end

vocab _boot _boot
1024 const code-start   1470 const code-end
1077 const hexboot-write-u4  1097 const hexboot-sub  1224 const hexboot-dispatch
513 const entry1  514 const entry2  var boot-origin
def key   1 sys end inline
def not   dup nand end inline
def and   nand not end inline
def shl   begin dup while 5 writeu4 9 writeu4 1 sub repeat drop end immediate

# Target-mode brackets and labels (control flow uses 1st's own { | } / begin / while / repeat / until)
def lbl       1 u64 alloc { | } bind 1 latest@ putu4 end
lbl write-u4-pc  lbl sub-pc  lbl decode-pc  lbl next-u4-pc  lbl disp-patch  lbl exec-patch
lbl read-hash-pc  lbl find-word-pc  lbl outer-loop-pc  lbl body-loop-pc

def target[   here dup boot-origin! sub t-off! t-w! 1 state! end
def ]target   0 state! 0 t-off! 6 t-w! boot-origin@ here over sub end immediate
def set,      pc swap ! end immediate
def call,     @ u, 14 writeu4 end immediate
def call-at,  u, 14 writeu4 end immediate
def again-to, 0 writelit @ u, 13 writeu4 end immediate
def fwd-call, here 2 add swap ! 0 u, 14 writeu4 end immediate
def fix,      @ patch end immediate
def sub,      hexboot-sub u, 14 writeu4 end immediate
def write-u4, hexboot-write-u4 u, 14 writeu4 end immediate
def in-av?,   5 writeu4 'a writelit ~sub, 22 writelit 12 writeu4 end immediate
def stub-zbr, @ writelit 13 writeu4 end immediate
def stub-tor, @ writelit 7 writeu4 end immediate

2 0 target[
    code-start dup tor dup
    body-loop-pc set, drop
        { dup code-end lt |
            key
            dup 5 shr body-loop-pc stub-zbr,
            dup 6 shr dup shl3 add add
            swap dup tor putu4 fromr 1 add
            dup body-loop-pc stub-tor,
        } exit
]target const stub-len const stub-start

4 code-start target[
    dp!  0 state!
    begin
        key dup 1 add while
            disp-patch fwd-call,  drop
    repeat drop exit

    write-u4-pc set,
        dp dup tor @ dup 1 add fromr ! putu4 exit

    sub-pc set,
        dup nand 1 add add exit

    decode-pc set,
        '0 sub-pc call, { dup 10 lt | 0 1 exit }
        49 sub-pc call, { dup 6 lt | 10 add 0 1 exit }
        6 sub-pc call, { dup 16 lt | 1 1 exit }
        drop 0 exit

    next-u4-pc set,
        begin key decode-pc call, until drop exit

    disp-patch fix,
        { decode-pc call, |
            { state@ sub-pc call, | write-u4-pc call, 1 exit }
            exec-patch fwd-call, 1 exit
        } 0 exit

    exec-patch fix,
        { dup 1 sub-pc call, |
            { dup 2 sub-pc call, 2 lt |
                entry putu4  next-u4-pc call, entry1 putu4
                0 entry2 putu4  entry tor exit
            }
            entry putu4  0 entry1 putu4  entry tor exit
        }
        drop next-u4-pc call,
        { dup | | drop 16 }
        0 swap
        begin dup while
            1 sub-pc call, tor shl4 next-u4-pc call, add fromr
        repeat drop exit
]target const hb-len const hb-start

3 code-end target[
    1 state!
    { 0 |
        read-hash-pc set,
            1 swap
            begin swap dup tor shl4 shl3 fromr sub, add  key in-av?, while repeat
            drop 0xffffffffff and exit
        find-word-pc set,
            key read-hash-pc call, tor latest@
            begin dup 6 add getu40 rget sub, while 2 add getu16 shl4 repeat
            fromr drop 16 add exit
    }
    outer-loop-pc set,
        { key dup 1 add |
            { dup 'x sub, |
                { in-av?, |
                    read-hash-pc call,
                    dp@ 15 add 15 not and dup 16 add dp! tor
                    0 rget !  rget 6 add putu40
                    latest@ 4 shr rget 2 add putu16  fromr latest!
                    body-loop-pc set,
                        { key dup 'z sub, |
                            { dup 'w sub, |
                                { dup 'x sub, |
                                    ~hexboot-dispatch call-at, drop body-loop-pc again-to,
                                } drop find-word-pc call, exec body-loop-pc again-to,
                            } drop find-word-pc call, 1 write-u4, 4 write-u4,
                                dp dup tor @ dup 4 add fromr ! putu16 14 write-u4, body-loop-pc again-to,
                        } drop 0 write-u4, outer-loop-pc again-to,
                } drop outer-loop-pc again-to,
            } drop find-word-pc call, exec outer-loop-pc again-to,
        } drop exit
]target const gv-len const gv-start

def dump-boot  # ( start len col xt -- col' )
    tor tor over add swap fromr rot rot
    begin over over gt while
        dup getu4 rget exec
        rot 1 add { dup 64 eq | drop 10 emit 0 } rot rot
        1 add
    repeat drop drop fromr drop
end
_boot

def gvboot
    _boot s" 1321020" s-type
    gv-start gv-len 7 { | 'g add emit } dump-boot drop
    'e emit 10 emit _boot
end

def hexboot
    _boot
    stub-start stub-len 0 { | 1 emithex } dump-boot drop
    hb-start hb-len 0 { | 1 emithex } dump-boot { 0 eq not | 10 emit }
    _boot
end

def save-rom
    here 1 add 1 not and  here tor  1 state!
    entry writelit  here rget sub
    'dup compex  over lit24  'lt compex
    1 writeu4 2 writeu4  here  0 writeu8  13 writeu4
    1 writelit 'sys compex  'swap compex 'dup compex 'tor compex 3 writeu4 2 writeu4 'fromr compex
    2 writelit 'add compex  swap writelit 'tor compex ~exit
    here rget sub swap putu8
    'drop compex  entry writelit 'get compex  'tor compex ~exit
    0 state!
    rget begin dup here lt while dup getu4 1 emithex 1 add repeat drop
    10 emit  fromr dp!
    entry begin over over gt while dup getu8 emit 2 add repeat drop drop
end
