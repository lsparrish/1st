# elf64.4th - Unified x86-64 ELF64 AOT compiler, FFI builder, and self-compiling JIT
# Runs on 1st (vm.c + 1st.4th / ./repl).
#
# Usage:
#   compile. <word>                      Compile 1st Forth word to ELF64 on stdout
#   hook. <forth-word> <emitter-word>    Bind a Forth stub XT to a custom native emitter
#   compile-repl.                        Emit self-compiled JIT ./repl ELF64 on stdout
#
# Register convention in compiled ELF64:
#   r14 = 64-bit data stack pointer ([r14-8] = TOS, grows upward)
#   r12 = 64-bit data stack base (for depth)
#   rbx = VM mem[0..131071] base (8-byte cells)
#   r15 = BC_MAP base (32-bit native VA per nibble addr)
#   rsp = native return stack (16-byte aligned across ccall invocations)

4096 arena

0x400000 const. va          # Base load virtual address
def. ctx 0x4000 .end        # Translator context (cell 16384 in AOT, JIT_STATE_VA in JIT)

# Relocatable context accessors (0..15 header, 16..143 hooks, 144..2191 wl, 2192..10383 fixups)
def. v-addr  ctx. dup 0x20000 lt if add else swap 3 shl add then .end
def. vget    v-addr. @@ .end
def. vset    v-addr. !! .end

# AOT-only ELF builder state (strictly in 27000..32767, disjoint from ctx and bc_map)
27000 const. vp
27001 vp.!!
def. var
    vp.@@ dup 1 add vp.!!
    word hash align here@@ 64 add latest@@ 0 mkentry
    emitlit 0,
.end

var. o_interp  var. o_strtab  var. sz_strtab var. o_symtab  var. o_hash
var. o_rela    var. o_dyn     var. o_got     var. o_entry   var. o_mem
var. n_imp     var. has_dyn   var. main_here var. main_cells
var. main_lat  var. p_rbx     var. p_r12     var. p_r15     var. p_exp
var. p_jit     var. p_jitsz   var. o_bye     var. o_exp     var. o_jit

27200 const. imp_str        # 32 x 1-cell .dynstr offsets

# --- Packed-byte buffer & 32-bit bc_map accessors ---------------------------
def. b-addr
    dup 7 and 3 shl tor 3 shr
    1 vget. dup 0x20000 lt if add else swap 3 shl add then
    fromr
.end

def. getb  b-addr. tor @@ fromr shr 0xff and .end

def. putb
    b-addr. tor
    dup @@ 0xff rget shl not and
    rot 0xff and fromr shl or
    swap !!
.end

def. bc-addr
    dup 1 and 5 shl tor 1 shr
    3 vget. dup 0x20000 lt if add else swap 3 shl add then
    fromr
.end

def. bc-get  bc-addr. tor @@ fromr shr 0xffffffff and .end

def. bc-set
    bc-addr. tor
    dup @@ 0xffffffff rget shl not and
    rot 0xffffffff and fromr shl or
    swap !!
.end

# --- Byte emission helpers --------------------------------------------------
def. e1  0 vget. dup 1 add 0 vset. putb. .end
def. e2  dup e1. 8 shr e1. .end
def. e4  4 begin dup while 1 sub tor dup e1. 8 shr fromr repeat drop drop .end
def. e8  8 begin dup while 1 sub tor dup e1. 8 shr fromr repeat drop drop .end
def. align8   begin 0 vget. 7  and while 0 e1. repeat .end
def. align16  begin 0 vget. 15 and while 0 e1. repeat .end

def. p1  putb. .end
def. p2  over over p1. swap 8 shr swap 1 add p1. .end
def. p4  4 begin dup while 1 sub tor over over p1. swap 8 shr swap 1 add fromr repeat drop drop drop .end
def. p8  8 begin dup while 1 sub tor over over p1. swap 8 shr swap 1 add fromr repeat drop drop drop .end

def. s0  begin key dup 96 eq if drop 0 e1. exit then e1. again .end

# --- Dynamic ELF64 header & import table builder ----------------------------
def. dyn-begin
    0 0 vset.  0x2000 1 vset.  va. 2 vset.  0x8000 3 vset.
    0 n_imp.!!  1 has_dyn.!!  0 o_mem.!!
    0 begin dup 288 lt while 0 e1. 1 add repeat drop
    0 vget. o_interp.!!
    47 e1. 108 e1. 105 e1. 98 e1. 54 e1. 52 e1. 47 e1.
    108 e1. 100 e1. 45 e1. 108 e1. 105 e1. 110 e1. 117 e1. 120 e1. 45 e1.
    120 e1. 56 e1. 54 e1. 45 e1. 54 e1. 52 e1. 46 e1. 115 e1. 111 e1. 46 e1. 50 e1. 0 e1.
    align8.
    0 vget. o_strtab.!!  0 e1.
.end

def. need-lib  s0. .end

def. imp-sym
    0 vget. o_strtab.@@ sub
    n_imp.@@ imp_str. add !!
    s0.
    n_imp.@@ dup 1 add n_imp.!!
.end

def. dyn-end
    0 vget. o_strtab.@@ sub sz_strtab.!!
    align8.
    0 vget. o_symtab.!!  0 e8. 0 e8. 0 e8.
    0 begin dup n_imp.@@ lt while
        dup imp_str. add @@ e4.
        18 e1. 0 e1. 0 e2. 0 e8. 0 e8. 1 add
    repeat drop
    0 vget. o_hash.!!  1 e4. n_imp.@@ 1 add e4. 0 e4.
    0 begin dup n_imp.@@ 1 add lt while 0 e4. 1 add repeat drop
    align8.
    0 vget. o_rela.!!
    0 begin dup n_imp.@@ lt while
        0 e8. 6 e4. dup 1 add e4. 0 e8. 1 add
    repeat drop
    0 vget. o_dyn.!!
    1  e8. 1 e8.
    4  e8. o_hash.@@   va. add e8.
    5  e8. o_strtab.@@ va. add e8.
    6  e8. o_symtab.@@ va. add e8.
    7  e8. o_rela.@@   va. add e8.
    8  e8. n_imp.@@ 24 mul e8.
    9  e8. 24 e8.
    10 e8. sz_strtab.@@ e8.
    11 e8. 24 e8.
    0  e8. 0 e8.
    0 vget. o_got.!!
    0 begin dup n_imp.@@ lt while
        dup 8 mul o_got.@@ add va. add
        over 24 mul o_rela.@@ add p8.
        0 e8. 1 add
    repeat drop
.end

def. got-va  8 mul o_got.@@ add va. add .end

def. phdr  # ( p_type p_flags p_offset p_vaddr p_filesz p_memsz p_align idx -- )
    56 mul 64 add tor
    rget 48 add p8.  rget 40 add p8.  rget 32 add p8.
    dup rget 24 add p8.  rget 16 add p8.  rget 8  add p8.
    rget 4  add p4.  fromr p4.
.end

def. ehdr  # ( phnum -- )
    127 0 p1. 69 1 p1. 76 2 p1. 70 3 p1. 2 4 p1. 1 5 p1. 1 6 p1.
    2 16 p2. 62 18 p2. 1 20 p4.
    o_entry.@@ va. add 24 p8.
    64 32 p8. 64 52 p2. 56 54 p2. 56 p2.
.end

def. dump-elf
    0 begin dup 0 vget. lt while dup getb. emit 1 add repeat drop
.end

# --- Symbolic x86-64 mini-encoder (r14 = 64-bit DS pointer) -----------------
def. ds-       0x49 e1. 0x83 e1. 0xee e1. e1. .end
def. ds+       0x49 e1. 0x83 e1. 0xc6 e1. e1. .end
def. push-rax  0x49 e1. 0x89 e1. 0x06 e1. 8 ds+. .end
def. pop-r     8 ds-. e1. 0x8b e1. e1. .end
def. pop-rax   0x06 0x49 pop-r. .end
def. pop-rcx   0x0e 0x49 pop-r. .end
def. pop-rdx   0x16 0x49 pop-r. .end
def. pop-rsi   0x36 0x49 pop-r. .end
def. pop-rdi   0x3e 0x49 pop-r. .end
def. pop-r8    0x06 0x4d pop-r. .end
def. pop-r9    0x0e 0x4d pop-r. .end
def. pop-r10   0x16 0x4d pop-r. .end
def. push-s    8 ds-. 0x41 e1. 0xff e1. 0x36 e1. .end

def. alu       pop-rax. 0x49 e1. e1. 0x46 e1. 0xf8 e1. .end
def. unop      0x49 e1. 0xf7 e1. e1. 0xf8 e1. .end
def. sh-op     pop-rcx. 0x49 e1. 0xd3 e1. e1. 0xf8 e1. .end
def. set-tos   0x0f e1. e1. 0xc0 e1. 0x48 e1. 0x0f e1. 0xb6 e1. 0xc0 e1.
               0x48 e1. 0xf7 e1. 0xd8 e1. 0x49 e1. 0x89 e1. 0x46 e1. 0xf8 e1. .end

def. lit       0x48 e1. 0xb8 e1. e8. push-rax. .end
def. dup       0x49 e1. 0x8b e1. 0x46 e1. 0xf8 e1. push-rax. .end
def. drop      8 ds-. .end
def. swap      0x49 e1. 0x8b e1. 0x46 e1. 0xf8 e1.
               0x49 e1. 0x87 e1. 0x46 e1. 0xf0 e1.
               0x49 e1. 0x89 e1. 0x46 e1. 0xf8 e1. .end
def. over      0x49 e1. 0x8b e1. 0x46 e1. 0xf0 e1. push-rax. .end
def. rot       0x49 e1. 0x8b e1. 0x46 e1. 0xe8 e1.
               0x49 e1. 0x8b e1. 0x4e e1. 0xf0 e1.
               0x49 e1. 0x8b e1. 0x56 e1. 0xf8 e1.
               0x49 e1. 0x89 e1. 0x4e e1. 0xe8 e1.
               0x49 e1. 0x89 e1. 0x56 e1. 0xf0 e1.
               0x49 e1. 0x89 e1. 0x46 e1. 0xf8 e1. .end

def. add       0x01 alu. .end
def. sub       0x29 alu. .end
def. and       0x21 alu. .end
def. or        0x09 alu. .end
def. xor       0x31 alu. .end
def. not       0x56 unop. .end
def. neg       0x5e unop. .end
def. nand      and. not. .end
def. shl       0x66 sh-op. .end
def. shr       0x6e sh-op. .end
def. mul       8 ds-. 0x49 e1. 0x8b e1. 0x46 e1. 0xf8 e1.
               0x49 e1. 0x0f e1. 0xaf e1. 0x06 e1.
               0x49 e1. 0x89 e1. 0x46 e1. 0xf8 e1. .end
def. divmod    0x49 e1. 0x8b e1. 0x46 e1. 0xf0 e1. 0x48 e1. 0x99 e1.
               0x49 e1. 0xf7 e1. 0x7e e1. 0xf8 e1.
               0x49 e1. 0x89 e1. 0x56 e1. 0xf0 e1.
               0x49 e1. 0x89 e1. 0x46 e1. 0xf8 e1. .end
def. eq        pop-rax. 0x49 e1. 0x39 e1. 0x46 e1. 0xf8 e1. 0x94 set-tos. .end
def. lt        pop-rax. 0x49 e1. 0x39 e1. 0x46 e1. 0xf8 e1. 0x9c set-tos. .end
def. zeq       0x49 e1. 0x83 e1. 0x7e e1. 0xf8 e1. 0 e1. 0x94 set-tos. .end
def. tor       pop-rax. 0x50 e1. .end
def. fromr     0x58 e1. push-rax. .end
def. ret       0xc3 e1. .end

# --- Linux syscalls & SysV C FFI --------------------------------------------
def. syscall   0xb8 e1. e4. 0x0f e1. 0x05 e1. .end
def. bye       pop-rdi. 231 syscall. .end
def. sys-open  pop-rdx. pop-rsi. pop-rdi. 2   syscall. push-rax. .end
def. sys-read  pop-rdx. pop-rsi. pop-rdi. 0   syscall. push-rax. .end
def. sys-write pop-rdx. pop-rsi. pop-rdi. 1   syscall. push-rax. .end
def. sys-close pop-rdi.                   3   syscall. push-rax. .end
def. sys-fstat pop-rsi. pop-rdi.          5   syscall. push-rax. .end
def. sys-clock pop-rsi. pop-rdi.          228 syscall. push-rax. .end

def. emit
    8 ds-. 0x41 e1. 0x8a e1. 0x06 e1.
    0x48 e1. 0x83 e1. 0xec e1. 8 e1.
    0x88 e1. 0x04 e1. 0x24 e1.
    0xbf e1. 1 e4. 0x48 e1. 0x89 e1. 0xe6 e1.
    0xba e1. 1 e4. 1 syscall.
    0x48 e1. 0x83 e1. 0xc4 e1. 8 e1.
.end

def. key
    0x48 e1. 0x83 e1. 0xec e1. 8 e1.
    0x31 e1. 0xc0 e1. 0x31 e1. 0xff e1.
    0x48 e1. 0x89 e1. 0xe6 e1. 0xba e1. 1 e4. 0x0f e1. 0x05 e1.
    0x48 e1. 0x83 e1. 0xf8 e1. 1 e1.
    0x0f e1. 0xb6 e1. 0x04 e1. 0x24 e1.
    0x48 e1. 0xc7 e1. 0xc2 e1. -1 e4.
    0x48 e1. 0x0f e1. 0x45 e1. 0xc2 e1.
    0x48 e1. 0x83 e1. 0xc4 e1. 8 e1.
    push-rax.
.end

def. depth
    0x4c e1. 0x89 e1. 0xf0 e1.
    0x4c e1. 0x29 e1. 0xe0 e1.
    0x48 e1. 0xc1 e1. 0xe8 e1. 3 e1.
    push-rax.
.end

def. go-call   0x55 e1. 0x48 e1. 0x89 e1. 0xe5 e1. 0x48 e1. 0x83 e1. 0xe4 e1. 0xf0 e1.
               0x41 e1. 0xff e1. 0x12 e1. 0x48 e1. 0x89 e1. 0xec e1. 0x5d e1. push-rax. .end
def. ccall0    lit. pop-r10. go-call. .end
def. ccall1    lit. pop-r10. pop-rdi. go-call. .end
def. ccall2    lit. pop-r10. pop-rsi. pop-rdi. go-call. .end
def. ccall3    lit. pop-r10. pop-rdx. pop-rsi. pop-rdi. go-call. .end
def. ccall11
    lit. pop-r10.
    0x55 e1. 0x48 e1. 0x89 e1. 0xe5 e1. 0x48 e1. 0x83 e1. 0xe4 e1. 0xf0 e1.
    0x48 e1. 0x83 e1. 0xec e1. 8 e1.
    push-s. push-s. push-s. push-s. push-s.
    pop-r9. pop-r8. pop-rcx. pop-rdx. pop-rsi. pop-rdi.
    0x41 e1. 0xff e1. 0x12 e1.
    0x48 e1. 0x89 e1. 0xec e1. 0x5d e1. push-rax.
.end

# --- VM cell access & JIT-invalidating putn ---------------------------------
def. vm-addr   0x48 e1. 0x3d e1. 131072 e4. 0x73 e1. 4 e1. 0x48 e1. 0x8d e1. 0x04 e1. 0xc3 e1. .end
def. vm-get    0x49 e1. 0x8b e1. 0x46 e1. 0xf8 e1. vm-addr. 0x48 e1. 0x8b e1. 0x00 e1. 0x49 e1. 0x89 e1. 0x46 e1. 0xf8 e1. .end
def. vm-put    16 ds-. 0x49 e1. 0x8b e1. 0x46 e1. 0x08 e1. vm-addr. 0x49 e1. 0x8b e1. 0x0e e1. 0x48 e1. 0x89 e1. 0x08 e1. .end

def. jit-putn
    16 ds-.
    0x49 e1. 0x8b e1. 0x56 e1. 0x08 e1.        # mov rdx, [r14+8] (addr)
    0x49 e1. 0x8b e1. 0x06 e1.                  # mov rax, [r14]   (nib)
    0x83 e1. 0xe0 e1. 15 e1.                    # and eax, 15
    0x48 e1. 0x81 e1. 0xfa e1. 0x200000 e4.     # cmp rdx, 0x200000
    0x73 e1. 8 e1.                              # jae +8
    0x41 e1. 0xc7 e1. 0x04 e1. 0x97 e1. 0 e4.   # mov dword [r15 + rdx*4], 0
    0x48 e1. 0x89 e1. 0xd1 e1.                  # mov rcx, rdx
    0xf7 e1. 0xd1 e1.                           # not ecx
    0x83 e1. 0xe1 e1. 15 e1.                    # and ecx, 15
    0xc1 e1. 0xe1 e1. 2 e1.                     # shl ecx, 2
    0x48 e1. 0xc1 e1. 0xea e1. 4 e1.            # shr rdx, 4
    0x48 e1. 0x8d e1. 0x3c e1. 0xd3 e1.         # lea rdi, [rbx + rdx*8]
    0x41 e1. 0xb8 e1. 15 e4.                    # mov r8d, 15
    0x49 e1. 0xd3 e1. 0xe0 e1.                  # shl r8, cl
    0x49 e1. 0xf7 e1. 0xd0 e1.                  # not r8
    0x4c e1. 0x21 e1. 0x07 e1.                  # and [rdi], r8
    0x48 e1. 0xd3 e1. 0xe0 e1.                  # shl rax, cl
    0x48 e1. 0x09 e1. 0x07 e1.                  # or [rdi], rax
.end

# --- Dictionary lookup & intrinsic hooks ------------------------------------
def. find-dict
    word hash tor
    begin dup while
        dup 3 add @@ 2 eq zeq if
            dup 1 add @@ fromr dup tor eq if
                fromr drop 2 add @@ exit
            then
        then
        @@
    repeat
    fromr drop
.end

def. find-main  target@@ 1 add @@ find-dict. .end
def. find-tgt   latest@@ find-dict. .end

def. add-hook
    8 vget. 2 mul 16 add
    dup tor 1 add vset.
    fromr vset.
    8 vget. 1 add 8 vset.
.end

def. hook  find-main. find-tgt. add-hook. .end

def. find-hook
    tor
    0 begin dup 8 vget. lt while
        dup 2 mul 16 add
        dup vget. fromr dup tor eq if
            1 add vget. swap drop fromr drop exit
        then
        drop 1 add
    repeat
    drop fromr drop 0
.end

def. run-hook  dup drop exec .end
def. _call-rax pop-rax. 0xff e1. 0xd0 e1. .end
def. _bye      0 lit. bye. .end
def. _jit-ctx  0x48 e1. 0x8d e1. 0x83 e1. 0x910000 e4. push-rax. .end

0 8 vset.
'not    'not.    add-hook.
'and    'and.    add-hook.
'or     'or.     add-hook.
'xor    'xor.    add-hook.
'neg    'neg.    add-hook.
'sub    'sub.    add-hook.
'over   'over.   add-hook.
'rot    'rot.    add-hook.
'zeq    'zeq.    add-hook.
'eq     'eq.     add-hook.
'shl    'shl.    add-hook.
'mul    'mul.    add-hook.
'divmod 'divmod. add-hook.
'bye    '_bye.   add-hook.
'key    'key.    add-hook.
'emit   'emit.   add-hook.
'depth  'depth.  add-hook.

# --- 16-op nibble-stream AOT/JIT translator ---------------------------------
def. get-nib
    dup 4 shr @@ swap 15 and 15 swap sub 4 mul shr 15 and
.end

def. dec-lit
    7 vget. get-nib. 1 add
    7 vget. 1 add 7 vset.
    0 over
    begin dup while
        1 sub tor
        4 shl 7 vget. get-nib. or
        7 vget. 1 add 7 vset.
        fromr
    repeat drop
    swap dup 16 lt if
        4 mul tor
        dup 1 rget 1 sub shl and if -1 fromr shl or else fromr drop then
    else drop then
.end

def. add-fix
    4 vget. 2 mul 2192 add
    0 vget. over vset.
    1 add vset.
    4 vget. 1 add 4 vset.
.end

def. enqueue
    dup bc-get. if drop exit then
    6 vget. 144 add vset.
    6 vget. 1 add 6 vset.
.end

def. is-main-xt
    dup zeq if exit then
    tor main_lat.@@
    begin dup while
        dup 2 add @@ rget eq if drop fromr drop -1 exit then
        @@
    repeat
    fromr drop
.end

def. xlate-call
    dup find-hook. dup if swap drop run-hook. exit then
    drop
    dup bc-get. dup if
        swap drop
        0xe8 e1. 2 vget. 0 vget. add 4 add sub e4. exit
    then
    drop
    0xe8 e1. dup add-fix. 0 e4. enqueue.
.end

def. emit-jcc0
    8 ds-. 0x49 e1. 0x83 e1. 0x3e e1. 0 e1.
    0x0f e1. 0x84 e1. dup add-fix. 0 e4. enqueue.
.end

def. emit-sys
    dup 0 eq if drop 0 lit. bye. 0 exit then
    dup 1 eq if drop key.       1 exit then
    dup 2 eq if drop emit.      1 exit then
    dup 3 eq if drop depth.     1 exit then
    drop 0x0f e1. 0x0b e1. 0
.end

def. rel-call  0xe8 e1. 2 vget. 0 vget. add 4 add sub e4. .end
def. rel-jmp   0xe9 e1. 2 vget. 0 vget. add 4 add sub e4. .end

def. xlate-op
    7 vget. get-nib. 7 vget. 1 add 7 vset.
    dup 0 eq if drop ret. 0 exit then
    dup 1 eq if
        drop dec-lit.
        7 vget. get-nib.
        dup 3  eq if drop 7 vget. 1 add 7 vset. xlate-call. 1 exit then
        dup 2  eq if drop 7 vget. 1 add 7 vset. emit-jcc0.  1 exit then
        dup 15 eq if drop 7 vget. 1 add 7 vset. emit-sys.     exit then
        over zeq swap 1 eq and if
            7 vget. tor 7 vget. 1 add 7 vset. dec-lit.
            7 vget. get-nib. 2 eq if
                fromr drop swap drop
                7 vget. 1 add 7 vset.
                0xe9 e1. dup add-fix. 0 e4. enqueue.
                0 exit
            then
            drop fromr 7 vset.
        then
        12 vget. zeq if dup is-main-xt. if dup enqueue. then then
        lit. 1 exit
    then
    dup 2  eq if
        drop
        16 ds-.
        0x49 e1. 0x83 e1. 0x3e e1. 0 e1.
        0x75 e1. 9 e1.
        0x49 e1. 0x8b e1. 0x46 e1. 0x08 e1.
        10 vget. rel-jmp.
        1 exit
    then
    dup 3  eq if drop 9  vget. rel-call. 1 exit then
    dup 4  eq if drop dup.    1 exit then
    dup 5  eq if drop drop.   1 exit then
    dup 6  eq if drop swap.   1 exit then
    dup 7  eq if drop tor.    1 exit then
    dup 8  eq if drop fromr.  1 exit then
    dup 9  eq if drop vm-get. 1 exit then
    dup 10 eq if drop vm-put. 1 exit then
    dup 11 eq if drop add.    1 exit then
    dup 12 eq if drop nand.   1 exit then
    dup 13 eq if drop shr.    1 exit then
    dup 14 eq if drop lt.     1 exit then
    drop 11 vget. rel-call. 1
.end

def. xlate-from
    7 vset.
    begin
        7 vget. bc-get. dup if rel-jmp. exit then
        drop
        2 vget. 0 vget. add 7 vget. bc-set.
        xlate-op.
    while repeat
.end

def. resolve-fix
    0 begin dup 4 vget. lt while
        dup 2 mul 2192 add
        dup vget. swap 1 add vget.
        bc-get.
        over 2 vget. add 4 add sub
        swap p4.
        1 add
    repeat drop
.end

def. drain-wl
    begin 5 vget. 6 vget. lt while
        5 vget. 144 add vget.
        5 vget. 1 add 5 vset.
        dup bc-get. if drop else xlate-from. then
    repeat
.end

def. jit-compile  # ( xt -- native_va )
    0 4 vset.  0 5 vset.  0 6 vset.
    dup enqueue.
    drain-wl.
    resolve-fix.
    bc-get.
.end

# --- Unified ELF prologue, exports, and AOT/JIT builders --------------------
def. emit-stubs
    2 vget. 0 vget. add 9 vset.
    pop-rax.
    2 vget. 0 vget. add 10 vset.
    0x48 e1. 0x85 e1. 0xc0 e1.                  # test rax, rax
    0x0f e1. 0x84 e1. o_bye.@@ 2 vget. 0 vget. add 4 add sub e4. # jz o_bye
    0x41 e1. 0x8b e1. 0x0c e1. 0x87 e1.        # mov ecx, [r15 + rax*4]
    0x85 e1. 0xc9 e1.                           # test ecx, ecx
    0x74 e1. 2 e1.                              # jz +2
    0xff e1. 0xe1 e1.                           # jmp rcx
    12 vget. if
        push-rax.
        0xe8 e1. 'jit-compile. add-fix. 0 e4.
        pop-rax.
        0xff e1. 0xe0 e1.                       # jmp rax
    else
        0x0f e1. 0x0b e1.                       # ud2
    then

    # o_sys: dynamic sys dispatcher
    2 vget. 0 vget. add 11 vset.
    pop-rax.
    0x48 e1. 0x85 e1. 0xc0 e1.
    0x0f e1. 0x84 e1. o_bye.@@ 2 vget. 0 vget. add 4 add sub e4.
    0x48 e1. 0x83 e1. 0xf8 e1. 1 e1. 0x75 e1. 0 vget. 0 e1. key.   ret.  0 vget. over 1 add sub swap p1.
    0x48 e1. 0x83 e1. 0xf8 e1. 2 e1. 0x75 e1. 0 vget. 0 e1. emit.  ret.  0 vget. over 1 add sub swap p1.
    0x48 e1. 0x83 e1. 0xf8 e1. 3 e1. 0x75 e1. 0 vget. 0 e1. depth. ret.  0 vget. over 1 add sub swap p1.
    0x0f e1. 0x0b e1.
.end

def. init-aot
    has_dyn.@@ zeq if
        0 0 vset.  0x2000 1 vset.  va. 2 vset.  0x8000 3 vset.
        0 begin dup 120 lt while 0 e1. 1 add repeat drop
    then
    target@@ @@ main_here.!!
    main_here.@@ 15 add 4 shr main_cells.!!
    target@@ 1 add @@ main_lat.!!
    0 begin dup 0x10000 lt while 0 over 0x8000 add !! 1 add repeat drop
    0 4 vset.  0 5 vset.  0 6 vset.

    # _start: rbx=MEM_VA, r12=r14=DS_VA, r15=BC_MAP_VA
    0 vget. o_entry.!!
    0x48 e1. 0xbb e1. 0 vget. p_rbx.!! 0 e8.
    0x49 e1. 0xbc e1. 0 vget. p_r12.!! 0 e8.
    0x4d e1. 0x89 e1. 0xe6 e1.
    0x49 e1. 0xbf e1. 0 vget. p_r15.!! 0 e8.

    # Unpack exports into [r15 + xt*4]
    0x48 e1. 0x8d e1. 0x35 e1. 0 vget. p_exp.!! 0 e4.
    0xad e1. 0x85 e1. 0xc0 e1. 0x74 e1. 9 e1.
    0x89 e1. 0xc1 e1. 0xad e1. 0x41 e1. 0x89 e1. 0x04 e1. 0x8f e1.
    0xeb e1. 0xf2 e1.

    # Optional JIT state copy into [rbx + 0x910000]
    12 vget. if
        0x48 e1. 0x8d e1. 0x35 e1. 0 vget. p_jit.!!   0 e4.
        0x48 e1. 0x8d e1. 0xbb e1. 0x910000 e4.
        0xb9 e1.                   0 vget. p_jitsz.!! 0 e4.
        0xf3 e1. 0x48 e1. 0xa5 e1.
    then

    0xe8 e1. dup add-fix. 0 e4. enqueue.
    2 vget. 0 vget. add o_bye.!!
    0x31 e1. 0xff e1. 0xb8 e1. 231 e4. 0x0f e1. 0x05 e1.
    emit-stubs.
.end

def. finish-elf  # ( memsz_extra -- )
    tor
    align8.
    0 vget. o_exp.!!
    main_lat.@@
    begin dup while
        dup 2 add @@ dup if
            dup bc-get. dup if
                swap e4. e4.
            else drop drop then
        else drop then
        @@
    repeat drop
    0 e4.
    o_exp.@@ p_exp.@@ 4 add sub p_exp.@@ p4.

    align16.
    0 vget. o_mem.!!
    0 begin dup main_cells.@@ lt while
        12 vget. if
            dup 2 eq if main_here.@@
            else dup 4 eq if main_lat.@@
            else dup 6 eq if 0
            else dup @@
            then then then
        else dup @@ then
        e8. 1 add
    repeat drop

    o_mem.@@ va. add
    dup p_rbx.@@ p8.
    dup 0x100000 add p_r12.@@ p8.
    dup 0x110000 add p_r15.@@ p8.
    12 vget. if
        dup 0x950000 add dup o_jit.@@ 8 add p8. o_jit.@@ 16 add p8.
        dup 0x110000 add o_jit.@@ 24 add p8.
    then
    drop

    has_dyn.@@ if
        4 ehdr.
        6 4 64 64 va. add 224 224 8 0 phdr.
        3 4 o_interp.@@ dup va. add 28 28 1 1 phdr.
        1 7 0 va. 0 vget. o_mem.@@ fromr add 4096 2 phdr.
        2 6 o_dyn.@@ dup va. add 160 160 8 3 phdr.
    else
        1 ehdr.
        1 7 0 va. 0 vget. o_mem.@@ fromr add 4096 0 phdr.
    then
    dump-elf.
    0 has_dyn.!!
.end

# Drop-in AOT compiler: compile. <word> -> standalone 64-bit x86-64 ELF64 on stdout
def. compile
    find-main. dup zeq if drop exit then
    0 12 vset.
    init-aot.
    drain-wl.
    resolve-fix.
    0x210000 finish-elf.
.end

# Self-compiling JIT REPL emitter: compile-repl. -> standalone ./repl ELF64 on stdout
def. compile-repl
    0 has_dyn.!!  1 12 vset.
    8 vget. tor
    'putn     'jit-putn. add-hook.
    8 vget. tor
    'ctx.     '_jit-ctx.  add-hook.
    'run-hook. '_call-rax. add-hook.

    'repl init-aot.
    'jit-compile. enqueue.
    main_lat.@@
    begin dup while
        dup 2 add @@ dup if enqueue. else drop then
        @@
    repeat drop
    0 begin dup rget lt while
        dup 2 mul 17 add vget. enqueue.
        1 add
    repeat drop
    drain-wl.
    resolve-fix.

    align8.
    0 vget. o_jit.!!
    o_jit.@@ p_jit.@@ 4 add sub p_jit.@@ p4.
    0 e8. 0 e8. 0 e8. 0 e8.
    0 e8. 0 e8. 0 e8. 0 e8.
    rget e8.
    9 vget. e8. 10 vget. e8. 11 vget. e8. 1 e8. 0 e8. 0 e8. 0 e8.
    0 begin dup rget lt while
        dup 2 mul 16 add
        dup vget. e8.
        1 add vget. bc-get. e8.
        1 add
    repeat drop
    16 fromr 2 mul add p_jitsz.@@ p4.

    0xB50000 finish-elf.
    fromr 8 vset.
    0 12 vset.
.end
