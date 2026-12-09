# elf64.4th - Pure-1st 64-bit native x86-64 ELF64 compiler, FFI builder, and self-hosting VM emitter
# Runs on 1st (vm.c + 1st.4th / ./repl).
#
# Usage:
#   compile. <word>                      Compile plain 1st Forth word to ELF64 on stdout
#   hook. <forth-word> <emitter-word>    Bind a Forth stub XT to a custom native emitter
#   emit-repl.                           Emit standalone static Linux x86-64 ./repl binary on stdout
#
# Runtime register convention in AOT-compiled ELF:
#   r14 = 64-bit data stack pointer ([r14-8] = TOS, grows upward)
#   r12 = 64-bit data stack base (for depth)
#   rbx = embedded VM mem[0..main_cells] base (8-byte cells)
#   rsp = native return stack (16-byte aligned across all ccall invocations)

4096 arena

4194304 const. va          # Base load virtual address (0x400000)
65536   const. buf         # Scratch buffer for emitted ELF bytes (1 byte per cell)
24576   const. vp          # Variable allocator pointer
24577   vp.!!

def. var
    vp.@@ dup 1 add vp.!!
    word hash align here@@ 64 add latest@@ 0 mkentry
    emitlit 0,
.end

# Dynamic ELF & AOT translator state
var. pc        var. o_interp  var. o_strtab  var. sz_strtab
var. o_symtab  var. o_hash    var. o_rela    var. o_dyn
var. o_got     var. o_entry   var. n_imp
var. o_mem     var. n_fix     var. wl_hd     var. wl_tl
var. n_hook    var. cur_ip    var. main_here var. main_cells var. has_dyn
var. p_rbx     var. p_r12

# Fixed scratch tables (all cleanly disjoint from 4096 arena and 65536 ELF buf)
25600 const. imp_str       # 32 x 1-cell .dynstr offsets
25664 const. hooks         # 64 x 2-cell (bc_xt, emitter_xt) intrinsic hooks
25800 const. wl            # 1024-cell worklist of bytecode target addrs
26824 const. fixups        # 2048 x 2-cell (patch_pc, bc_target) rel32 fixups
32768 const. bc_map        # 32768-cell map: bc_addr -> native pc (0 = untranslated)

# --- Byte emission helpers --------------------------------------------------
def. e1   pc.@@ buf. add !!  pc.@@ 1 add pc.!! .end
def. e2   dup 255 and e1.  8 shr 255 and e1. .end
def. e4   4 begin dup while 1 sub tor dup 255 and e1. 8 shr fromr repeat drop drop .end
def. e8   8 begin dup while 1 sub tor dup 255 and e1. 8 shr fromr repeat drop drop .end
def. align8  begin pc.@@ 7 and while 0 e1. repeat .end
def. align16 begin pc.@@ 15 and while 0 e1. repeat .end

def. p1  buf. add !! .end
def. p2  over 255 and over buf. add !!  swap 8 shr 255 and swap 1 add buf. add !! .end
def. p4  4 begin dup while 1 sub tor over 255 and over buf. add !! swap 8 shr swap 1 add fromr repeat drop drop drop .end
def. p8  8 begin dup while 1 sub tor over 255 and over buf. add !! swap 8 shr swap 1 add fromr repeat drop drop drop .end

# Emit raw ASCII from stdin up to '`' (96) + NUL terminator
def. s0   begin key dup 96 eq if drop 0 e1. exit then e1. again .end

# --- Dynamic ELF64 header & import table builder ----------------------------
def. dyn-begin
    0 pc.!!
    0 n_imp.!!
    1 has_dyn.!!
    0 o_mem.!!
    # Reserve 288 bytes for Ehdr (64B) + 4 Phdrs (224B), patched in dyn-dump
    0 begin dup 288 lt while 0 e1. 1 add repeat drop
    # .interp (28 bytes): "/lib64/ld-linux-x86-64.so.2\0"
    pc.@@ o_interp.!!
    47 e1. 108 e1. 105 e1. 98 e1. 54 e1. 52 e1. 47 e1.
    108 e1. 100 e1. 45 e1. 108 e1. 105 e1. 110 e1. 117 e1. 120 e1. 45 e1.
    120 e1. 56 e1. 54 e1. 45 e1. 54 e1. 52 e1. 46 e1. 115 e1. 111 e1. 46 e1. 50 e1. 0 e1.
    align8.
    # .dynstr starts with mandatory empty string at index 0
    pc.@@ o_strtab.!!
    0 e1.
.end

def. need-lib  s0. .end

def. imp-sym
    pc.@@ o_strtab.@@ sub
    n_imp.@@ imp_str. add !!
    s0.
    n_imp.@@ dup 1 add n_imp.!!
.end

def. dyn-end
    pc.@@ o_strtab.@@ sub sz_strtab.!!
    align8.

    # .dynsym: 1 null entry + n_imp global STT_FUNC undefined entries (24B each)
    pc.@@ o_symtab.!!
    0 e8. 0 e8. 0 e8.
    0 begin dup n_imp.@@ lt while
        dup imp_str. add @@ e4.
        18 e1. 0 e1. 0 e2.
        0 e8. 0 e8.
        1 add
    repeat drop

    # .hash: SysV hash table (nbucket=1, nchain=n_imp+1)
    pc.@@ o_hash.!!
    1 e4. n_imp.@@ 1 add e4. 0 e4.
    0 begin dup n_imp.@@ 1 add lt while 0 e4. 1 add repeat drop
    align8.

    # .rela.dyn: n_imp R_X86_64_GLOB_DAT entries (24B each)
    pc.@@ o_rela.!!
    0 begin dup n_imp.@@ lt while
        0 e8.
        6 e4. dup 1 add e4.
        0 e8.
        1 add
    repeat drop

    # .dynamic: 10 Elf64_Dyn entries (160B)
    pc.@@ o_dyn.!!
    1  e8. 1 e8.                                # DT_NEEDED
    4  e8. o_hash.@@   va. add e8.              # DT_HASH
    5  e8. o_strtab.@@ va. add e8.              # DT_STRTAB
    6  e8. o_symtab.@@ va. add e8.              # DT_SYMTAB
    7  e8. o_rela.@@   va. add e8.              # DT_RELA
    8  e8. n_imp.@@ 24 mul e8.                  # DT_RELASZ
    9  e8. 24 e8.                               # DT_RELAENT
    10 e8. sz_strtab.@@ e8.                     # DT_STRSZ
    11 e8. 24 e8.                               # DT_SYMENT
    0  e8. 0 e8.                                # DT_NULL

    # .got: n_imp 8-byte slots (filled by ld-linux before _start)
    pc.@@ o_got.!!
    0 begin dup n_imp.@@ lt while
        dup 8 mul o_got.@@ add va. add
        over 24 mul o_rela.@@ add p8.
        0 e8.
        1 add
    repeat drop
.end

def. got-va  8 mul o_got.@@ add va. add .end

def. dyn-dump
    # Elf64_Ehdr @ 0
    127 0 p1. 69 1 p1. 76 2 p1. 70 3 p1. 2 4 p1. 1 5 p1. 1 6 p1.
    2 16 p2. 62 18 p2. 1 20 p4.
    o_entry.@@ va. add 24 p8.
    64 32 p8.
    64 52 p2. 56 54 p2. 4 56 p2.

    # Phdr 0: PT_PHDR @ 64
    6 64 p4. 4 68 p4. 64 72 p8.
    64 va. add 80 p8. 64 va. add 88 p8.
    224 96 p8. 224 104 p8. 8 112 p8.

    # Phdr 1: PT_INTERP @ 120
    3 120 p4. 4 124 p4. o_interp.@@ 128 p8.
    o_interp.@@ va. add 136 p8. o_interp.@@ va. add 144 p8.
    28 152 p8. 28 160 p8. 1 168 p8.

    # Phdr 2: PT_LOAD (RWX, full file + 1 MiB VM heap + 64 KiB DS) @ 176
    1 176 p4. 7 180 p4. 0 184 p8.
    va. 192 p8. va. 200 p8.
    pc.@@ 208 p8.
    o_mem.@@ 1114112 add 216 p8.
    4096 224 p8.

    # Phdr 3: PT_DYNAMIC @ 232
    2 232 p4. 6 236 p4. o_dyn.@@ 240 p8.
    o_dyn.@@ va. add 248 p8. o_dyn.@@ va. add 256 p8.
    160 264 p8. 160 272 p8. 8 280 p8.

    0 begin dup pc.@@ lt while
        dup buf. add @@ emit
        1 add
    repeat drop
.end

# --- 64-bit native x86-64 primitives (r14 = 64-bit DS pointer) --------------
def. push-rax  73 e1. 137 e1. 6 e1. 73 e1. 131 e1. 198 e1. 8 e1. .end
def. pop-rax   73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 139 e1. 6 e1. .end

def. lit    72 e1. 184 e1. e8. push-rax. .end
def. dup    73 e1. 139 e1. 70 e1. 248 e1. push-rax. .end
def. drop   73 e1. 131 e1. 238 e1. 8 e1. .end
def. swap   73 e1. 139 e1. 70 e1. 248 e1. 73 e1. 135 e1. 70 e1. 240 e1. 73 e1. 137 e1. 70 e1. 248 e1. .end
def. over   73 e1. 139 e1. 70 e1. 240 e1. push-rax. .end
def. rot    73 e1. 139 e1. 70 e1. 232 e1. 73 e1. 139 e1. 78 e1. 240 e1. 73 e1. 139 e1. 86 e1. 248 e1.
            73 e1. 137 e1. 78 e1. 232 e1. 73 e1. 137 e1. 86 e1. 240 e1. 73 e1. 137 e1. 70 e1. 248 e1. .end
def. add    pop-rax. 73 e1. 1 e1. 70 e1. 248 e1. .end
def. sub    pop-rax. 73 e1. 41 e1. 70 e1. 248 e1. .end
def. and    pop-rax. 73 e1. 33 e1. 70 e1. 248 e1. .end
def. or     pop-rax. 73 e1. 9  e1. 70 e1. 248 e1. .end
def. xor    pop-rax. 73 e1. 49 e1. 70 e1. 248 e1. .end
def. not    73 e1. 247 e1. 86 e1. 248 e1. .end
def. neg    73 e1. 247 e1. 94 e1. 248 e1. .end
def. nand   and. not. .end
def. shl    73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 139 e1. 14 e1. 73 e1. 211 e1. 102 e1. 248 e1. .end
def. shr    73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 139 e1. 14 e1. 73 e1. 211 e1. 110 e1. 248 e1. .end
def. mul    73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 139 e1. 70 e1. 248 e1.
            73 e1. 15 e1. 175 e1. 6 e1. 73 e1. 137 e1. 70 e1. 248 e1. .end
def. divmod 73 e1. 139 e1. 70 e1. 240 e1. 72 e1. 153 e1. 73 e1. 247 e1. 126 e1. 248 e1.
            73 e1. 137 e1. 86 e1. 240 e1. 73 e1. 137 e1. 70 e1. 248 e1. .end
def. eq     pop-rax. 73 e1. 57 e1. 70 e1. 248 e1.
            15 e1. 148 e1. 192 e1. 72 e1. 15 e1. 182 e1. 192 e1.
            72 e1. 247 e1. 216 e1. 73 e1. 137 e1. 70 e1. 248 e1. .end
def. lt     pop-rax. 73 e1. 57 e1. 70 e1. 248 e1.
            15 e1. 156 e1. 192 e1. 72 e1. 15 e1. 182 e1. 192 e1.
            72 e1. 247 e1. 216 e1. 73 e1. 137 e1. 70 e1. 248 e1. .end
def. zeq    73 e1. 131 e1. 126 e1. 248 e1. 0 e1.
            15 e1. 148 e1. 192 e1. 72 e1. 15 e1. 182 e1. 192 e1.
            72 e1. 247 e1. 216 e1. 73 e1. 137 e1. 70 e1. 248 e1. .end
def. tor    pop-rax. 80 e1. .end
def. fromr  88 e1. push-rax. .end
def. ret    195 e1. .end

# --- SysV AMD64 register pops & Linux syscalls ------------------------------
def. pop-rdi  73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 139 e1. 62 e1. .end
def. pop-rsi  73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 139 e1. 54 e1. .end
def. pop-rdx  73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 139 e1. 22 e1. .end
def. pop-rcx  73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 139 e1. 14 e1. .end
def. pop-r8   73 e1. 131 e1. 238 e1. 8 e1. 77 e1. 139 e1. 6  e1. .end
def. pop-r9   73 e1. 131 e1. 238 e1. 8 e1. 77 e1. 139 e1. 14 e1. .end
def. pop-r10  73 e1. 131 e1. 238 e1. 8 e1. 77 e1. 139 e1. 22 e1. .end
def. push-s   73 e1. 131 e1. 238 e1. 8 e1. 65 e1. 255 e1. 54 e1. .end

def. bye        pop-rdi. 184 e1. 231 e4. 15 e1. 5 e1. .end
def. sys-open   pop-rdx. pop-rsi. pop-rdi. 184 e1. 2 e4. 15 e1. 5 e1. push-rax. .end
def. sys-read   pop-rdx. pop-rsi. pop-rdi. 184 e1. 0 e4. 15 e1. 5 e1. push-rax. .end
def. sys-write  pop-rdx. pop-rsi. pop-rdi. 184 e1. 1 e4. 15 e1. 5 e1. push-rax. .end
def. sys-close  pop-rdi. 184 e1. 3 e4. 15 e1. 5 e1. push-rax. .end
def. sys-fstat  pop-rsi. pop-rdi. 184 e1. 5 e4. 15 e1. 5 e1. push-rax. .end
def. sys-clock  pop-rsi. pop-rdi. 184 e1. 228 e4. 15 e1. 5 e1. push-rax. .end

def. emit   73 e1. 131 e1. 238 e1. 8 e1. 65 e1. 138 e1. 6 e1.
            72 e1. 131 e1. 236 e1. 8 e1. 136 e1. 4 e1. 36 e1.
            184 e1. 1 e4. 191 e1. 1 e4. 72 e1. 137 e1. 230 e1.
            186 e1. 1 e4. 15 e1. 5 e1. 72 e1. 131 e1. 196 e1. 8 e1. .end

def. key    72 e1. 131 e1. 236 e1. 8 e1.
            49 e1. 192 e1. 49 e1. 255 e1. 72 e1. 137 e1. 230 e1.
            186 e1. 1 e4. 15 e1. 5 e1.
            72 e1. 131 e1. 248 e1. 1 e1.
            15 e1. 182 e1. 4 e1. 36 e1.
            72 e1. 199 e1. 194 e1. -1 e4.
            72 e1. 15 e1. 69 e1. 194 e1.
            72 e1. 131 e1. 196 e1. 8 e1.
            push-rax. .end

def. depth  76 e1. 137 e1. 240 e1.
            76 e1. 41 e1. 224 e1.
            72 e1. 193 e1. 232 e1. 3 e1.
            push-rax. .end

# --- SysV AMD64 C-call words (through GOT slot) -----------------------------
def. go-call  85 e1. 72 e1. 137 e1. 229 e1. 72 e1. 131 e1. 228 e1. 240 e1.
              65 e1. 255 e1. 18 e1. 72 e1. 137 e1. 236 e1. 93 e1. push-rax. .end

def. ccall0   lit. pop-r10. go-call. .end
def. ccall1   lit. pop-r10. pop-rdi. go-call. .end
def. ccall2   lit. pop-r10. pop-rsi. pop-rdi. go-call. .end
def. ccall3   lit. pop-r10. pop-rdx. pop-rsi. pop-rdi. go-call. .end

def. ccall11
    lit. pop-r10.
    85 e1. 72 e1. 137 e1. 229 e1. 72 e1. 131 e1. 228 e1. 240 e1.
    72 e1. 131 e1. 236 e1. 8 e1.
    push-s. push-s. push-s. push-s. push-s.
    pop-r9. pop-r8. pop-rcx. pop-rdx. pop-rsi. pop-rdi.
    65 e1. 255 e1. 18 e1.
    72 e1. 137 e1. 236 e1. 93 e1. push-rax.
.end

# --- Dual-mode VM cell access (rax < 131072 -> rbx + rax*8, else raw VA) ----
def. vm-addr  72 e1. 61 e1. 131072 e4. 115 e1. 4 e1. 72 e1. 141 e1. 4 e1. 195 e1. .end
def. vm-get   73 e1. 139 e1. 70 e1. 248 e1. vm-addr. 72 e1. 139 e1. 0 e1. 73 e1. 137 e1. 70 e1. 248 e1. .end
def. vm-put   73 e1. 131 e1. 238 e1. 16 e1. 73 e1. 139 e1. 70 e1. 8 e1. vm-addr. 73 e1. 139 e1. 14 e1. 72 e1. 137 e1. 8 e1. .end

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
    n_hook.@@ 2 mul hooks. add
    dup tor 1 add !!
    fromr !!
    n_hook.@@ 1 add n_hook.!!
.end

def. hook  find-main. find-tgt. add-hook. .end

def. find-hook
    tor
    0 begin dup n_hook.@@ lt while
        dup 2 mul hooks. add
        dup @@ fromr dup tor eq if
            1 add @@ swap drop fromr drop exit
        then
        drop 1 add
    repeat
    drop fromr drop 0
.end

0 n_hook.!!
def. _bye 0 lit. bye. .end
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

# --- 16-op nibble-stream AOT translator -------------------------------------
def. get-nib
    dup 4 shr @@ swap 15 and 15 swap sub 4 mul shr 15 and
.end

def. dec-lit
    cur_ip.@@ get-nib. 1 add
    cur_ip.@@ 1 add cur_ip.!!
    0 over
    begin dup while
        1 sub tor
        4 shl cur_ip.@@ get-nib. or
        cur_ip.@@ 1 add cur_ip.!!
        fromr
    repeat drop
    swap dup 16 lt if
        4 mul tor
        dup 1 rget 1 sub shl and if
            -1 fromr shl or
        else
            fromr drop
        then
    else
        drop
    then
.end

def. add-fix
    n_fix.@@ 2 mul fixups. add
    pc.@@ over !!
    1 add !!
    n_fix.@@ 1 add n_fix.!!
.end

def. enqueue
    dup bc_map. add @@ if drop exit then
    wl_tl.@@ wl. add !!
    wl_tl.@@ 1 add wl_tl.!!
.end

def. xlate-call
    dup find-hook. dup if
        swap drop exec exit
    then
    drop
    232 e1. dup add-fix. 0 e4. enqueue.
.end

def. emit-jcc0
    73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 131 e1. 62 e1. 0 e1.
    15 e1. 132 e1. dup add-fix. 0 e4. enqueue.
.end

def. emit-sys
    dup 0 eq if drop 0 lit. bye. 0 exit then
    dup 1 eq if drop key. 1 exit then
    dup 2 eq if drop emit. 1 exit then
    dup 3 eq if drop depth. 1 exit then
    drop 15 e1. 11 e1. 0
.end

def. xlate-op
    cur_ip.@@ get-nib.
    cur_ip.@@ 1 add cur_ip.!!
    dup 0 eq if drop ret. 0 exit then
    dup 1 eq if
        drop dec-lit.
        cur_ip.@@ get-nib.
        dup 3 eq if
            drop cur_ip.@@ 1 add cur_ip.!!
            xlate-call. 1 exit
        then
        dup 2 eq if
            drop cur_ip.@@ 1 add cur_ip.!!
            emit-jcc0. 1 exit
        then
        dup 15 eq if
            drop cur_ip.@@ 1 add cur_ip.!!
            emit-sys. exit
        then
        over zeq swap 1 eq and if
            cur_ip.@@ tor
            cur_ip.@@ 1 add cur_ip.!!
            dec-lit.
            cur_ip.@@ get-nib. 2 eq if
                fromr drop swap drop
                cur_ip.@@ 1 add cur_ip.!!
                233 e1. dup add-fix. 0 e4. enqueue.
                0 exit
            then
            drop fromr cur_ip.!!
        then
        lit. 1 exit
    then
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
    drop 15 e1. 11 e1. 0
.end

def. xlate-from
    cur_ip.!!
    begin
        cur_ip.@@ bc_map. add @@ if
            233 e1. cur_ip.@@ bc_map. add @@ pc.@@ 4 add sub e4.
            exit
        then
        pc.@@ cur_ip.@@ bc_map. add !!
        xlate-op.
    while repeat
.end

def. default-dyn
    dyn-begin.
    108 e1. 105 e1. 98 e1. 99 e1. 46 e1. 115 e1. 111 e1. 46 e1. 54 e1. 0 e1.
    dyn-end.
.end

# Drop-in AOT compiler: compile. <word> -> standalone 64-bit x86-64 ELF64 on stdout
def. compile
    find-main.
    dup zeq if drop exit then
    has_dyn.@@ zeq if default-dyn. then
    target@@ @@ dup main_here.!! 15 add 4 shr main_cells.!!
    0 begin dup main_here.@@ lt while
        dup bc_map. add 0 swap !!
        1 add
    repeat drop
    0 n_fix.!! 0 wl_hd.!! 0 wl_tl.!!
    # _start: rbx = MEM_VA, r12 = r14 = DS_VA, call entry, exit 0
    pc.@@ o_entry.!!
    72 e1. 187 e1. pc.@@ p_rbx.!! 0 e8.
    73 e1. 188 e1. pc.@@ p_r12.!! 0 e8.
    77 e1. 137 e1. 230 e1.
    232 e1. dup add-fix. 0 e4.
    enqueue.
    0 lit. bye.
    begin wl_hd.@@ wl_tl.@@ lt while
        wl_hd.@@ wl. add @@
        wl_hd.@@ 1 add wl_hd.!!
        dup bc_map. add @@ if drop else xlate-from. then
    repeat
    0 begin dup n_fix.@@ lt while
        dup 2 mul fixups. add
        dup @@ swap 1 add @@
        bc_map. add @@
        over 4 add sub
        swap p4.
        1 add
    repeat drop
    align8.
    pc.@@ o_mem.!!
    0 begin dup main_cells.@@ lt while
        dup @@ e8.
        1 add
    repeat drop
    o_mem.@@ va. add p_rbx.@@ p8.
    o_mem.@@ va. add 1048576 add p_r12.@@ p8.
    dyn-dump.
    0 has_dyn.!!
.end

# --- Self-hosting static x86-64 ./repl ELF64 emitter (no C) ---------------
var. p_rs     var. p_tab    var. p_halt   var. p_fnib   var. l_next
var. l_fnib   var. l_loop   var. l_bye    var. l_key    var. l_emit
var. l_tab    var. p_l0     var. p_l1     var. p_l2     var. p_l3
16384 const. htab

def. jrel  233 e1. pc.@@ 4 add sub e4. .end
def. cfnb  232 e1. l_fnib.@@ pc.@@ 4 add sub e4. .end

def. emit-repl
    target@@ @@ dup main_here.!! 15 add 4 shr main_cells.!!
    0 pc.!!
    0 begin dup 120 lt while 0 e1. 1 add repeat drop

    # _start @ 120: rbx=MEM_VA, r14=r12=DS_VA, r15=RS_VA, r10=L_tab, rsi=[rbx+8]
    72 e1. 187 e1. pc.@@ p_rbx.!! 0 e8.
    73 e1. 190 e1. pc.@@ p_r12.!! 0 e8.
    77 e1. 137 e1. 244 e1.
    73 e1. 191 e1. pc.@@ p_rs.!!  0 e8.
    76 e1. 141 e1. 21 e1. pc.@@ p_tab.!! 0 e4.
    72 e1. 139 e1. 115 e1. 8 e1.
    73 e1. 199 e1. 7 e1. 0 e4. 73 e1. 131 e1. 199 e1. 8 e1.

    # L_next: test rsi, rsi; jz L_bye; call fetch_nib; jmp r10 + tab[eax]
    pc.@@ l_next.!!
    72 e1. 133 e1. 246 e1. 15 e1. 132 e1. pc.@@ p_halt.!! 0 e4.
    232 e1. pc.@@ p_fnib.!! 0 e4.
    73 e1. 15 e1. 191 e1. 4 e1. 66 e1. 76 e1. 1 e1. 208 e1. 255 e1. 224 e1.

    # fetch_nib: eax = nib(rsi++)
    pc.@@ l_fnib.!!
    72 e1. 137 e1. 242 e1.
    72 e1. 193 e1. 234 e1. 4 e1.
    72 e1. 139 e1. 4 e1. 211 e1.
    137 e1. 241 e1. 131 e1. 225 e1. 15 e1. 131 e1. 241 e1. 15 e1. 193 e1. 225 e1. 2 e1.
    72 e1. 211 e1. 232 e1. 131 e1. 224 e1. 15 e1.
    72 e1. 255 e1. 198 e1. 195 e1.

    # 0 exit
    pc.@@ htab. 0 add !!
    73 e1. 131 e1. 239 e1. 8 e1. 73 e1. 139 e1. 55 e1. l_next.@@ jrel.

    # 1 lit: n = nib(rsi++) + 1, read n nibbles into r9, sign-extend, push r9
    pc.@@ htab. 1 add !!
    cfnb.
    68 e1. 141 e1. 64 e1. 1 e1.
    69 e1. 137 e1. 195 e1.
    69 e1. 49 e1. 201 e1.
    pc.@@ l_loop.!!
    cfnb.
    73 e1. 193 e1. 225 e1. 4 e1.
    73 e1. 9 e1. 193 e1.
    65 e1. 255 e1. 200 e1.
    15 e1. 133 e1. l_loop.@@ pc.@@ 4 add sub e4.
    185 e1. 16 e4.
    68 e1. 41 e1. 217 e1.
    193 e1. 225 e1. 2 e1.
    73 e1. 211 e1. 225 e1.
    73 e1. 211 e1. 249 e1.
    77 e1. 137 e1. 14 e1.
    73 e1. 131 e1. 198 e1. 8 e1.
    l_next.@@ jrel.

    # 2 zbranch: ( cond target -- )
    pc.@@ htab. 2 add !!
    73 e1. 131 e1. 238 e1. 16 e1.
    73 e1. 131 e1. 62 e1. 0 e1.
    73 e1. 15 e1. 68 e1. 118 e1. 8 e1.
    l_next.@@ jrel.

    # 3 exec
    pc.@@ htab. 3 add !!
    pop-rax. 73 e1. 137 e1. 55 e1. 73 e1. 131 e1. 199 e1. 8 e1. 72 e1. 137 e1. 198 e1. l_next.@@ jrel.

    # 4..8 stack
    pc.@@ htab. 4 add !!  dup.   l_next.@@ jrel.
    pc.@@ htab. 5 add !!  drop.  l_next.@@ jrel.
    pc.@@ htab. 6 add !!  swap.  l_next.@@ jrel.
    pc.@@ htab. 7 add !!
    pop-rax. 73 e1. 137 e1. 7 e1. 73 e1. 131 e1. 199 e1. 8 e1. l_next.@@ jrel.
    pc.@@ htab. 8 add !!
    73 e1. 131 e1. 239 e1. 8 e1. 73 e1. 139 e1. 7 e1. push-rax. l_next.@@ jrel.

    # 9 get, 10 put
    pc.@@ htab. 9 add !!
    73 e1. 139 e1. 70 e1. 248 e1. 72 e1. 139 e1. 4 e1. 195 e1. 73 e1. 137 e1. 70 e1. 248 e1. l_next.@@ jrel.
    pc.@@ htab. 10 add !!
    73 e1. 131 e1. 238 e1. 16 e1. 73 e1. 139 e1. 70 e1. 8 e1. 73 e1. 139 e1. 14 e1. 72 e1. 137 e1. 12 e1. 195 e1. l_next.@@ jrel.

    # 11..14 add, nand, shr, lt
    pc.@@ htab. 11 add !! add.  l_next.@@ jrel.
    pc.@@ htab. 12 add !! nand. l_next.@@ jrel.
    pc.@@ htab. 13 add !! shr.  l_next.@@ jrel.
    pc.@@ htab. 14 add !! lt.   l_next.@@ jrel.

    # 15 sys (0=bye, 1=key, 2=emit, 3=depth)
    pc.@@ htab. 15 add !!
    pop-rax.
    72 e1. 133 e1. 192 e1. 15 e1. 132 e1. pc.@@ p_l0.!! 0 e4.
    72 e1. 131 e1. 248 e1. 1 e1. 15 e1. 132 e1. pc.@@ p_l1.!! 0 e4.
    72 e1. 131 e1. 248 e1. 2 e1. 15 e1. 132 e1. pc.@@ p_l2.!! 0 e4.
    depth. l_next.@@ jrel.

    pc.@@ l_key.!!
    72 e1. 131 e1. 236 e1. 8 e1. 73 e1. 137 e1. 245 e1.
    49 e1. 192 e1. 49 e1. 255 e1. 72 e1. 137 e1. 230 e1. 186 e1. 1 e4. 15 e1. 5 e1.
    76 e1. 137 e1. 238 e1.
    72 e1. 131 e1. 248 e1. 1 e1. 15 e1. 182 e1. 4 e1. 36 e1.
    72 e1. 199 e1. 194 e1. -1 e4. 72 e1. 15 e1. 69 e1. 194 e1.
    72 e1. 131 e1. 196 e1. 8 e1. push-rax. l_next.@@ jrel.

    pc.@@ l_emit.!!
    73 e1. 131 e1. 238 e1. 8 e1. 65 e1. 138 e1. 6 e1.
    72 e1. 131 e1. 236 e1. 8 e1. 136 e1. 4 e1. 36 e1. 73 e1. 137 e1. 245 e1.
    184 e1. 1 e4. 191 e1. 1 e4. 72 e1. 137 e1. 230 e1. 186 e1. 1 e4. 15 e1. 5 e1.
    76 e1. 137 e1. 238 e1. 72 e1. 131 e1. 196 e1. 8 e1. l_next.@@ jrel.

    pc.@@ l_bye.!!
    49 e1. 255 e1. 184 e1. 231 e4. 15 e1. 5 e1.

    # 16-entry signed 16-bit relative offset table
    pc.@@ l_tab.!!
    0 begin dup 16 lt while
        dup htab. add @@ l_tab.@@ sub e2.
        1 add
    repeat drop

    align16.
    pc.@@ o_mem.!!
    0 begin dup main_cells.@@ lt while
        dup 2 eq if main_here.@@
        else dup 4 eq if target@@ 1 add @@
        else dup 6 eq if 0
        else dup @@
        then then then
        e8.
        1 add
    repeat drop

    # Patch immediates & branches
    o_mem.@@ va. add dup p_rbx.@@ p8.
    1048576 add dup p_r12.@@ p8.
    8192 add p_rs.@@ p8.

    l_tab.@@ p_tab.@@ 4 add sub p_tab.@@ p4.
    l_fnib.@@ p_fnib.@@ 4 add sub p_fnib.@@ p4.
    l_bye.@@ p_halt.@@ 4 add sub p_halt.@@ p4.
    l_bye.@@ p_l0.@@ 4 add sub p_l0.@@ p4.
    l_key.@@ p_l1.@@ 4 add sub p_l1.@@ p4.
    l_emit.@@ p_l2.@@ 4 add sub p_l2.@@ p4.

    # Static Elf64_Ehdr @ 0 + 1 PT_LOAD @ 64
    127 0 p1. 69 1 p1. 76 2 p1. 70 3 p1. 2 4 p1. 1 5 p1. 1 6 p1.
    2 16 p2. 62 18 p2. 1 20 p4.
    va. 120 add 24 p8.
    64 32 p8.
    64 52 p2. 56 54 p2. 1 56 p2.

    1 64 p4. 7 68 p4. 0 72 p8. va. 80 p8. va. 88 p8.
    pc.@@ 96 p8.
    o_mem.@@ 1064960 add 104 p8.
    4096 112 p8.

    0 begin dup pc.@@ lt while
        dup buf. add @@ emit
        1 add
    repeat drop
.end

0 has_dyn.!!
0 o_mem.!!
