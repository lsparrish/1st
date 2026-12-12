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

private swap 2swap rot
const main_hi
const main_lat
const main_here
main_here 15 add 4 shr const main_u64s

# --- Runtime memory map & translator context slots -------------------------
0x4000000 const va              # Base load virtual address
0x100000  const sz_mem          # 128K u64 VM memory
0x010000  const sz_ds           # 64 KiB data stack
0x800000  const sz_bc           # 2M 32-bit BC_MAP entries
0x040000  const sz_jctx         # JIT translator context
0x200000  const sz_jcode        # JIT native code buffer

sz_mem                         const off_ds
off_ds    sz_ds    add         const off_bc
off_bc    sz_bc    add         const off_jctx
off_jctx  sz_jctx  add         const off_jcode
off_jcode sz_jcode add         const off_jend
off_jcode 16 sub               const off_in
off_jcode 8  sub               const off_argv

def tvar   1 u64 talloc const end
def t-arr  u64 talloc { swap u64 shl add } bind end
16    t-arr lib_str
32    t-arr imp_str
16384 u64 talloc const aot_buf  # 128 KiB ELF output buffer
10384 u64 talloc const aot_ctx  # JIT/AOT translator context
65536 u64 talloc const aot_bc   # 128K 32-bit BC_MAP entries

def ctx       aot_ctx end       # Hooked to off_jctx<<1 in self-compiled JIT
def ctx-slot  u64 shl { ctx add } bind end
def ctx-arr   u64 shl { swap u64 shl add ctx add } bind end

0    ctx-slot c_pos   1    ctx-slot c_buf   2    ctx-slot c_va    3    ctx-slot c_bc
4    ctx-slot c_nfix  5    ctx-slot c_wh    6    ctx-slot c_wt    7    ctx-slot c_ip
8    ctx-slot c_nhk   9    ctx-slot c_exec  10   ctx-slot c_exr   11   ctx-slot c_sys
12   ctx-slot c_jit   13   ctx-slot c_get   14   ctx-slot c_put
16   ctx-arr  c_hooks 144  ctx-arr  c_wl    2192 ctx-arr  c_fix

tvar o_interp  tvar sz_interp tvar o_strtab  tvar sz_strtab tvar o_symtab  tvar o_hash
tvar o_rela    tvar o_dyn     tvar o_got     tvar o_entry   tvar o_mem
tvar n_lib     tvar n_imp     tvar has_dyn
tvar p_rbx     tvar p_r15     tvar p_exp
tvar p_jit     tvar p_jitsz   tvar o_bye     tvar o_exp     tvar o_jit

# --- Packed-byte buffer & 32-bit BC_MAP accessors ---------------------------
def b-addr   dup 7 and 3 shl tor 7 not and 1 shl c_buf@ add fromr end
def eb-get   b-addr tor @ fromr shr 0xff and end
def eb-put
    b-addr tor dup @ 0xff rget shl not and
    rot 0xff and fromr shl or swap !
end

def bc-addr  dup 1 and 5 shl tor 1 not and 3 shl c_bc@ add fromr end
def bc-get   bc-addr tor @ fromr shr 0xffffffff and end
def bc-set
    bc-addr tor dup @ 0xffffffff rget shl not and
    rot 0xffffffff and fromr shl or swap !
end

# --- Byte emission & patching helpers ---------------------------------------
def e1      c_pos@ dup 1 add c_pos! eb-put end
def en      begin dup while 1 sub tor dup e1 8 shr fromr repeat drop drop end
def e2      2 en end   def e4  4 en end   def e8  8 en end
def pn      begin dup while 1 sub tor over over eb-put swap 8 shr swap 1 add fromr repeat drop drop drop end
def p2      2 pn end   def p4  4 pn end   def p8  8 pn end
def align8  begin c_pos@ 7  and while 0 e1 repeat end
def align16 begin c_pos@ 15 and while 0 e1 repeat end
def e-zstr  begin dup while over getu8 e1 swap 2 add swap 1 sub repeat drop drop 0 e1 end

# --- Symbolic x86-64 mini-assembler -----------------------------------------
0  const rax   1  const rcx   2  const rdx   3  const rbx
4  const rsp   5  const rbp   6  const rsi   7  const rdi
8  const r8    9  const r9    10 const r10   11 const r11
12 const r12   13 const r13   14 const r14   15 const r15

def modrm    6 shl swap 7 and 3 shl or swap 7 and or e1 end         # ( rm reg mod -- )
def rex-x    3 shl swap 3 shr 2 shl or swap 3 shr 1 shl or          # ( b x r w -- )
             swap 3 shr or dup if 0x40 or e1 else drop then end
def rex      tor 0 swap fromr rex-x end                             # ( b r w -- )

def rr       tor tor over over fromr rex fromr e1 3 modrm end       # ( dst src w op -- )
def r1       tor tor over 0 fromr rex fromr e1 3 modrm end          # ( rm ext w op -- )
def ri       r1 e1 end                                              # ( imm8 rm ext w op -- )
def m0       tor tor over over fromr rex fromr e1 0 modrm end       # ( base reg w op -- )
def sib-m0   tor 4 swap 0 modrm swap fromr modrm end                # ( idx base reg scale -- )

def rbx-op   # ( reg disp32 w op -- )  [rbx + disp32]
    tor swap tor swap rbx swap dup tor rot rex
    fromr fromr fromr e1 tor rbx swap 2 modrm fromr e4
end
def rbx@32   0 0x8b rbx-op end   def rbx!32   0 0x89 rbx-op end
def rbx@64   1 0x8b rbx-op end   def rbx!64   1 0x89 rbx-op end
def rbx-lea  1 0x8d rbx-op end

def mem-idx  tor tor rbx over rget 1 rex-x fromr fromr e1 rbx swap 3 sib-m0 end
def bc-idx32 tor tor r15 over rget 0 rex-x fromr fromr e1 r15 swap 2 sib-m0 end
def bc-lea   tor r15 over rget 1 rex-x 0x8d e1 r15 fromr 2 sib-m0 end
def lea-rip  dup 0 swap 1 rex 0x8d e1 5 swap 0 modrm c_pos@ 0 e4 end

def mov64    1 0x89 rr end       def mov32    0 0x89 rr end
def xor32    0 0x31 rr end       def test64   dup 1 0x85 rr end
def test32   dup 0 0x85 rr end
def addi64   swap 0 1 0x83 ri end   def subi64   swap 5 1 0x83 ri end
def cmpi64   swap 7 1 0x83 ri end   def shli64   swap 4 1 0xc1 ri end
def shri64   swap 5 1 0xc1 ri end   def andi32   swap 4 0 0x83 ri end
def cmpi32   swap 7 0 0x83 ri end   def shli32   swap 4 0 0xc1 ri end
def cmp32i   tor 7 1 0x81 r1 fromr e4 end
def push-r   dup 0 0 rex 7 and 0x50 or e1 end
def pop-r    dup 0 0 rex 7 and 0x58 or e1 end
def mov32i   dup 0 0 rex 7 and 0xb8 or e1 e4 end
def mov64i   dup 0 1 rex 7 and 0xb8 or e1 e8 end
def mov64p   0 swap mov64i c_pos@ 8 sub end
def movs64i  tor 0 1 0xc7 r1 fromr e4 end
def sys-op   0x0f e1 0x05 e1 end
def ud2      0x0f e1 0x0b e1 end

# Structured short (8-bit) and near (32-bit) branches
def mark8    c_pos@ end
def back8    e1 c_pos@ 1 add sub e1 end
def fwd8     e1 c_pos@ 0 e1 end
def then8    c_pos@ over 1 add sub swap eb-put end
def fwd32    0x0f e1 e1 c_pos@ 0 e4 end
def then32   c_pos@ over 4 add sub swap p4 end
def j8>      'fwd8 bind end      def j8<      'back8 bind end
0x72 j8> jb>  0x73 j8> jae>  0x74 j8> jz>  0x75 j8> jnz>  0x79 j8> jns>  0xeb j8> jmp>
0x85 'fwd32 bind jnz32>      0x75 j8< jnz<  0xeb j8< jmp<

# Data-stack (r14) helpers
def ds-rm    tor r14 over 1 rex fromr e1 r14 swap 1 modrm e1 end    # ( disp8 reg op -- )
0x8b 'ds-rm bind ld-ds           0x89 'ds-rm bind st-ds
def cmp-ds0  7 0x83 ds-rm 0 e1 end                                  # cmp qword [r14+disp8], 0
def push-rax r14 rax 1 0x89 m0  r14 8 addi64 end
def pop-reg  r14 8 subi64  r14 swap 1 0x8b m0 end
def push-s   r14 8 subi64  r14 6 0 0xff m0 end

def alu      { rax pop-reg -8 rax rot ds-rm } bind end
def unop     { -8 swap 0xf7 ds-rm } bind end
def sh-op    { rcx pop-reg -8 swap 0xd3 ds-rm } bind end
def set-tos  # ( cc -- )  setcc al; movzx rax, al; neg rax; mov [r14-8], rax
    0x0f e1 e1 rax 0 3 modrm
    rax rax 1 rex 0x0f e1 0xb6 e1 rax rax 3 modrm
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
def cmp-op   { tor rax pop-reg -8 rax 0x39 ds-rm fromr set-tos } bind end
0x01 alu x.add  0x29 alu x.sub  0x21 alu x.and  0x09 alu x.or  0x31 alu x.xor
2 unop x.not  3 unop x.neg  4 sh-op x.shl  5 sh-op x.shr  def x.nand x.and x.not end
def x.mul    r14 8 subi64 -8 rax ld-ds r14 rax 1 rex 0x0f e1 0xaf e1 r14 rax 0 modrm -8 rax st-ds end
def x.divmod -16 rax ld-ds 0x48 e1 0x99 e1 -8 7 0xf7 ds-rm -16 rdx st-ds -8 rax st-ds end
0x94 cmp-op x.eq  0x92 cmp-op x.lt  0x9c cmp-op x.slt
def x.zeq    -8 cmp-ds0 0x94 set-tos end
def x.tor    rax pop-reg rax push-r end
def x.fromr  rax pop-r push-rax end
def x.ret    0xc3 e1 end
def syscall  rax mov32i sys-op end
def x.bye    rdi rdi xor32 231 syscall end

def x.emit
    r14 8 subi64  r14 rax 0 0x8a m0                     # mov al, [r14]
    rsp 8 subi64  0x88 e1 rsp rsp rax 0 sib-m0          # mov [rsp], al
    1 rdi mov32i  rsi rsp mov64  1 rdx mov32i  1 syscall
    rsp 8 addi64
end

def x.key
    rsp 8 subi64
    c_jit@ if
        rdi off_in rbx@32  rdi test32  jnz>             # fd != 0 -> .read (p1)
        rcx off_argv rbx@64  rcx test64  jz>            # argp == 0 -> .read (p2)
        rcx rdi 1 0x8b m0  rcx 8 addi64                 # rdi = *rcx; rcx += 8
        rcx off_argv rbx!64  rdi test64  jnz>           # path != NULL -> .open
        rdi off_argv rbx!64  jmp>                       # NULL -> clear argp, .read (p3)
        swap then8                                      # .open:
        rsi rsi xor32  rdx rdx xor32  2 syscall         # open(rdi, 0, 0)
        rax test64  jns>                                # fd >= 0 -> .opened
        1 rdi mov32i  60 syscall                        # exit(1)
        then8                                           # .opened:
        rax off_in rbx!32  rdi rax mov32
        then8 then8 then8                               # .read:
        rax rax xor32  rsi rsp mov64  1 rdx mov32i  sys-op
        rax 1 cmpi64  jnz>                              # != 1 -> .eof
        0x0f e1 0xb6 e1 rsp rsp rax 0 sib-m0  jmp>      # movzx eax, byte [rsp] -> .done (d1)
        swap then8                                      # .eof:
        rdi off_in rbx@32  rdi test32  jnz>             # file fd -> .close
        rax -1 movs64i  jmp>                            # stdin EOF -> -1 -> .done (d2)
        swap then8                                      # .close:
        3 syscall                                       # close(edi)
        rax rax xor32  rax off_in rbx!32  10 rax mov32i # synthetic '\n'
        then8 then8                                     # .done:
    else
        rax rax xor32  rdi rdi xor32  rsi rsp mov64  1 rdx mov32i  sys-op
        rax 1 cmpi64  0x0f e1 0xb6 e1 rsp rsp rax 0 sib-m0
        rdx -1 movs64i  rdx rax 1 rex 0x0f e1 0x45 e1 rdx rax 3 modrm  # cmovnz rax, rdx
    then
    rsp 8 addi64  push-rax
end

# --- Dictionary lookup & intrinsic hooks ------------------------------------
def find-dict
    word hash tor
    begin dup while
        dup 48 add @ 2 eq zeq if
            dup 16 add @ rget eq if fromr drop 32 add @ exit then
        then
        @
    repeat
    fromr drop
end
def find-main  main_lat find-dict end

def add-hook
    c_nhk@ 2 mul dup tor 1 add c_hooks!  fromr c_hooks!
    c_nhk@ 1 add c_nhk!
end

def find-hook
    tor 0
    begin dup c_nhk@ lt while
        dup 2 mul dup c_hooks@ rget eq if 1 add c_hooks@ swap drop fromr drop exit then
        drop 1 add
    repeat
    drop fromr drop 0
end
def run-hook   swap drop exec end

# --- 16-op u4-stream AOT/JIT translator -------------------------------------
def next-u4    c_ip@ dup 1 add c_ip! getu4 end
def next-w     next-u4 dup zeq if drop 16 then end

def dec-lit
    next-w 0 over
    begin dup while 1 sub tor 4 shl next-u4 or fromr repeat drop
    swap dup 16 lt if
        4 mul tor
        dup 1 rget 1 sub shl and if -1 fromr shl or else fromr drop then
    else drop then
end

def add-fix
    c_nfix@ 2 mul c_pos@ over c_fix!  1 add c_fix!
    c_nfix@ 1 add c_nfix!
end

def enqueue
    dup bc-get if drop exit then
    c_wt@ c_wl!  c_wt@ 1 add c_wt!
end

def is-main-xt
    dup zeq if exit then
    tor main_lat
    begin dup while
        dup 32 add @ rget eq if drop fromr drop -1 exit then
        @
    repeat
    fromr drop
end

def cur-va     c_va@ c_pos@ add end
def rel32      cur-va 4 add sub e4 end
def rel-call   0xe8 e1 rel32 end
def rel-jmp    0xe9 e1 rel32 end
def fix-rel32  dup add-fix 0 e4 enqueue end

def xlate-call
    dup find-hook dup if run-hook exit then drop
    dup bc-get dup if swap drop rel-call exit then drop
    0xe8 e1 fix-rel32
end

def xlate-op
    next-u4
    dup 0 eq if drop x.ret 0 exit then
    dup 1 eq if
        drop dec-lit  c_ip@ getu4
        dup 3  eq if drop next-u4 drop dup zeq if drop x.bye 0 exit then xlate-call 1 exit then
        dup 2  eq if drop next-u4 drop r14 8 subi64 0 cmp-ds0 0x0f e1 0x84 e1 fix-rel32 1 exit then
        dup 15 eq if
            drop next-u4 drop
            dup 1 eq if drop x.key  1 exit then
            dup 2 eq if drop x.emit 1 exit then
            drop ud2 0 exit
        then
        over zeq swap 1 eq and if
            c_ip@ tor next-u4 drop dec-lit
            c_ip@ getu4 2 eq if fromr drop swap drop next-u4 drop 0xe9 e1 fix-rel32 0 exit then
            drop fromr c_ip!
        then
        c_jit@ zeq if dup is-main-xt if dup enqueue then then
        x.lit 1 exit
    then
    dup 2  eq if drop r14 16 subi64 0 cmp-ds0 jnz> 8 rax ld-ds c_exr@ rel-jmp then8 1 exit then
    dup 3  eq if drop c_exec@ rel-call 1 exit then
    dup 4  eq if drop x.dup    1 exit then
    dup 5  eq if drop x.drop   1 exit then
    dup 6  eq if drop x.swap   1 exit then
    dup 7  eq if drop x.tor    1 exit then
    dup 8  eq if drop x.fromr  1 exit then
    dup 9  eq if drop next-w rcx mov32i c_get@ rel-call 1 exit then
    dup 10 eq if drop next-w rcx mov32i c_put@ rel-call 1 exit then
    dup 11 eq if drop x.add    1 exit then
    dup 12 eq if drop x.nand   1 exit then
    dup 13 eq if drop x.shr    1 exit then
    dup 14 eq if drop x.lt     1 exit then
    drop c_sys@ rel-call 1
end

def xlate-from
    c_ip!
    begin
        c_ip@ bc-get dup if rel-jmp exit then drop
        cur-va c_ip@ bc-set
        xlate-op
    while repeat
end

def resolve-fix
    0 begin dup c_nfix@ lt while
        dup 2 mul dup c_fix@ swap 1 add c_fix@
        bc-get  over c_va@ add 4 add sub  swap p4
        1 add
    repeat drop
end

def drain-wl
    begin c_wh@ c_wt@ lt while
        c_wh@ c_wl@  c_wh@ 1 add c_wh!
        dup bc-get if drop else xlate-from then
    repeat
end

def jit-compile  # ( xt -- native_va )
    0 c_nfix!  0 c_wh!  0 c_wt!
    dup enqueue  drain-wl  resolve-fix  bc-get
end

# --- Runtime stubs: indirect exec, dynamic sys, and u4-addressed get/put ----
# Temp lambdas shared by emit-get & emit-put:
#   $1 = fast-u64 guard (w == 16 && (addr & 15) == 0 -> falls through; pushes 2 jnz patches)
#   $2 = nibble-shift: ecx = (15 - (rdi & 15)) * 4
#   $3 = nibble-loop step: inc rdi; dec r8d; jnz <mark8>
{ cur-ring! } ring stubs
{ rcx 16 cmpi32 jnz>  0xa8 e1 15 e1 jnz> } ring-push
{ rcx rdi mov32  rcx 2 0 0xf7 r1  rcx 15 andi32  rcx 2 shli32 } ring-push
{ rdi 0 1 0xff r1  r8 1 0 0xff r1  jnz< } ring-push

def emit-stubs
    # o_exec / o_exr
    cur-va c_exec!  rax pop-reg
    cur-va c_exr!
    rax test64  0x0f e1 0x84 e1 o_bye@ rel32            # xt == 0 -> exit(0)
    rax rcx 0x8b bc-idx32  rcx test32                   # ecx = BC_MAP[xt]
    jz>  rcx 4 0 0xff r1  then8                         # compiled -> jmp rcx
    c_jit@ if
        push-rax  0xe8 e1 'jit-compile add-fix 0 e4
        rax pop-reg  rax 4 0 0xff r1                    # jmp rax
    else ud2 then

    # o_sys
    cur-va c_sys!  rax pop-reg
    rax 1 cmpi64 jnz32> x.key  x.ret then32
    rax 2 cmpi64 jnz>   x.emit x.ret then8
    ud2

    # o_get: ( ecx=width, [r14-8]=addr -- [r14-8]=val )
    cur-va c_get!  -8 rax ld-ds
    rax va cmp32i jb>  rax rax 1 0x8b m0  -8 rax st-ds x.ret  then8
    $1
    rax 4 shri64  rax rax 0x8b mem-idx  -8 rax st-ds x.ret
    then8 then8
    rdi rax mov64  rax rax xor32  r8 rcx mov32
    mark8
        rdx rdi mov64  rdx 4 shri64  rdx rdx 0x8b mem-idx
        $2  rdx 5 1 0xd3 r1  rdx 15 andi32              # rdx = (mem[rdi>>4] >> cl) & 15
        rax 4 shli64  rax rdx 1 0x09 rr                 # rax = (rax << 4) | rdx
    $3  -8 rax st-ds x.ret

    # o_put: ( ecx=width, [r14-8]=addr, [r14-16]=val -- )
    cur-va c_put!  r14 16 subi64  8 rax ld-ds  0 rsi ld-ds
    rax va cmp32i jb>  rax rsi 1 0x89 m0 x.ret  then8
    $1
    c_jit@ if
        rax 0x200000 cmp32i jae>
        rax rdi bc-lea  rdx rdx xor32  8 rcx mov32i
        mark8  rdi rdx 1 0x89 m0  rdi 8 addi64  rcx 1 0 0xff r1  jnz<
        then8
    then
    rax 4 shri64  rax rsi 0x89 mem-idx x.ret
    then8 then8
    rdi rax mov64  r8 rcx mov32
    mark8
        c_jit@ if
            rdi 0x200000 cmp32i jae>
            rdi 0 0xc7 bc-idx32  0 e4                   # BC_MAP[rdi] = 0
            then8
        then
        r8 0 0 rex 0x8d e1 r8 rcx 1 modrm -1 e1  rcx 2 shli32   # ecx = (r8d - 1) * 4
        rax rsi mov64  rax 5 1 0xd3 r1  rax 15 andi32           # eax = (val >> cl) & 15
        $2
        rdx rdi mov64  rdx 4 shri64  rdx r9 0x8d mem-idx        # r9 = &mem[rdi>>4]
        15 r10 mov32i  r10 4 1 0xd3 r1  r10 2 1 0xf7 r1         # r10 = ~(15ULL << cl)
        r9 r10 1 0x21 m0                                        # *r9 &= r10
        rax 4 1 0xd3 r1  r9 rax 1 0x09 m0                       # *r9 |= (rax << cl)
    $3  x.ret
end
ring0

# --- Unified ELF prologue, exports, and AOT/JIT builders --------------------
def phdr  # ( p_type p_flags p_offset p_vaddr p_filesz p_memsz p_align idx -- )
    56 mul 64 add tor
    rget 48 add p8  rget 40 add p8  rget 32 add p8
    dup rget 24 add p8  rget 16 add p8  rget 8  add p8
    rget 4  add p4  fromr p4
end

def ehdr  # ( phnum -- )
    127 0 eb-put 'E 1 eb-put 'L 2 eb-put 'F 3 eb-put
    2 4 eb-put 1 5 eb-put 1 6 eb-put
    2 16 p2 62 18 p2 1 20 p4  o_entry@ va add 24 p8
    64 32 p8 64 52 p2 56 54 p2 56 p2
end

def init-aot
    has_dyn@ zeq if
        0 c_pos!  aot_buf c_buf!  va c_va!  aot_bc c_bc!
        0 begin dup 120 lt while 0 e1 1 add repeat drop
    then
    0 begin dup 65536 lt while 0 over u64 shl aot_bc add ! 1 add repeat drop
    0 c_nfix!  0 c_wh!  0 c_wt!

    c_pos@ o_entry!
    rbx mov64p p_rbx!  r14 off_ds rbx-lea  r15 mov64p p_r15!

    # Unpack exports into [r15 + xt*4]
    rsi lea-rip p_exp!
    mark8  0xad e1  rax test32  jz>                     # lodsd; test eax, eax; jz done
        rcx rax mov32  0xad e1  rcx rax 0x89 bc-idx32   # mov ecx, eax; lodsd; mov [r15+rcx*4], eax
    swap jmp<  then8

    c_jit@ if
        0x48 e1 0x8d e1 4 rax 1 modrm rsp rsp 0 modrm 16 e1  # lea rax, [rsp+16] (&argv[1])
        rax off_argv rbx!64
        rsi lea-rip p_jit!  rdi off_jctx rbx-lea
        0 rcx mov32i  c_pos@ 4 sub p_jitsz!
        0xf3 e1 0x48 e1 0xa5 e1                              # rep movsq
    then

    0xe8 e1 fix-rel32
    cur-va o_bye!  x.bye
    emit-stubs
end

def finish-elf  # ( memsz_extra -- )
    tor align8  c_pos@ o_exp!
    main_lat
    begin dup while
        dup 32 add @ dup if dup bc-get dup if swap e4 e4 else drop drop then else drop then
        @
    repeat drop
    0 e4  o_exp@ p_exp@ 4 add sub p_exp@ p4

    align16  c_pos@ o_mem!
    0 begin dup main_u64s lt while
        dup dp 4 shr eq if main_here
        else dup latest 4 shr eq if main_lat
        else dup hi 4 shr eq if main_hi
        else dup u64 shl @
        then then then
        e8 1 add
    repeat drop

    o_mem@ va add
    dup p_rbx@ p8  dup off_bc add p_r15@ p8
    c_jit@ if dup off_jcode add o_jit@ 16 add p8 then
    drop

    has_dyn@ if
        4 ehdr
        6 4 64 64 va add 224 224 8 0 phdr
        3 4 o_interp@ dup va add sz_interp@ dup 1 1 phdr
        1 7 0 va c_pos@ o_mem@ fromr add 4096 2 phdr
        2 6 o_dyn@ dup va add o_got@ o_dyn@ sub dup 8 3 phdr
    else
        1 ehdr
        1 7 0 va c_pos@ o_mem@ fromr add 4096 0 phdr
    then
    0 begin dup c_pos@ lt while dup eb-get emit 1 add repeat drop
    0 has_dyn!
end

{ off_jctx u8 shl x.lit }             const _jit-ctx
{ rax pop-reg x.drop rax 2 0 0xff r1 } const _call-rax

public

# --- Public FFI, syscall, hook, and AOT/JIT compiler API --------------------
def dyn-begin
    0 c_pos!  aot_buf c_buf!  va c_va!  aot_bc c_bc!
    0 n_lib!  0 n_imp!  1 has_dyn!  0 o_mem!
    0 begin dup 288 lt while 0 e1 1 add repeat drop
    c_pos@ o_interp!  s" /lib64/ld-linux-x86-64.so.2" e-zstr
    c_pos@ o_interp@ sub sz_interp!
    align8  c_pos@ o_strtab!  0 e1
end

def need-lib  c_pos@ o_strtab@ sub n_lib@ lib_str! e-zstr n_lib@ 1 add n_lib! end
def imp-sym   c_pos@ o_strtab@ sub n_imp@ imp_str! e-zstr n_imp@ 1 add n_imp! end
def got-va    8 mul o_got@ add va add end

def dyn-end
    c_pos@ o_strtab@ sub sz_strtab!  align8
    c_pos@ o_symtab!  0 e8 0 e8 0 e8
    0 begin dup n_imp@ lt while dup imp_str@ e4 0x12 e1 0 e1 0 e2 0 e8 0 e8 1 add repeat drop
    c_pos@ o_hash!  1 e4 n_imp@ 1 add e4 0 e4
    0 begin dup n_imp@ 1 add lt while 0 e4 1 add repeat drop
    align8  c_pos@ o_rela!
    0 begin dup n_imp@ lt while 0 e8 6 e4 dup 1 add e4 0 e8 1 add repeat drop
    c_pos@ o_dyn!
    0 begin dup n_lib@ lt while 1 e8 dup lib_str@ e8 1 add repeat drop
    4 e8 o_hash@ va add e8    5 e8 o_strtab@ va add e8   6 e8 o_symtab@ va add e8
    7 e8 o_rela@ va add e8    8 e8 n_imp@ 24 mul e8      9 e8 24 e8
    10 e8 sz_strtab@ e8       11 e8 24 e8                0 e8 0 e8
    c_pos@ o_got!
    0 begin dup n_imp@ lt while
        dup 8 mul o_got@ add va add  over 24 mul o_rela@ add p8  0 e8 1 add
    repeat drop
end

def scall  # ( nr nargs -- )
    dup 5 gt if r9  pop-reg then  dup 4 gt if r8  pop-reg then
    dup 3 gt if r10 pop-reg then  dup 2 gt if rdx pop-reg then
    dup 1 gt if rsi pop-reg then  0   gt   if rdi pop-reg then
    syscall push-rax
end

def ccall  # ( got_va nargs -- )
    rbp push-r  rbp rsp mov64  -16 rsp 4 1 0x83 ri      # SysV 16-byte stack align
    dup 6 gt if
        dup 6 sub  dup 1 and if rsp 8 subi64 then
        begin dup while push-s 1 sub repeat drop
    then
    dup 5 gt if r9  pop-reg then  dup 4 gt if r8  pop-reg then
    dup 3 gt if rcx pop-reg then  dup 2 gt if rdx pop-reg then
    dup 1 gt if rsi pop-reg then  dup 0 gt if rdi pop-reg then
    drop  r10 mov64i  rax rax xor32  r10 2 0 0xff m0    # call qword [r10]
    rsp rbp mov64  rbp pop-r  push-rax
end

def hook  find-main word find 32 add @ add-hook end

def compile
    find-main dup zeq if drop exit then
    0 c_jit!  init-aot  drain-wl  resolve-fix  off_jctx finish-elf
end

def compile-repl
    0 has_dyn!  1 c_jit!  c_nhk@ tor
    'ctx      _jit-ctx  add-hook
    'run-hook _call-rax add-hook

    'repl init-aot  'jit-compile enqueue
    main_lat
    begin dup while dup 32 add @ dup if enqueue else drop then @ repeat drop
    0 begin dup rget lt while dup 2 mul 1 add c_hooks@ enqueue 1 add repeat drop
    drain-wl  resolve-fix

    align8  c_pos@ o_jit!  o_jit@ p_jit@ 4 add sub p_jit@ p4
    0 e8 off_jcode u8 shl e8 0 e8 off_bc u8 shl e8  0 e8 0 e8 0 e8 0 e8
    rget e8  c_exec@ e8 c_exr@ e8 c_sys@ e8 1 e8 c_get@ e8 c_put@ e8 0 e8
    0 begin dup rget lt while
        dup 2 mul dup c_hooks@ e8  1 add c_hooks@ bc-get e8  1 add
    repeat drop
    16 rget 2 mul add p_jitsz@ p4

    off_jend finish-elf  fromr c_nhk!  0 c_jit!
end


0 c_nhk!
'not    'x.not    add-hook   'and    'x.and    add-hook
'or     'x.or     add-hook   'xor    'x.xor    add-hook
'neg    'x.neg    add-hook   'sub    'x.sub    add-hook
'over   'x.over   add-hook   'rot    'x.rot    add-hook
'zeq    'x.zeq    add-hook   'eq     'x.eq     add-hook
'shl    'x.shl    add-hook   'mul    'x.mul    add-hook
'divmod 'x.divmod add-hook   'slt    'x.slt    add-hook
'key    'x.key    add-hook   'emit   'x.emit   add-hook

seal
