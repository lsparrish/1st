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

here@ latest@
marker -elf
const main_lat
const main_here
main_here 15 add 4 shr const main_u64s

# --- Runtime memory map & translator context slots -------------------------
0x4000000 const va              # Base load virtual address
0x100000 const sz_mem           # 128K u64 VM memory
0x010000 const sz_ds            # 64 KiB data stack
0x800000 const sz_bc            # 2M 32-bit BC_MAP entries
0x040000 const sz_jctx          # JIT translator context
0x200000 const sz_jcode         # JIT native code buffer

sz_mem                         const off_ds
off_ds    sz_ds    add         const off_bc
off_bc    sz_bc    add         const off_jctx
off_jctx  sz_jctx  add         const off_jcode
off_jcode sz_jcode add         const off_jend
off_jcode 16 sub               const off_in
off_jcode 8  sub               const off_argv

0    const c_pos                # Context slots (u64 slots relative to ctx)
1    const c_buf
2    const c_va
3    const c_bc
4    const c_nfix
5    const c_wh
6    const c_wt
7    const c_ip
8    const c_nhk
9    const c_exec
10   const c_exr
11   const c_sys
12   const c_jit
13   const c_get
14   const c_put
16   const c_hooks
144  const c_wl
2192 const c_fix

var aot_buf   var aot_ctx   var aot_bc
var o_interp  var sz_interp var o_strtab  var sz_strtab var o_symtab  var o_hash
var o_rela    var o_dyn     var o_got     var o_entry   var o_mem
var n_lib     var n_imp     var has_dyn
var p_rbx     var p_r15     var p_exp
var p_jit     var p_jitsz   var o_bye     var o_exp     var o_jit

16 4 shl allot const lib_str
32 4 shl allot const imp_str

def ctx    aot_ctx@ end         # Hooked to off_jctx<<1 in self-compiled JIT
def vget   4 shl ctx add @ end
def vset   4 shl ctx add ! end

# --- Packed-byte buffer & 32-bit bc_map accessors ---------------------------
def b-addr   dup 7 and 3 shl tor 7 not and 1 shl c_buf vget add fromr end
def eb-get   b-addr tor @ fromr shr 0xff and end

def eb-put
    b-addr tor
    dup @ 0xff rget shl not and
    rot 0xff and fromr shl or
    swap !
end

def bc-addr  dup 1 and 5 shl tor 1 not and 3 shl c_bc vget add fromr end
def bc-get   bc-addr tor @ fromr shr 0xffffffff and end

def bc-set
    bc-addr tor
    dup @ 0xffffffff rget shl not and
    rot 0xffffffff and fromr shl or
    swap !
end

# --- Byte emission helpers --------------------------------------------------
def e1  c_pos vget dup 1 add c_pos vset eb-put end
def e2  dup e1 8 shr e1 end
def e4  4 begin dup while 1 sub tor dup e1 8 shr fromr repeat drop drop end
def e8  8 begin dup while 1 sub tor dup e1 8 shr fromr repeat drop drop end
def eb  begin dup while 1 sub tor dup rget 3 shl shr e1 fromr repeat drop drop end
def align8   begin c_pos vget 7  and while 0 e1 repeat end
def align16  begin c_pos vget 15 and while 0 e1 repeat end

def p2  over over eb-put swap 8 shr swap 1 add eb-put end
def p4  4 begin dup while 1 sub tor over over eb-put swap 8 shr swap 1 add fromr repeat drop drop drop end
def p8  8 begin dup while 1 sub tor over over eb-put swap 8 shr swap 1 add fromr repeat drop drop drop end

def e-zstr  begin dup while over getu8 e1 swap 2 add swap 1 sub repeat drop drop 0 e1 end

# --- Dynamic ELF64 header & import table builder ----------------------------
def dyn-begin
    0 c_pos vset  aot_buf@ c_buf vset  va c_va vset  aot_bc@ c_bc vset
    0 n_lib!  0 n_imp!  1 has_dyn!  0 o_mem!
    0 begin dup 288 lt while 0 e1 1 add repeat drop
    c_pos vget o_interp!
    s" /lib64/ld-linux-x86-64.so.2" e-zstr
    c_pos vget o_interp@ sub sz_interp!
    align8
    c_pos vget o_strtab!  0 e1
end

def need-lib    # ( addr len -- )
    c_pos vget o_strtab@ sub
    n_lib@ 4 shl lib_str add !
    e-zstr
    n_lib@ 1 add n_lib!
end

def imp-sym     # ( addr len -- )
    c_pos vget o_strtab@ sub
    n_imp@ 4 shl imp_str add !
    e-zstr
    n_imp@ 1 add n_imp!
end

def dyn-end
    c_pos vget o_strtab@ sub sz_strtab!
    align8
    c_pos vget o_symtab!  0 e8 0 e8 0 e8
    0 begin dup n_imp@ lt while
        dup 4 shl imp_str add @ e4
        18 e1 0 e1 0 e2 0 e8 0 e8 1 add
    repeat drop
    c_pos vget o_hash!  1 e4 n_imp@ 1 add e4 0 e4
    0 begin dup n_imp@ 1 add lt while 0 e4 1 add repeat drop
    align8
    c_pos vget o_rela!
    0 begin dup n_imp@ lt while
        0 e8 6 e4 dup 1 add e4 0 e8 1 add
    repeat drop
    c_pos vget o_dyn!
    0 begin dup n_lib@ lt while
        1 e8 dup 4 shl lib_str add @ e8 1 add
    repeat drop
    4  e8 o_hash@   va add e8
    5  e8 o_strtab@ va add e8
    6  e8 o_symtab@ va add e8
    7  e8 o_rela@   va add e8
    8  e8 n_imp@ 24 mul e8
    9  e8 24 e8
    10 e8 sz_strtab@ e8
    11 e8 24 e8
    0  e8 0 e8
    c_pos vget o_got!
    0 begin dup n_imp@ lt while
        dup 8 mul o_got@ add va add
        over 24 mul o_rela@ add p8
        0 e8 1 add
    repeat drop
end

def got-va  8 mul o_got@ add va add end

def phdr  # ( p_type p_flags p_offset p_vaddr p_filesz p_memsz p_align idx -- )
    56 mul 64 add tor
    rget 48 add p8  rget 40 add p8  rget 32 add p8
    dup rget 24 add p8  rget 16 add p8  rget 8  add p8
    rget 4  add p4  fromr p4
end

def ehdr  # ( phnum -- )
    127 0 eb-put 'E 1 eb-put 'L 2 eb-put 'F 3 eb-put 2 4 eb-put 1 5 eb-put 1 6 eb-put
    2 16 p2 62 18 p2 1 20 p4
    o_entry@ va add 24 p8
    64 32 p8 64 52 p2 56 54 p2 56 p2
end

def dump-elf
    0 begin dup c_pos vget lt while dup eb-get emit 1 add repeat drop
end

# --- Symbolic x86-64 mini-encoder (r14 = 64-bit DS pointer) -----------------
0 const rax   1 const rcx   2 const rdx   7 const rdi
def rsp-      0x4883ec 3 eb e1 end                      # sub rsp, imm8
def rsp+      0x4883c4 3 eb e1 end                      # add rsp, imm8
def mov-eax   0xb8 e1 e4 end                            # mov eax, imm32
def mov-ecx   0xb9 e1 e4 end                            # mov ecx, imm32
def mov-edx   0xba e1 e4 end                            # mov edx, imm32
def mov-edi   0xbf e1 e4 end                            # mov edi, imm32
def cmp-rax   0x4883f8 3 eb e1 end                      # cmp rax, imm8
def cmp-ecx   0x83f9 2 eb e1 end                        # cmp ecx, imm8
def rbx@32    0x8b e1 swap 3 shl 0x83 or e1 e4 end      # ( reg disp32 -- )
def rbx!32    0x89 e1 swap 3 shl 0x83 or e1 e4 end      # ( reg disp32 -- )
def rbx@64    0x48 e1 rbx@32 end                        # ( reg disp32 -- )
def rbx!64    0x48 e1 rbx!32 end                        # ( reg disp32 -- )

# Structured forward/backward x86-64 branches (8-bit short & 32-bit near)
def mark8     c_pos vget end
def back8     e1 c_pos vget 1 add sub e1 end
def fwd8      e1 c_pos vget 0 e1 end
def then8     c_pos vget over 1 add sub swap eb-put end
def fwd32     0x0f e1 e1 c_pos vget 0 e4 end
def then32    c_pos vget over 4 add sub swap p4 end
def jb>       0x72 fwd8 end    def jae>     0x73 fwd8 end
def jz>       0x74 fwd8 end    def jnz>     0x75 fwd8 end
def jns>      0x79 fwd8 end    def jmp>     0xeb fwd8 end
def jnz32>    0x85 fwd32 end   def jnz<     0x75 back8 end
def ds-rm     0x49 e1 e1 3 shl 0x46 or e1 e1 end        # ( disp8 reg op -- )
def ld-ds     0x8b ds-rm end                            # mov reg, [r14+disp8]
def st-ds     0x89 ds-rm end                            # mov [r14+disp8], reg

def ds-       0x4983ee 3 eb e1 end                      # sub r14, imm8
def ds+       0x4983c6 3 eb e1 end                      # add r14, imm8
def push-rax  0x498906 3 eb 8 ds+ end                   # mov [r14], rax; add r14, 8
def pop-r     8 ds- e1 0x8b e1 e1 end
def pop-rax   0x06 0x49 pop-r end
def pop-rcx   0x0e 0x49 pop-r end
def pop-rdx   0x16 0x49 pop-r end
def pop-rsi   0x36 0x49 pop-r end
def pop-rdi   0x3e 0x49 pop-r end
def pop-r8    0x06 0x4d pop-r end
def pop-r9    0x0e 0x4d pop-r end
def pop-r10   0x16 0x4d pop-r end
def push-s    8 ds- 0x41ff36 3 eb end                   # sub r14, 8; push [r14]

def alu       pop-rax -8 rax rot ds-rm end
def unop      -8 swap 0xf7 ds-rm end
def sh-op     pop-rcx -8 swap 0xd3 ds-rm end
def set-tos   0x0f e1 e1 0xc0 e1 0x480fb6c0 4 eb 0x48f7d8 3 eb -8 rax st-ds end

def x.lit     0x48b8 2 eb e8 push-rax end
def x.dup     -8 rax ld-ds push-rax end
def x.drop    8 ds- end
def x.swap    -8 rax ld-ds -16 rax 0x87 ds-rm -8 rax st-ds end
def x.over    -16 rax ld-ds push-rax end
def x.rot     -24 rax ld-ds -16 rcx ld-ds -8 rdx ld-ds
              -24 rcx st-ds -16 rdx st-ds -8 rax st-ds end

def x.add     0x01 alu end
def x.sub     0x29 alu end
def x.and     0x21 alu end
def x.or      0x09 alu end
def x.xor     0x31 alu end
def x.not     2 unop end
def x.neg     3 unop end
def x.nand    x.and x.not end
def x.shl     4 sh-op end
def x.shr     5 sh-op end
def x.mul     8 ds- -8 rax ld-ds 0x490faf06 4 eb -8 rax st-ds end
def x.divmod  -16 rax ld-ds 0x4899 2 eb -8 7 0xf7 ds-rm
              -16 rdx st-ds -8 rax st-ds end
def x.eq      pop-rax -8 rax 0x39 ds-rm 0x94 set-tos end
def x.lt      pop-rax -8 rax 0x39 ds-rm 0x92 set-tos end
def x.slt     pop-rax -8 rax 0x39 ds-rm 0x9c set-tos end
def x.zeq     0x49837ef800 5 eb 0x94 set-tos end
def x.tor     pop-rax 0x50 e1 end
def x.fromr   0x58 e1 push-rax end
def x.ret     0xc3 e1 end

# --- Linux syscalls & SysV C FFI --------------------------------------------
def syscall   0xb8 e1 e4 0x0f05 2 eb end
def x.bye     0x31ffb8 3 eb 231 e4 0x0f05 2 eb end

def scall     # ( nr nargs -- )
    dup 5 gt if pop-r9  then
    dup 4 gt if pop-r8  then
    dup 3 gt if pop-r10 then
    dup 2 gt if pop-rdx then
    dup 1 gt if pop-rsi then
    0 gt     if pop-rdi then
    syscall push-rax
end

def ccall     # ( got_va nargs -- )
    0x554889e5 4 eb                             # push rbp; mov rbp, rsp
    0x4883e4f0 4 eb                             # and rsp, -16
    dup 6 gt if
        dup 6 sub
        dup 1 and if 0x4883ec08 4 eb then       # sub rsp, 8
        begin dup while push-s 1 sub repeat drop
    then
    dup 5 gt if pop-r9  then
    dup 4 gt if pop-r8  then
    dup 3 gt if pop-rcx then
    dup 2 gt if pop-rdx then
    dup 1 gt if pop-rsi then
    dup 0 gt if pop-rdi then
    drop
    0x49ba 2 eb e8                              # mov r10, got_va
    0x31c0 2 eb                                 # xor eax, eax
    0x41ff12 3 eb                               # call qword [r10]
    0x4889ec5d 4 eb                             # mov rsp, rbp; pop rbp
    push-rax
end

def x.emit
    8 ds- 0x418a06 3 eb                         # mov al, [r14]
    8 rsp- 0x880424 3 eb                        # mov [rsp], al
    1 mov-edi 0x4889e6 3 eb 1 mov-edx 1 syscall # write(1, rsp, 1)
    8 rsp+
end

def x.key
    8 rsp-
    c_jit vget if
        rdi off_in rbx@32 0x85ff 2 eb jnz>              # fd != 0 -> .read (p1)
        rcx off_argv rbx@64 0x4885c9 3 eb jz>           # argp == 0 -> .read (p2)
        0x488b39 3 eb 0x4883c108 4 eb                   # rdi = *rcx; rcx += 8
        rcx off_argv rbx!64 0x4885ff 3 eb jnz>          # path != NULL -> .open
        rdi off_argv rbx!64 jmp>                        # NULL -> clear argp, .read (p3)
        swap then8                                      # .open:
        0x31f631d2 4 eb 2 syscall                       # open(rdi, 0, 0)
        0x4885c0 3 eb jns>                              # fd >= 0 -> .opened
        1 mov-edi 60 syscall                            # exit(1) on open failure
        then8                                           # .opened:
        rax off_in rbx!32 0x89c7 2 eb                   # in_fd = fd; edi = fd
        then8 then8 then8                               # .read: patch p3, p2, p1
        0x31c0 2 eb 0x4889e6 3 eb 1 mov-edx 0x0f05 2 eb # read(edi, rsp, 1)
        1 cmp-rax jnz>                                  # != 1 -> .eof
        0x0fb60424 4 eb jmp>                            # eax = byte [rsp] -> .done (d1)
        swap then8                                      # .eof:
        rdi off_in rbx@32 0x85ff 2 eb jnz>              # file fd -> .close
        0x48c7c0 3 eb -1 e4 jmp>                        # stdin EOF -> -1 -> .done (d2)
        swap then8                                      # .close:
        3 syscall                                       # close(edi)
        0x31c0 2 eb rax off_in rbx!32                   # in_fd = 0
        10 mov-eax                                      # synthetic '\n' between files
        then8 then8                                     # .done: patch d2, d1
    else
        0x31c031ff 4 eb 0x4889e6 3 eb 1 mov-edx 0x0f05 2 eb
        1 cmp-rax 0x0fb60424 4 eb
        0x48c7c2 3 eb -1 e4 0x480f45c2 4 eb
    then
    8 rsp+ push-rax
end

# --- Dictionary lookup & intrinsic hooks ------------------------------------
def find-dict
    word hash tor
    begin dup while
        dup 48 add @ 2 eq zeq if
            dup 16 add @ fromr dup tor eq if
                fromr drop 32 add @ exit
            then
        then
        @
    repeat
    fromr drop
end

def find-main  main_lat find-dict end

def add-hook
    c_nhk vget 2 mul c_hooks add
    dup tor 1 add vset
    fromr vset
    c_nhk vget 1 add c_nhk vset
end

def hook  find-main word find 32 add @ add-hook end

def find-hook
    tor
    0 begin dup c_nhk vget lt while
        dup 2 mul c_hooks add
        dup vget fromr dup tor eq if
            1 add vget swap drop fromr drop exit
        then
        drop 1 add
    repeat
    drop fromr drop 0
end

def run-hook  swap drop exec end
def _call-rax pop-rax x.drop 0xffd0 2 eb end
def _jit-ctx  off_jctx 1 shl x.lit end

# --- 16-op u4-stream AOT/JIT translator -------------------------------------
def dec-lit
    c_ip vget getu4 dup zeq if drop 16 then
    c_ip vget 1 add c_ip vset
    0 over
    begin dup while
        1 sub tor
        4 shl c_ip vget getu4 or
        c_ip vget 1 add c_ip vset
        fromr
    repeat drop
    swap dup 16 lt if
        4 mul tor
        dup 1 rget 1 sub shl and if -1 fromr shl or else fromr drop then
    else drop then
end

def add-fix
    c_nfix vget 2 mul c_fix add
    c_pos vget over vset
    1 add vset
    c_nfix vget 1 add c_nfix vset
end

def enqueue
    dup bc-get if drop exit then
    c_wt vget c_wl add vset
    c_wt vget 1 add c_wt vset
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

def cur-va    c_va vget c_pos vget add end
def rel32     cur-va 4 add sub e4 end
def rel-call  0xe8 e1 rel32 end
def rel-jmp   0xe9 e1 rel32 end

def xlate-call
    dup find-hook dup if run-hook exit then
    drop
    dup bc-get dup if swap drop rel-call exit then
    drop
    0xe8 e1 dup add-fix 0 e4 enqueue
end

def emit-jcc0
    8 ds- 0x49833e00 4 eb 0x0f84 2 eb dup add-fix 0 e4 enqueue
end

def emit-sys
    dup 1 eq if drop x.key  1 exit then
    dup 2 eq if drop x.emit 1 exit then
    drop 0x0f0b 2 eb 0
end

def xlate-op
    c_ip vget getu4 c_ip vget 1 add c_ip vset
    dup 0 eq if drop x.ret 0 exit then
    dup 1 eq if
        drop dec-lit
        c_ip vget getu4
        dup 3  eq if
            drop c_ip vget 1 add c_ip vset
            dup zeq if drop x.bye 0 exit then
            xlate-call 1 exit
        then
        dup 2  eq if drop c_ip vget 1 add c_ip vset emit-jcc0  1 exit then
        dup 15 eq if drop c_ip vget 1 add c_ip vset emit-sys     exit then
        over zeq swap 1 eq and if
            c_ip vget tor c_ip vget 1 add c_ip vset dec-lit
            c_ip vget getu4 2 eq if
                fromr drop swap drop
                c_ip vget 1 add c_ip vset
                0xe9 e1 dup add-fix 0 e4 enqueue
                0 exit
            then
            drop fromr c_ip vset
        then
        c_jit vget zeq if dup is-main-xt if dup enqueue then then
        x.lit 1 exit
    then
    dup 2  eq if
        drop
        16 ds-
        0x49833e00 4 eb 0x7509 2 eb             # cmp qword [r14], 0; jnz +9
        8 rax ld-ds c_exr vget rel-jmp
        1 exit
    then
    dup 3  eq if drop c_exec vget rel-call 1 exit then
    dup 4  eq if drop x.dup    1 exit then
    dup 5  eq if drop x.drop   1 exit then
    dup 6  eq if drop x.swap   1 exit then
    dup 7  eq if drop x.tor    1 exit then
    dup 8  eq if drop x.fromr  1 exit then
    dup 9 eq if
        drop
        c_ip vget getu4 dup zeq if drop 16 then
        c_ip vget 1 add c_ip vset
        0xb9 e1 e4 c_get vget rel-call 1 exit
    then
    dup 10 eq if
        drop
        c_ip vget getu4 dup zeq if drop 16 then
        c_ip vget 1 add c_ip vset
        0xb9 e1 e4 c_put vget rel-call 1 exit
    then
    dup 11 eq if drop x.add    1 exit then
    dup 12 eq if drop x.nand   1 exit then
    dup 13 eq if drop x.shr    1 exit then
    dup 14 eq if drop x.lt     1 exit then
    drop c_sys vget rel-call 1
end

def xlate-from
    c_ip vset
    begin
        c_ip vget bc-get dup if rel-jmp exit then
        drop
        cur-va c_ip vget bc-set
        xlate-op
    while repeat
end

def resolve-fix
    0 begin dup c_nfix vget lt while
        dup 2 mul c_fix add
        dup vget swap 1 add vget
        bc-get
        over c_va vget add 4 add sub
        swap p4
        1 add
    repeat drop
end

def drain-wl
    begin c_wh vget c_wt vget lt while
        c_wh vget c_wl add vget
        c_wh vget 1 add c_wh vset
        dup bc-get if drop else xlate-from then
    repeat
end

def jit-compile  # ( xt -- native_va )
    0 c_nfix vset  0 c_wh vset  0 c_wt vset
    dup enqueue
    drain-wl
    resolve-fix
    bc-get
end

# --- Unified ELF prologue, exports, and AOT/JIT builders --------------------
def emit-stubs
    cur-va c_exec vset
    pop-rax
    cur-va c_exr vset
    0x4885c0 3 eb 0x0f84 2 eb o_bye@ rel32     # test rax, rax; jz o_bye
    0x418b0c87 4 eb 0x85c9 2 eb                 # mov ecx, [r15+rax*4]; test ecx, ecx
    0x7402 2 eb 0xffe1 2 eb                     # jz +2; jmp rcx
    c_jit vget if
        push-rax
        0xe8 e1 'jit-compile add-fix 0 e4
        pop-rax
        0xffe0 2 eb                             # jmp rax
    else
        0x0f0b 2 eb                             # ud2
    then

    # o_sys: dynamic sys dispatcher
    cur-va c_sys vset
    pop-rax
    1 cmp-rax jnz32> x.key  x.ret then32
    2 cmp-rax jnz>   x.emit x.ret then8
    0x0f0b 2 eb

    # o_get: ( ecx=width, [r14-8]=addr -- [r14-8]=val )
    cur-va c_get vset
    -8 rax ld-ds
    0x483d 2 eb va e4 jb>
    0x488b00 3 eb -8 rax st-ds x.ret
    then8
    16 cmp-ecx jnz>
    0xa80f 2 eb jnz>
    0x48c1e804 4 eb 0x488b04c3 4 eb -8 rax st-ds x.ret
    then8 then8
    0x4889c7 3 eb 0x31c0 2 eb 0x4189c8 3 eb
    mark8
    0x4889fa 3 eb 0x48c1ea04 4 eb 0x488b14d3 4 eb
    0x89f9 2 eb 0xf7d1 2 eb 0x83e10f 3 eb 0xc1e102 3 eb
    0x48d3ea 3 eb 0x83e20f 3 eb 0x48c1e004 4 eb 0x4809d0 3 eb
    0x48ffc7 3 eb 0x41ffc8 3 eb jnz<
    -8 rax st-ds x.ret

    # o_put: ( ecx=width, [r14-8]=addr, [r14-16]=val -- )
    cur-va c_put vset
    16 ds-
    8 rax ld-ds
    0 6 0x8b ds-rm
    0x483d 2 eb va e4 jb>
    0x488930 3 eb x.ret
    then8
    16 cmp-ecx jnz>
    0xa80f 2 eb jnz>
    c_jit vget if
        0x483d 2 eb 0x200000 e4 jae>
        0x498d3c87 4 eb 0x31d2 2 eb 8 mov-ecx
        mark8 0x488917 3 eb 0x4883c708 4 eb 0xffc9 2 eb jnz<
        then8
    then
    0x48c1e804 4 eb 0x488934c3 4 eb x.ret
    then8 then8
    0x4889c7 3 eb 0x4189c8 3 eb
    mark8
    c_jit vget if
        0x4881ff 3 eb 0x200000 e4 jae>
        0x41c704bf 4 eb 0 e4
        then8
    then
    0x418d48ff 4 eb 0xc1e102 3 eb 0x4889f0 3 eb 0x48d3e8 3 eb 0x83e00f 3 eb
    0x89f9 2 eb 0xf7d1 2 eb 0x83e10f 3 eb 0xc1e102 3 eb
    0x4889fa 3 eb 0x48c1ea04 4 eb 0x4c8d0cd3 4 eb
    0x41ba 2 eb 15 e4 0x49d3e2 3 eb 0x49f7d2 3 eb 0x4d2111 3 eb
    0x48d3e0 3 eb 0x490901 3 eb
    0x48ffc7 3 eb 0x41ffc8 3 eb jnz<
    x.ret
end

def init-aot
    has_dyn@ zeq if
        0 c_pos vset  aot_buf@ c_buf vset  va c_va vset  aot_bc@ c_bc vset
        0 begin dup 120 lt while 0 e1 1 add repeat drop
    then
    0 begin dup 65536 lt while 0 over 4 shl aot_bc@ add ! 1 add repeat drop
    0 c_nfix vset  0 c_wh vset  0 c_wt vset

    # _start: rbx=MEM_VA, r14=DS_VA, r15=BC_MAP_VA
    c_pos vget o_entry!
    0x48bb 2 eb c_pos vget p_rbx! 0 e8
    0x4c8db3 3 eb off_ds e4                     # lea r14, [rbx + off_ds]
    0x49bf 2 eb c_pos vget p_r15! 0 e8

    # Unpack exports into [r15 + xt*4]
    0x488d35 3 eb c_pos vget p_exp! 0 e4
    0xad85c07409 5 eb                           # lodsd; test eax, eax; jz +9
    0x89c1ad 3 eb 0x4189048f 4 eb 0xebf2 2 eb   # mov ecx, eax; lodsd; mov [r15+rcx*4], eax; jmp -14

    # Optional JIT state copy into [rbx + off_jctx] + save &argv[1]
    c_jit vget if
        0x488d4424 4 eb 16 e1                   # lea rax, [rsp+16] (&argv[1])
        rax off_argv rbx!64
        0x488d35 3 eb c_pos vget p_jit!   0 e4
        0x488dbb 3 eb off_jctx e4
        0xb9 e1       c_pos vget p_jitsz! 0 e4
        0xf348a5 3 eb                           # rep movsq
    then

    0xe8 e1 dup add-fix 0 e4 enqueue
    cur-va o_bye!
    x.bye
    emit-stubs
end

def finish-elf  # ( memsz_extra -- )
    tor
    align8
    c_pos vget o_exp!
    main_lat
    begin dup while
        dup 32 add @ dup if
            dup bc-get dup if
                swap e4 e4
            else drop drop then
        else drop then
        @
    repeat drop
    0 e4
    o_exp@ p_exp@ 4 add sub p_exp@ p4

    align16
    c_pos vget o_mem!
    0 begin dup main_u64s lt while
        dup here 4 shr eq if main_here
        else dup latest 4 shr eq if main_lat
        else dup 4 shl @
        then then
        e8 1 add
    repeat drop

    o_mem@ va add
    dup p_rbx@ p8
    dup off_bc add p_r15@ p8
    c_jit vget if
        dup off_jcode add o_jit@ 16 add p8
    then
    drop

    has_dyn@ if
        4 ehdr
        6 4 64 64 va add 224 224 8 0 phdr
        3 4 o_interp@ dup va add sz_interp@ dup 1 1 phdr
        1 7 0 va c_pos vget o_mem@ fromr add 4096 2 phdr
        2 6 o_dyn@ dup va add o_got@ o_dyn@ sub dup 8 3 phdr
    else
        1 ehdr
        1 7 0 va c_pos vget o_mem@ fromr add 4096 0 phdr
    then
    dump-elf
    0 has_dyn!
end

# Drop-in AOT compiler: compile <word> -> standalone 64-bit x86-64 ELF64 on stdout
def compile
    find-main dup zeq if drop exit then
    0 c_jit vset
    init-aot
    drain-wl
    resolve-fix
    off_jctx finish-elf
end

# Self-compiling JIT REPL emitter: compile-repl -> standalone ./repl ELF64 on stdout
def compile-repl
    0 has_dyn!  1 c_jit vset
    c_nhk vget tor
    'ctx      '_jit-ctx  add-hook
    'run-hook '_call-rax add-hook

    'repl init-aot
    'jit-compile enqueue
    main_lat
    begin dup while
        dup 32 add @ dup if enqueue else drop then
        @
    repeat drop
    0 begin dup rget lt while
        dup 2 mul c_hooks 1 add add vget enqueue
        1 add
    repeat drop
    drain-wl
    resolve-fix

    align8
    c_pos vget o_jit!
    o_jit@ p_jit@ 4 add sub p_jit@ p4
    0 e8 off_jcode 1 shl e8 0 e8 off_bc 1 shl e8
    0 e8 0 e8 0 e8 0 e8
    rget e8
    c_exec vget e8 c_exr vget e8 c_sys vget e8 1 e8 c_get vget e8 c_put vget e8 0 e8
    0 begin dup rget lt while
        dup 2 mul c_hooks add
        dup vget e8
        1 add vget bc-get e8
        1 add
    repeat drop
    16 rget 2 mul add p_jitsz@ p4

    off_jend finish-elf
    fromr c_nhk vset
    0 c_jit vset
end

# --- Allocate AOT buffers after code (keeps XTs within 64K-u64 bc_map) ---
262144  allot aot_buf!
166144  allot aot_ctx!
1048576 allot aot_bc!

0 c_nhk vset
'not    'x.not    add-hook
'and    'x.and    add-hook
'or     'x.or     add-hook
'xor    'x.xor    add-hook
'neg    'x.neg    add-hook
'sub    'x.sub    add-hook
'over   'x.over   add-hook
'rot    'x.rot    add-hook
'zeq    'x.zeq    add-hook
'eq     'x.eq     add-hook
'shl    'x.shl    add-hook
'mul    'x.mul    add-hook
'divmod 'x.divmod add-hook
'slt    'x.slt    add-hook
'key    'x.key    add-hook
'emit   'x.emit   add-hook
