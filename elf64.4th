# elf64.4th - Unified x86-64 ELF64 AOT compiler, FFI builder, and self-compiling JIT
# Runs on 1st (vm.c + 1st.4th / ./repl). Load user code before elf64.4th.
#
# Usage:
#   compile <word>                       Compile 1st Forth word to ELF64 on stdout
#   hook <forth-word> <emitter-word>     Bind a Forth stub XT to a custom native emitter
#   compile-repl                         Emit self-compiled JIT ./repl ELF64 on stdout
#
# Register convention in compiled ELF64:
#   r14 = 64-bit data stack pointer ([r14-8] = TOS, grows upward)
#   rbx = VM mem[0..131071] base (u64 array)
#   r15 = BC_MAP base (32-bit native VA per u4 addr)
#   rsp = native return stack (16-byte aligned across ccall invocations)

here latest@ hi@
marker -elf

vocab _elf
_elf
const main-hi
const main-latest
const main-here
main-here 15 add 4 shr const main-u64s

# --- Runtime memory map & translator context slots -------------------------
0x4000000 const va          # Base load virtual address
0x100000  const size-mem    # 128K u64 VM memory
0x010000  const size-ds     # 64 KiB data stack
0x800000  const size-bc     # 2M 32-bit BC_MAP entries
0x040000  const size-jcontext   # JIT translator context
0x200000  const size-jcode  # JIT native code buffer

size-mem                    const offset-ds
offset-ds    size-ds    add const offset-bc
offset-bc    size-bc    add const offset-jcontext
offset-jcontext size-jcontext add const offset-jcode
offset-jcode size-jcode add const offset-jend
offset-jcode 16 sub         const offset-in
offset-jcode 8  sub         const offset-argv

def tvar   1 u64 talloc const end
def t-arr  u64 talloc { | swap u64 shl add } bind end
16    t-arr lib-str
32    t-arr imp-str
256   t-arr aot-exports
16384 u64 talloc const aot-buf  # 128 KiB ELF output buffer
10384 u64 talloc const aot-context  # JIT/AOT translator context
65536 u64 talloc const aot-bc   # 128K 32-bit BC_MAP entries

def context       aot-context end       # Hooked to offset-jcontext<<1 in self-compiled JIT
def context-slot  u64 shl { | context add } bind end
def context-arr   u64 shl { | swap u64 shl add context add } bind end

0  context-slot context-pos        1  context-slot context-buf            2   context-slot context-va            3    context-slot context-bc
4  context-slot context-num-fixups 5  context-slot context-worklist-head  6   context-slot context-worklist-tail 7    context-slot context-ip
8  context-slot context-num-hooks  9  context-slot context-exec           10  context-slot context-exec-rax      11   context-slot context-sys
12 context-slot context-jit        13 context-slot context-get            14  context-slot context-put
16 context-arr  context-ops        32 context-arr  context-hooks          144 context-arr  context-worklist      2192 context-arr  context-fixups

tvar offset-interp  tvar size-interp   tvar offset-strtab  tvar size-strtab   tvar offset-symtab  tvar offset-hash
tvar offset-rela    tvar offset-dyn    tvar offset-got     tvar offset-entry  tvar offset-mem
tvar num-lib        tvar num-imp       tvar has-dyn       tvar num-exports
tvar patch-rbx      tvar patch-r15     tvar patch-exp
tvar patch-jit      tvar patch-jitsz   tvar offset-bye     tvar offset-exp    tvar offset-jit

# --- Packed-byte buffer & 32-bit BC_MAP accessors ---------------------------
def b-addr   dup 7 and 3 shl tor 7 not and 1 shl context-buf@ add fromr end
def eb-get   b-addr tor @ fromr shr 0xff and end
def eb-put
    b-addr tor dup @ 0xff rget shl not and
    rot 0xff and fromr shl or swap !
end

def bc-addr
    { dup { context-jit@ | heap-end | 0x20000 } lt zeq | 0 sys }
    dup 1 and 5 shl tor 1 not and 3 shl context-bc@ add fromr
end
def bc-get   bc-addr tor @ fromr shr 0xffffffff and end
def bc-put
    bc-addr tor dup @ 0xffffffff rget shl not and
    rot 0xffffffff and fromr shl or swap !
end

# --- Byte emission & patching helpers ---------------------------------------
def write1
    context-pos@ { dup { context-jit@ | size-jcode | 0x20000 } lt zeq | 0 sys }
    dup 1 add context-pos! eb-put
end
def writen      begin dup while 1 sub tor dup write1 8 shr fromr repeat drop drop end
def write2      2 writen end   def write4  4 writen end   def write8  8 writen end
def patchn      begin dup while 1 sub tor over over eb-put swap 8 shr swap 1 add fromr repeat drop drop drop end
def patch2      2 patchn end   def patch4  4 patchn end   def patch8  8 patchn end
def align8      begin context-pos@ 7  and while 0 write1 repeat end
def align16     begin context-pos@ 15 and while 0 write1 repeat end
def write-zstr  begin dup while over getu8 write1 swap 2 add swap 1 sub repeat drop drop 0 write1 end

# --- Symbolic x86-64 mini-assembler -----------------------------------------
0  const rax   1  const rcx   2  const rdx   3  const rbx
4  const rsp   5  const rbp   6  const rsi   7  const rdi
8  const r8    9  const r9    10 const r10   11 const r11
12 const r12   13 const r13   14 const r14   15 const r15

def modrm    6 shl swap 7 and 3 shl or swap 7 and or write1 end    # ( rm reg mod -- )
def rex-x    3 shl swap 3 shr 2 shl or swap 3 shr 1 shl or         # ( b x r w -- )
             swap 3 shr or { dup | 0x40 or write1 | drop } end
def rex      tor 0 swap fromr rex-x end                            # ( b r w -- )

def rr       tor tor over over fromr rex fromr write1 3 modrm end  # ( dst src w op -- )
def r1       tor tor over 0 fromr rex fromr write1 3 modrm end     # ( rm ext w op -- )
def ri       r1 write1 end                                         # ( imm8 rm ext w op -- )
def m0       tor tor over over fromr rex fromr write1 0 modrm end  # ( base reg w op -- )
def sib-m0   tor 4 swap 0 modrm swap fromr modrm end               # ( idx base reg scale -- )

def rbx-op   # ( reg disp32 w op -- )  [rbx + disp32]
    tor swap tor swap rbx swap dup tor rot rex
    fromr fromr fromr write1 tor rbx swap 2 modrm fromr write4
end
def rbx@32   0 0x8b rbx-op end   def rbx!32   0 0x89 rbx-op end
def rbx@64   1 0x8b rbx-op end   def rbx!64   1 0x89 rbx-op end
def rbx-lea  1 0x8d rbx-op end

def mem-idx  tor tor rbx over rget 1 rex-x fromr fromr write1 rbx swap 3 sib-m0 end
def bc-idx32 tor tor r15 over rget 0 rex-x fromr fromr write1 r15 swap 2 sib-m0 end
def bc-lea   tor r15 over rget 1 rex-x 0x8d write1 r15 fromr 2 sib-m0 end
def lea-rip  dup 0 swap 1 rex 0x8d write1 5 swap 0 modrm context-pos@ 0 write4 end

def mov64    1 0x89 rr end       def mov32    0 0x89 rr end
def xor32    0 0x31 rr end       def test64   dup 1 0x85 rr end
def test32   dup 0 0x85 rr end
def addi64   swap 0 1 0x83 ri end   def subi64   swap 5 1 0x83 ri end
def cmpi64   swap 7 1 0x83 ri end   def shli64   swap 4 1 0xc1 ri end
def shri64   swap 5 1 0xc1 ri end   def andi32   swap 4 0 0x83 ri end
def cmpi32   swap 7 0 0x83 ri end   def shli32   swap 4 0 0xc1 ri end
def cmp32i   tor 7 1 0x81 r1 fromr write4 end
def push-r   dup 0 0 rex 7 and 0x50 or write1 end
def pop-r    dup 0 0 rex 7 and 0x58 or write1 end
def mov32i   dup 0 0 rex 7 and 0xb8 or write1 write4 end
def mov64i   dup 0 1 rex 7 and 0xb8 or write1 write8 end
def mov64p   0 swap mov64i context-pos@ 8 sub end
def movs64i  tor 0 1 0xc7 r1 fromr write4 end
def sys-op   0x0f write1 0x05 write1 end
def ud2      0x0f write1 0x0b write1 end

# Structured short (8-bit) and near (32-bit) branches
def mark8    context-pos@ end
def back8    write1 context-pos@ 1 add sub write1 end
def fwd8     write1 context-pos@ 0 write1 end
def then8    context-pos@ over 1 add sub swap eb-put end
def fwd32    0x0f write1 write1 context-pos@ 0 write4 end
def then32   context-pos@ over 4 add sub swap patch4 end
def j8>      'fwd8 bind end      def j8<      'back8 bind end
0x72 j8> jb>  0x73 j8> jae>  0x74 j8> jz>  0x75 j8> jnz>  0x79 j8> jns>  0xeb j8> jmp>
0x85 'fwd32 bind jnz32>      0x75 j8< jnz<  0xeb j8< jmp<

# Data-stack (r14) helpers
def ds-rm    tor r14 over 1 rex fromr write1 r14 swap 1 modrm write1 end  # ( disp8 reg op -- )
0x8b 'ds-rm bind ld-ds           0x89 'ds-rm bind st-ds
def cmp-ds0  7 0x83 ds-rm 0 write1 end                                    # cmp qword [r14+disp8], 0
def push-rax r14 rax 1 0x89 m0  r14 8 addi64 end
def pop-reg  r14 8 subi64  r14 swap 1 0x8b m0 end
def push-s   r14 8 subi64  r14 6 0 0xff m0 end

def alu      { | rax pop-reg -8 rax rot ds-rm } bind end
def unop     { | -8 swap 0xf7 ds-rm } bind end
def sh-op    { | rcx pop-reg -8 swap 0xd3 ds-rm } bind end
def set-tos  # ( cc -- )  setcc al; movzx rax, al; neg rax; mov [r14-8], rax
    0x0f write1 write1 rax 0 3 modrm
    rax rax 1 rex 0x0f write1 0xb6 write1 rax rax 3 modrm
    rax 3 1 0xf7 r1  -8 rax st-ds
end

# --- Forth primitive & intrinsic emitters -----------------------------------
def x.lit    rax mov64i push-rax end
def x.dup    -8 rax ld-ds push-rax end
def x.drop   r14 8 subi64 end
def x.swap   -8 rax ld-ds -16 rax 0x87 ds-rm -8 rax st-ds end
def x.over   -16 rax ld-ds push-rax end
def x.rot    -24 rax ld-ds -16 rcx ld-ds -8 rdx ld-ds
             -24 rcx st-ds -16 rdx st-ds -8 rax st-ds end
def cmp-op   { | tor rax pop-reg -8 rax 0x39 ds-rm fromr set-tos } bind end
0x01 alu x.add  0x29 alu x.sub  0x21 alu x.and  0x09 alu x.or  0x31 alu x.xor
2 unop x.not  3 unop x.neg  4 sh-op x.shl  5 sh-op x.shr  def x.nand x.and x.not end
def x.mul    r14 8 subi64 -8 rax ld-ds r14 rax 1 rex 0x0f write1 0xaf write1 r14 rax 0 modrm -8 rax st-ds end
def x.udivmod -16 rax ld-ds rdx rdx xor32 -8 6 0xf7 ds-rm -16 rdx st-ds -8 rax st-ds end
0x94 cmp-op x.eq  0x92 cmp-op x.lt  0x9c cmp-op x.slt
def x.zeq    -8 cmp-ds0 0x94 set-tos end
def x.tor    rax pop-reg rax push-r end
def x.fromr  rax pop-r push-rax end
def x.ret    0xc3 write1 end
def syscall  rax mov32i sys-op end
def x.bye    rdi rdi xor32 231 syscall end

def x.emit
    r14 8 subi64  r14 rax 0 0x8a m0                 # mov al, [r14]
    rsp 8 subi64  0x88 write1 rsp rsp rax 0 sib-m0  # mov [rsp], al
    1 rdi mov32i  rsi rsp mov64  1 rdx mov32i  1 syscall
    rsp 8 addi64
end

def x.key
    rsp 8 subi64
    { context-jit@ |
        rdi offset-in rbx@32  rdi test32  jnz>             # fd != 0 -> .read (p1)
        rcx offset-argv rbx@64  rcx test64  jz>            # argp == 0 -> .read (p2)
        rcx rdi 1 0x8b m0  rcx 8 addi64                    # rdi = *rcx; rcx += 8
        rcx offset-argv rbx!64  rdi test64  jnz>           # path != NULL -> .open
        rdi offset-argv rbx!64  jmp>                       # NULL -> clear argp, .read (p3)
        swap then8                                         # .open:
        rsi rsi xor32  rdx rdx xor32  2 syscall            # open(rdi, 0, 0)
        rax test64  jns>                                   # fd >= 0 -> .opened
        1 rdi mov32i  60 syscall                           # exit(1)
        then8                                              # .opened:
        rax offset-in rbx!32  rdi rax mov32
        then8 then8 then8                                  # .read:
        rax rax xor32  rsi rsp mov64  1 rdx mov32i  sys-op
        rax 1 cmpi64  jnz>                                 # != 1 -> .eof
        0x0f write1 0xb6 write1 rsp rsp rax 0 sib-m0  jmp> # movzx eax, byte [rsp] -> .done (d1)
        swap then8                                         # .eof:
        rdi offset-in rbx@32  rdi test32  jnz>             # file fd -> .close
        rax -1 movs64i  jmp>                               # stdin EOF -> -1 -> .done (d2)
        swap then8                                         # .close:
        3 syscall                                          # close(edi)
        rax rax xor32  rax offset-in rbx!32  10 rax mov32i # synthetic '\n'
        then8 then8                                        # .done:
    |
        rax rax xor32  rdi rdi xor32  rsi rsp mov64  1 rdx mov32i  sys-op
        rax 1 cmpi64  0x0f write1 0xb6 write1 rsp rsp rax 0 sib-m0
        rdx -1 movs64i  rdx rax 1 rex 0x0f write1 0x45 write1 rdx rax 3 modrm  # cmovnz rax, rdx
    }
    rsp 8 addi64  push-rax
end

# --- Dictionary lookup & intrinsic hooks ------------------------------------
def find-dict  word hash swap find-in { dup | 16 add } end
def find-main  main-latest find-dict end

def add-hook
    context-num-hooks@ 2 mul dup tor 1 add context-hooks!  fromr context-hooks!
    context-num-hooks@ 1 add context-num-hooks!
end

def find-hook
    tor 0
    begin dup context-num-hooks@ lt while
        { dup 2 mul dup context-hooks@ rget eq | 1 add context-hooks@ swap drop fromr drop exit }
        drop 1 add
    repeat
    drop fromr drop 0
end
def run-hook   swap drop exec end

# --- 16-op u4-stream AOT/JIT translator -------------------------------------
def next-u4    context-ip@ dup 1 add context-ip! getu4 end
def next-w     next-u4 { dup zeq | drop 16 } end

def dec-lit
    next-w 0 swap
    begin dup while 1 sub tor 4 shl next-u4 or fromr repeat drop
end

def add-fixup
    { context-num-fixups@ 4096 lt zeq | 0 sys }
    context-num-fixups@ 2 mul context-pos@ over context-fixups!  1 add context-fixups!
    context-num-fixups@ 1 add context-num-fixups!
end

def enqueue
    { dup bc-get | drop exit }
    { context-worklist-tail@ 2048 lt zeq | 0 sys }
    context-worklist-tail@ context-worklist!  context-worklist-tail@ 1 add context-worklist-tail!
end

def add-export
    tor 0
    begin dup num-exports@ lt while
        { dup aot-exports@ rget eq | drop fromr drop exit }
        1 add
    repeat drop
    { num-exports@ 256 lt zeq | 0 sys }
    fromr num-exports@ aot-exports!
    num-exports@ 1 add num-exports!
end

def is-main-xt
    { dup zeq | exit }
    tor main-latest
    begin dup while
        { dup 16 add rget eq | drop fromr drop -1 exit }
        d-link
    repeat
    fromr drop
end

def cur-va     context-va@ context-pos@ add end
def rel32      cur-va 4 add sub write4 end
def rel-call   0xe8 write1 rel32 end
def rel-jmp    0xe9 write1 rel32 end
def fix-rel32  dup add-fixup 0 write4 enqueue end

def xlate-call
    dup find-hook { dup | run-hook exit } drop
    dup bc-get { dup | swap drop rel-call exit } drop
    0xe8 write1 fix-rel32
end

def xlate-lit
    dec-lit  context-ip@ getu4
    { dup 14 eq | drop next-u4 drop { dup zeq | drop x.bye 0 exit } xlate-call 1 exit }
    { dup 13 eq | drop next-u4 drop r14 8 subi64 0 cmp-ds0 0x0f write1 0x84 write1 fix-rel32 1 exit }
    { dup 15 eq |
        drop next-u4 drop
        { dup 1 eq | drop x.key  1 exit }
        { dup 2 eq | drop x.emit 1 exit }
        drop ud2 0 exit
    }
    { over zeq swap 1 eq and |
        context-ip@ tor next-u4 drop dec-lit
        { context-ip@ getu4 13 eq |
            fromr drop swap drop next-u4 drop
            { context-jit@ zeq |
                { dup get 32 shr  0x16000000 context-ip@ or  eq | context-ip@ dup enqueue add-export }
            }
            0xe9 write1 fix-rel32 0 exit
        }
        drop fromr context-ip!
    }
    { context-jit@ zeq | { dup is-main-xt | dup enqueue } }
    x.lit 1
end

{ x.ret 0 } 0 context-ops!  'xlate-lit 1 context-ops!
{ next-w
    { dup 16 eq |
        drop -8 rax ld-ds
        rax va cmp32i jae>  0xa8 write1 15 write1 jnz>
        rax 4 shri64  rax rax 0x8b mem-idx  -8 rax st-ds  jmp>
        rot then8 swap then8  16 rcx mov32i context-get@ rel-call  then8
        1 exit
    }
    rcx mov32i context-get@ rel-call 1
} 2 context-ops!
{ next-w rcx mov32i context-put@ rel-call 1 } 3 context-ops!
{ x.drop 1 } 4 context-ops!  { x.dup 1 } 5 context-ops!  { x.swap 1 } 6 context-ops!  { x.tor 1 } 7 context-ops!
{ x.fromr 1 } 8 context-ops!
{ x.add 1 } 9 context-ops!  { x.nand 1 } 10 context-ops!  { x.shr 1 } 11 context-ops!  { x.lt 1 } 12 context-ops!
{ r14 16 subi64 0 cmp-ds0 jnz> 8 rax ld-ds context-exec-rax@ rel-jmp then8 1 } 13 context-ops!
{ context-exec@ rel-call 1 } 14 context-ops!
{ context-sys@ rel-call 1 } 15 context-ops!

def xlate-op  0 next-u4 context-ops@ run-hook end

def xlate-from
    context-ip!
    begin
        context-ip@ bc-get { dup | rel-jmp exit } drop
        cur-va context-ip@ bc-put
        xlate-op
    while repeat
end

def resolve-fixups
    0 begin dup context-num-fixups@ lt while
        dup 2 mul dup context-fixups@ swap 1 add context-fixups@
        bc-get  over context-va@ add 4 add sub  swap patch4
        1 add
    repeat drop
end

def drain-worklist
    begin context-worklist-head@ context-worklist-tail@ lt while
        context-worklist-head@ context-worklist@  context-worklist-head@ 1 add context-worklist-head!
        { dup bc-get | drop | xlate-from }
    repeat
end

def jit-compile  # ( xt -- native_va )
    0 context-num-fixups!  0 context-worklist-head!  0 context-worklist-tail!
    dup enqueue  drain-worklist  resolve-fixups  bc-get
end

# --- Runtime stubs: indirect exec, dynamic sys, and u4-addressed get/put ----
# Temp lambdas shared by context-get & context-put:
#   $1 = fast-u64 guard (w == 16 && (addr & 15) == 0 -> falls through; pushes 2 jnz patches)
#   $2 = nibble-shift: ecx = (15 - (rdi & 15)) * 4
#   $3 = nibble-loop step: inc rdi; dec r8d; jnz <mark8>
3 tnode this!
{ rcx 16 cmpi32 jnz>  0xa8 write1 15 write1 jnz> } node-push
{ rcx rdi mov32  rcx 2 0 0xf7 r1  rcx 15 andi32  rcx 2 shli32 } node-push
{ rdi 0 1 0xff r1  r8 1 0 0xff r1  jnz< } node-push

def write-stubs
    # context-exec / context-exec-rax
    cur-va context-exec!  rax pop-reg
    cur-va context-exec-rax!
    rax test64  0x0f write1 0x84 write1 offset-bye@ rel32  # xt == 0 -> exit(0)
    rax rcx 0x8b bc-idx32  rcx test32                      # ecx = BC_MAP[xt]
    jz>  rcx 4 0 0xff r1  then8                            # compiled -> jmp rcx
    { context-jit@ |
        push-rax  0xe8 write1 'jit-compile add-fixup 0 write4
        rax pop-reg  rax 4 0 0xff r1  # jmp rax
    | ud2 }

    # context-sys
    cur-va context-sys!  rax pop-reg
    rax 1 cmpi64 jnz32> x.key  x.ret then32
    rax 2 cmpi64 jnz>   x.emit x.ret then8
    ud2

    # context-get: ( ecx=width, [r14-8]=addr -- [r14-8]=val )
    cur-va context-get!  -8 rax ld-ds
    rax va cmp32i jb>  rax rax 1 0x8b m0  -8 rax st-ds x.ret  then8
    $1
    rax 4 shri64  rax rax 0x8b mem-idx  -8 rax st-ds x.ret
    then8 then8
    rdi rax mov64  rax rax xor32  r8 rcx mov32
    mark8
        rdx rdi mov64  rdx 4 shri64  rdx rdx 0x8b mem-idx
        $2  rdx 5 1 0xd3 r1  rdx 15 andi32  # rdx = (mem[rdi>>4] >> cl) & 15
        rax 4 shli64  rax rdx 1 0x09 rr     # rax = (rax << 4) | rdx
    $3  -8 rax st-ds x.ret

    # context-put: ( ecx=width, [r14-8]=addr, [r14-16]=val -- )
    cur-va context-put!  r14 16 subi64  8 rax ld-ds  0 rsi ld-ds
    rax va cmp32i jb>  rax rsi 1 0x89 m0 x.ret  then8
    $1
    { context-jit@ |
        rax 0x200000 cmp32i jae>
        rax rdi bc-lea  rdx rdx xor32  8 rcx mov32i
        mark8  rdi rdx 1 0x89 m0  rdi 8 addi64  rcx 1 0 0xff r1  jnz<
        then8
    }
    rax 4 shri64  rax rsi 0x89 mem-idx x.ret
    then8 then8
    rdi rax mov64  r8 rcx mov32
    mark8
        { context-jit@ |
            rdi 0x200000 cmp32i jae>
            rdi 0 0xc7 bc-idx32  0 write4  # BC_MAP[rdi] = 0
            then8
        }
        r8 0 0 rex 0x8d write1 r8 rcx 1 modrm -1 write1  rcx 2 shli32   # ecx = (r8d - 1) * 4
        rax rsi mov64  rax 5 1 0xd3 r1  rax 15 andi32                   # eax = (val >> cl) & 15
        $2
        rdx rdi mov64  rdx 4 shri64  rdx r9 0x8d mem-idx                # r9 = &mem[rdi>>4]
        15 r10 mov32i  r10 4 1 0xd3 r1  r10 2 1 0xf7 r1                 # r10 = ~(15ULL << cl)
        r9 r10 1 0x21 m0                                                # *r9 &= r10
        rax 4 1 0xd3 r1  r9 rax 1 0x09 m0                               # *r9 |= (rax << cl)
    $3  x.ret
end
node0

# --- Unified ELF prologue, exports, and AOT/JIT builders --------------------
def phdr  # ( p_type p_flags p_offset p_vaddr p_filesz p_memsz p_align idx -- )
    56 mul 64 add tor
    rget 48 add patch8  rget 40 add patch8  rget 32 add patch8
    dup rget 24 add patch8  rget 16 add patch8  rget 8  add patch8
    rget 4  add patch4  fromr patch4
end

def ehdr  # ( phnum -- )
    127 0 eb-put 'E 1 eb-put 'L 2 eb-put 'F 3 eb-put
    2 4 eb-put 1 5 eb-put 1 6 eb-put
    2 16 patch2 62 18 patch2 1 20 patch4  offset-entry@ va add 24 patch8
    64 32 patch8 64 52 patch2 56 54 patch2 56 patch2
end

def init-aot
    { has-dyn@ zeq |
        0 context-pos!  aot-buf context-buf!  va context-va!  aot-bc context-bc!
        0 begin dup 120 lt while 0 write1 1 add repeat drop
    }
    0 begin dup 65536 lt while 0 over u64 shl aot-bc add ! 1 add repeat drop
    0 context-num-fixups!  0 context-worklist-head!  0 context-worklist-tail!

    context-pos@ offset-entry!
    rbx mov64p patch-rbx!  r14 offset-ds rbx-lea  r15 mov64p patch-r15!

    # Unpack exports into [r15 + xt*4]
    rsi lea-rip patch-exp!
    mark8  0xad write1  rax test32  jz>                     # lodsd; test eax, eax; jz done
        rcx rax mov32  0xad write1  rcx rax 0x89 bc-idx32   # mov ecx, eax; lodsd; mov [r15+rcx*4], eax
    swap jmp<  then8

    { context-jit@ |
        0x48 write1 0x8d write1 4 rax 1 modrm rsp rsp 0 modrm 16 write1  # lea rax, [rsp+16] (&argv[1])
        rax offset-argv rbx!64
        rsi lea-rip patch-jit!  rdi offset-jcontext rbx-lea
        0 rcx mov32i  context-pos@ 4 sub patch-jitsz!
        0xf3 write1 0x48 write1 0xa5 write1                              # rep movsq
    }

    0xe8 write1 fix-rel32
    cur-va offset-bye!  x.bye
    write-stubs
end

def finish-elf  # ( memsz_extra -- )
    tor align8  context-pos@ offset-exp!
    main-latest
    begin dup while
        dup 16 add dup bc-get { dup | swap write4 write4 | drop drop }
        d-link
    repeat drop
    0 begin dup num-exports@ lt while
        dup aot-exports@ dup bc-get { dup | swap write4 write4 | drop drop }
        1 add
    repeat drop
    0 write4  offset-exp@ patch-exp@ 4 add sub patch-exp@ patch4

    align16  context-pos@ offset-mem!
    0 begin dup main-u64s lt while
        { dup dp 4 shr eq | main-here
        | { dup latest 4 shr eq | main-latest
        | { dup hi 4 shr eq | main-hi
        | dup u64 shl @ } } }
        write8 1 add
    repeat drop

    offset-mem@ va add
    dup patch-rbx@ patch8  dup offset-bc add patch-r15@ patch8
    { context-jit@ | dup offset-jcode add offset-jit@ 16 add patch8 }
    drop

    { has-dyn@ |
        4 ehdr
        6 4 64 64 va add 224 224 8 0 phdr
        3 4 offset-interp@ dup va add size-interp@ dup 1 1 phdr
        1 7 0 va context-pos@ offset-mem@ fromr add 4096 2 phdr
        2 6 offset-dyn@ dup va add offset-got@ offset-dyn@ sub dup 8 3 phdr
    |
        1 ehdr
        1 7 0 va context-pos@ offset-mem@ fromr add 4096 0 phdr
    }
    0 begin dup context-pos@ lt while dup eb-get emit 1 add repeat drop
    0 has-dyn!  0 num-exports!
end

{ offset-jcontext u8 shl x.lit }           const _jit-context
{ rax pop-reg x.drop rax 2 0 0xff r1 } const _call-rax

0 context-num-hooks!  0 num-exports!
'not    'x.not    add-hook 'and  'x.and  add-hook
'or     'x.or     add-hook 'xor  'x.xor  add-hook
'neg    'x.neg    add-hook 'sub  'x.sub  add-hook
'over   'x.over   add-hook 'rot  'x.rot  add-hook
'zeq    'x.zeq    add-hook 'eq   'x.eq   add-hook
'shl    'x.shl    add-hook 'mul  'x.mul  add-hook
'udivmod 'x.udivmod add-hook 'slt  'x.slt  add-hook
'key    'x.key    add-hook 'emit 'x.emit add-hook
_elf

# --- Public FFI, syscall, hook, and AOT/JIT compiler API --------------------
def dyn-begin _elf
    0 context-pos!  aot-buf context-buf!  va context-va!  aot-bc context-bc!
    0 num-lib!  0 num-imp!  1 has-dyn!  0 offset-mem!
    0 begin dup 288 lt while 0 write1 1 add repeat drop
    context-pos@ offset-interp!  s" /lib64/ld-linux-x86-64.so.2" write-zstr
    context-pos@ offset-interp@ sub size-interp!
    align8  context-pos@ offset-strtab!  0 write1
_elf end

def need-lib  _elf context-pos@ offset-strtab@ sub num-lib@ lib-str! write-zstr num-lib@ 1 add num-lib! _elf end
def imp-sym   _elf context-pos@ offset-strtab@ sub num-imp@ imp-str! write-zstr num-imp@ 1 add num-imp! _elf end
def got-va    _elf 8 mul offset-got@ add va add _elf end

def dyn-end _elf
    context-pos@ offset-strtab@ sub size-strtab!  align8
    context-pos@ offset-symtab!  0 write8 0 write8 0 write8
    0 begin dup num-imp@ lt while dup imp-str@ write4 0x12 write1 0 write1 0 write2 0 write8 0 write8 1 add repeat drop
    context-pos@ offset-hash!  1 write4 num-imp@ 1 add write4 0 write4
    0 begin dup num-imp@ 1 add lt while 0 write4 1 add repeat drop
    align8  context-pos@ offset-rela!
    0 begin dup num-imp@ lt while 0 write8 6 write4 dup 1 add write4 0 write8 1 add repeat drop
    context-pos@ offset-dyn!
    0 begin dup num-lib@ lt while 1 write8 dup lib-str@ write8 1 add repeat drop
    4  write8 offset-hash@ va add write8  5  write8 offset-strtab@ va add write8  6 write8 offset-symtab@ va add write8
    7  write8 offset-rela@ va add write8  8  write8 num-imp@ 24 mul write8        9 write8 24 write8
    10 write8 size-strtab@ write8         11 write8 24 write8                     0 write8 0 write8
    context-pos@ offset-got!
    0 begin dup num-imp@ lt while
        dup 8 mul offset-got@ add va add  over 24 mul offset-rela@ add patch8  0 write8 1 add
    repeat drop
_elf end

def scall _elf  # ( nr nargs -- )
    { dup 5 gt | r9  pop-reg }  { dup 4 gt | r8  pop-reg }
    { dup 3 gt | r10 pop-reg }  { dup 2 gt | rdx pop-reg }
    { dup 1 gt | rsi pop-reg }  { 0   gt   | rdi pop-reg }
    syscall push-rax
_elf end

def ccall _elf  # ( got_va nargs -- )
    rbp push-r  rbp rsp mov64  -16 rsp 4 1 0x83 ri      # SysV 16-byte stack align
    { dup 6 gt |
        dup 6 sub  { dup 1 and | rsp 8 subi64 }
        begin dup while push-s 1 sub repeat drop
    }
    { dup 5 gt | r9  pop-reg }  { dup 4 gt | r8  pop-reg }
    { dup 3 gt | rcx pop-reg }  { dup 2 gt | rdx pop-reg }
    { dup 1 gt | rsi pop-reg }  { dup 0 gt | rdi pop-reg }
    drop  r10 mov64i  rax rax xor32  r10 2 0 0xff m0    # call qword [r10]
    rsp rbp mov64  rbp pop-r  push-rax
_elf end

def hook    _elf find-main word find 16 add add-hook _elf end
def export  _elf add-export _elf end

def compile _elf
    find-main { dup zeq | drop exit }
    0 context-jit!  init-aot
    0 begin dup num-exports@ lt while dup aot-exports@ enqueue 1 add repeat drop
    drain-worklist  resolve-fixups  offset-jcontext finish-elf
_elf end

def compile-repl _elf
    0 has-dyn!  1 context-jit!  context-num-hooks@ tor
    'context  _jit-context  add-hook
    'run-hook _call-rax add-hook

    'repl init-aot  'jit-compile enqueue
    main-latest
    begin dup while dup 16 add enqueue d-link repeat drop
    0 begin dup 16 lt while dup context-ops@ enqueue 1 add repeat drop
    0 begin dup rget lt while dup 2 mul 1 add context-hooks@ enqueue 1 add repeat drop
    drain-worklist  resolve-fixups

    align8  context-pos@ offset-jit!  offset-jit@ patch-jit@ 4 add sub patch-jit@ patch4
    0 write8 offset-jcode u8 shl write8 0 write8 offset-bc u8 shl write8  0 write8 0 write8 0 write8 0 write8
    rget write8  context-exec@ write8 context-exec-rax@ write8 context-sys@ write8 1 write8 context-get@ write8 context-put@ write8 0 write8
    0 begin dup 16 lt while dup context-ops@ bc-get write8 1 add repeat drop
    0 begin dup rget lt while
        dup 2 mul dup context-hooks@ write8  1 add context-hooks@ bc-get write8  1 add
    repeat drop
    32 rget 2 mul add patch-jitsz@ patch4

    offset-jend finish-elf  fromr context-num-hooks!  0 context-jit!
_elf end
