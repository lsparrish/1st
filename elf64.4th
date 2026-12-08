# elf64.4th - Pure-1st 64-bit native x86-64 dynamic ELF64 emitter & drop-in Forth translator
# Runs on untouched 1st (vm.c + 1st.4th / ./repl).
# Emits a standalone Linux x86-64 ELF64 with PT_INTERP + PT_DYNAMIC
# that links directly against a shared library (e.g. libcuda.so.1) with zero C.
#
# Drop-in Forth usage:
#   compile. <word>                      Compile plain 1st Forth word to ELF64 on stdout
#   hook. <forth-word> <emitter-word>    Bind a Forth stub XT to a custom native emitter
#
# Runtime register convention in emitted ELF:
#   r14 = 64-bit data stack pointer ([r14-8] = TOS, grows upward)
#   r12 = 64-bit data stack base (for depth)
#   rbx = embedded VM mem[0..main_here] base (for dual-mode heap/64-bit memory ops)
#   rsp = native return stack (16-byte aligned across all ccall invocations)

32768 arena

4194304 const. va         # Base load virtual address (0x400000)
229376  const. buf        # Scratch buffer for emitted ELF bytes (288 KiB headroom)
73728   const. pc         # Current file offset (= vaddr - va)

# Dynamic ELF bookkeeping slots (in 1st scratch memory @ 73732..73899)
73732   const. o_interp   # .interp file offset
73736   const. o_strtab   # .dynstr file offset
73740   const. sz_strtab  # .dynstr byte size
73744   const. o_symtab   # .dynsym file offset
73748   const. o_hash     # .hash file offset
73752   const. o_rela     # .rela.dyn file offset
73756   const. o_dyn      # .dynamic file offset
73760   const. o_got      # .got file offset
73764   const. o_entry    # _start file offset
73768   const. n_imp      # number of imported symbols
73772   const. imp_str    # array of up to 32 .dynstr offsets (73772..73899)

# Drop-in Forth bytecode translator bookkeeping & tables (73900..229375)
73900   const. o_mem      # file offset of embedded VM mem[0..main_here]
73904   const. n_fix      # number of pending rel32 jump/call fixups
73908   const. wl_hd      # worklist head index
73912   const. wl_tl      # worklist tail index
73916   const. n_hook     # number of registered XT -> native emitter hooks
73920   const. cur_ip     # current bytecode IP during translation
73924   const. main_here  # snapshot of main Forth dictionary here (target@@ @@)
73928   const. has_dyn    # 1 if dyn-begin. was called before compile.
73932   const. p_rbx      # patch offset for mov rbx, MEM_VA in _start
73936   const. p_r12      # patch offset for mov r12, DS_VA in _start
74000   const. hooks      # 64 x 8B (bc_xt, emitter_xt) intrinsic hooks
74512   const. wl         # 1024 x 4B worklist of bytecode target addrs
78608   const. fixups     # 2048 x 8B (patch_pc, bc_target) rel32 fixups
98304   const. bc_map     # 32768 x 4B map: bc_addr -> native pc (0 = untranslated)

# --- Byte emission helpers --------------------------------------------------
def. e1   pc.@@ buf. add !   pc.@@ 1 add pc.!! .end
def. e2   dup 255 and e1. 8 shr 255 and e1. .end
def. e4   pc.@@ buf. add !!  pc.@@ 4 add pc.!! .end
def. e8   e4. 0 e4. .end
def. align8 begin pc.@@ 7 and while 0 e1. repeat .end
def. cur-va pc.@@ va. add .end

# Emit raw ASCII from stdin up to '`' (96) + NUL terminator (use at top level)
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
    n_imp.@@ 4 mul imp_str. add !!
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
        dup 4 mul imp_str. add @@ e4.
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
        over 24 mul o_rela.@@ add buf. add !!
        0 e8.
        1 add
    repeat drop
.end

def. got-va  8 mul o_got.@@ add va. add .end

# Mark _start entry point: r14 = 0x414000 (64-bit data stack in .bss)
def. start-here
    pc.@@ o_entry.!!
    73 e1. 190 e1. 4358144 e8.                  # mov r14, 0x414000
.end

# Push Linux _start argc ([rsp]) and &argv[0] (rsp+8) onto r14
def. push-args
    72 e1. 139 e1. 4 e1. 36 e1.                 # mov rax, [rsp]
    73 e1. 137 e1. 6 e1. 73 e1. 131 e1. 198 e1. 8 e1.
    72 e1. 141 e1. 68 e1. 36 e1. 8 e1.          # lea rax, [rsp+8]
    73 e1. 137 e1. 6 e1. 73 e1. 131 e1. 198 e1. 8 e1.
.end

# Push Linux _start argc ([rsp]) and argv[1] ([rsp+16]) onto r14
def. push-argv
    72 e1. 139 e1. 4 e1. 36 e1.
    73 e1. 137 e1. 6 e1. 73 e1. 131 e1. 198 e1. 8 e1.
    72 e1. 139 e1. 68 e1. 36 e1. 16 e1.
    73 e1. 137 e1. 6 e1. 73 e1. 131 e1. 198 e1. 8 e1.
.end

def. p4  buf. add !! .end
def. p2  over 255 and over buf. add !  swap 8 shr 255 and swap 1 add buf. add ! .end
def. p1  buf. add ! .end

def. dyn-dump
    # Elf64_Ehdr @ 0
    127 0 p1. 69 1 p1. 76 2 p1. 70 3 p1. 2 4 p1. 1 5 p1. 1 6 p1.
    2 16 p2. 62 18 p2. 1 20 p4.
    o_entry.@@ va. add 24 p4.
    64 32 p4.
    64 52 p2. 56 54 p2. 4 56 p2.

    # Phdr 0: PT_PHDR @ 64
    6 64 p4. 4 68 p4. 64 72 p4.
    64 va. add 80 p4. 64 va. add 88 p4.
    224 96 p4. 224 104 p4. 8 112 p4.

    # Phdr 1: PT_INTERP @ 120
    3 120 p4. 4 124 p4. o_interp.@@ 128 p4.
    o_interp.@@ va. add 136 p4. o_interp.@@ va. add 144 p4.
    28 152 p4. 28 160 p4. 1 168 p4.

    # Phdr 2: PT_LOAD (RWX, full file + 128 KiB .bss) @ 176
    1 176 p4. 7 180 p4. 0 184 p4.
    va. 192 p4. va. 200 p4.
    pc.@@ 208 p4. pc.@@ 655360 add 216 p4. 4096 224 p4.

    # Phdr 3: PT_DYNAMIC @ 232
    2 232 p4. 6 236 p4. o_dyn.@@ 240 p4.
    o_dyn.@@ va. add 248 p4. o_dyn.@@ va. add 256 p4.
    160 264 p4. 160 272 p4. 8 280 p4.

    0 begin dup pc.@@ lt while
        dup buf. add @ emit
        1 add
    repeat drop
.end

# --- 64-bit native x86-64 primitives (r14 = 64-bit DS pointer) --------------
def. push-rax  73 e1. 137 e1. 6 e1. 73 e1. 131 e1. 198 e1. 8 e1. .end
def. pop-rax   73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 139 e1. 6 e1. .end

def. lit    184 e1. e4. push-rax. .end
def. dup    73 e1. 139 e1. 70 e1. 248 e1. push-rax. .end
def. drop   73 e1. 131 e1. 238 e1. 8 e1. .end
def. swap   73 e1. 139 e1. 70 e1. 248 e1. 73 e1. 135 e1. 70 e1. 240 e1. 73 e1. 137 e1. 70 e1. 248 e1. .end
def. over   73 e1. 139 e1. 70 e1. 240 e1. push-rax. .end
def. add    pop-rax. 73 e1. 1 e1. 70 e1. 248 e1. .end
def. sub    pop-rax. 73 e1. 41 e1. 70 e1. 248 e1. .end
def. mul    73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 139 e1. 70 e1. 248 e1.
            73 e1. 15 e1. 175 e1. 6 e1. 73 e1. 137 e1. 70 e1. 248 e1. .end
def. divmod 73 e1. 139 e1. 70 e1. 240 e1. 72 e1. 153 e1. 73 e1. 247 e1. 126 e1. 248 e1.
            73 e1. 137 e1. 86 e1. 240 e1. 73 e1. 137 e1. 70 e1. 248 e1. .end
def. and    pop-rax. 73 e1. 33 e1. 70 e1. 248 e1. .end
def. or     pop-rax. 73 e1. 9  e1. 70 e1. 248 e1. .end
def. xor    pop-rax. 73 e1. 49 e1. 70 e1. 248 e1. .end
def. shr    73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 139 e1. 14 e1. 73 e1. 211 e1. 110 e1. 248 e1. .end
def. mask32 65 e1. 139 e1. 70 e1. 248 e1. 73 e1. 137 e1. 70 e1. 248 e1. .end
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
def. call   232 e1. pc.@@ 4 add sub e4. .end

# Memory ops (64-bit address on TOS)
def. get8   73 e1. 139 e1. 70 e1. 248 e1. 72 e1. 139 e1. 0 e1. 73 e1. 137 e1. 70 e1. 248 e1. .end
def. put8   73 e1. 131 e1. 238 e1. 16 e1. 73 e1. 139 e1. 86 e1. 8 e1.
            73 e1. 139 e1. 6 e1. 72 e1. 137 e1. 2 e1. .end
def. get4   73 e1. 139 e1. 70 e1. 248 e1. 139 e1. 0 e1. 73 e1. 137 e1. 70 e1. 248 e1. .end
def. put4   73 e1. 131 e1. 238 e1. 16 e1. 73 e1. 139 e1. 86 e1. 8 e1.
            65 e1. 139 e1. 6 e1. 137 e1. 2 e1. .end
def. get1   73 e1. 139 e1. 70 e1. 248 e1. 15 e1. 182 e1. 0 e1. 73 e1. 137 e1. 70 e1. 248 e1. .end
def. put1   73 e1. 131 e1. 238 e1. 16 e1. 73 e1. 139 e1. 86 e1. 8 e1.
            65 e1. 138 e1. 6 e1. 136 e1. 2 e1. .end

# Control flow
def. if     73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 131 e1. 62 e1. 0 e1.
            15 e1. 132 e1. pc.@@ 0 e4. .end
def. then   dup 4 add pc.@@ swap sub swap buf. add !! .end
def. else   233 e1. pc.@@ 0 e4. swap then. .end
def. begin  pc.@@ .end
def. until  73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 131 e1. 62 e1. 0 e1.
            15 e1. 132 e1. pc.@@ 4 add sub e4. .end

# --- SysV AMD64 register pops & Linux syscalls ------------------------------
def. pop-rdi  73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 139 e1. 62 e1. .end
def. pop-rsi  73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 139 e1. 54 e1. .end
def. pop-rdx  73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 139 e1. 22 e1. .end
def. pop-rcx  73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 139 e1. 14 e1. .end
def. pop-r8   73 e1. 131 e1. 238 e1. 8 e1. 77 e1. 139 e1. 6  e1. .end
def. pop-r9   73 e1. 131 e1. 238 e1. 8 e1. 77 e1. 139 e1. 14 e1. .end
def. pop-r10  73 e1. 131 e1. 238 e1. 8 e1. 77 e1. 139 e1. 22 e1. .end
def. push-s   73 e1. 131 e1. 238 e1. 8 e1. 65 e1. 255 e1. 54 e1. .end

def. emit   73 e1. 131 e1. 238 e1. 8 e1. 65 e1. 138 e1. 6 e1.
            72 e1. 131 e1. 236 e1. 8 e1. 136 e1. 4 e1. 36 e1.
            184 e1. 1 e4. 191 e1. 1 e4. 72 e1. 137 e1. 230 e1.
            186 e1. 1 e4. 15 e1. 5 e1. 72 e1. 131 e1. 196 e1. 8 e1. .end

# SYS_exit_group (231): terminates main thread + CUDA driver worker threads
def. bye        pop-rdi. 184 e1. 231 e4. 15 e1. 5 e1. .end
# SYS_open (2): ( path flags mode -- fd )
def. sys-open   pop-rdx. pop-rsi. pop-rdi. 184 e1. 2 e4. 15 e1. 5 e1. push-rax. .end
# SYS_read (0): ( fd buf len -- n )
def. sys-read   pop-rdx. pop-rsi. pop-rdi. 184 e1. 0 e4. 15 e1. 5 e1. push-rax. .end
# SYS_write (1): ( fd buf len -- n )
def. sys-write  pop-rdx. pop-rsi. pop-rdi. 184 e1. 1 e4. 15 e1. 5 e1. push-rax. .end
# SYS_close (3): ( fd -- ret )
def. sys-close  pop-rdi. 184 e1. 3 e4. 15 e1. 5 e1. push-rax. .end
# SYS_fstat (5): ( fd statbuf -- ret )
def. sys-fstat  pop-rsi. pop-rdi. 184 e1. 5 e4. 15 e1. 5 e1. push-rax. .end
# SYS_clock_gettime (228): ( clk_id ts_ptr -- ret )
def. sys-clock  pop-rsi. pop-rdi. 184 e1. 228 e4. 15 e1. 5 e1. push-rax. .end
# SYS_mmap (9) anonymous RW: ( len -- ptr )
def. sys-mmap   pop-rsi.
                49 e1. 255 e1.                          # xor edi, edi (addr=NULL)
                186 e1. 3 e4.                           # mov edx, PROT_READ|PROT_WRITE
                65 e1. 186 e1. 34 e4.                   # mov r10d, MAP_PRIVATE|MAP_ANON
                73 e1. 199 e1. 192 e1. 255 e1. 255 e1. 255 e1. 255 e1. # mov r8, -1
                77 e1. 49 e1. 201 e1.                   # xor r9, r9
                184 e1. 9 e4. 15 e1. 5 e1. push-rax. .end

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

# --- Drop-in 1st bytecode-to-64-bit-x86-64 AOT translator -------------------
# Sign-extending 32->64-bit literal push: mov rax, imm32_sext; push-rax
def. slit    72 e1. 199 e1. 192 e1. e4. push-rax. .end

# 64-bit shift left: sub r14,8; mov rcx,[r14]; shl qword [r14-8], cl
def. shl     73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 139 e1. 14 e1.
             73 e1. 211 e1. 102 e1. 248 e1. .end

# Linux SYS_read 1 byte from fd 0 -> byte 0..255 or -1 on EOF
def. key     72 e1. 131 e1. 236 e1. 8 e1.
             49 e1. 192 e1. 49 e1. 255 e1. 72 e1. 137 e1. 230 e1.
             186 e1. 1 e4. 15 e1. 5 e1.
             72 e1. 131 e1. 248 e1. 1 e1.
             15 e1. 182 e1. 4 e1. 36 e1.
             72 e1. 199 e1. 194 e1. -1 e4.
             72 e1. 15 e1. 69 e1. 194 e1.
             72 e1. 131 e1. 196 e1. 8 e1.
             push-rax. .end

# Data stack depth: (r14 - r12) >> 3
def. depth   76 e1. 137 e1. 240 e1.
             76 e1. 41 e1. 224 e1.
             72 e1. 193 e1. 232 e1. 3 e1.
             push-rax. .end

# Dual-mode address resolution in rax: < 524288 -> rbx + rax (VM heap), else raw 64-bit VA
def. vm-addr 72 e1. 61 e1. 524288 e4. 115 e1. 3 e1. 72 e1. 1 e1. 216 e1. .end

def. vm-get4 73 e1. 139 e1. 70 e1. 248 e1. vm-addr.
             72 e1. 99 e1. 0 e1. 73 e1. 137 e1. 70 e1. 248 e1. .end
def. vm-put4 73 e1. 131 e1. 238 e1. 16 e1. 73 e1. 139 e1. 70 e1. 8 e1.
             vm-addr. 65 e1. 139 e1. 22 e1. 137 e1. 16 e1. .end
def. vm-get1 73 e1. 139 e1. 70 e1. 248 e1. vm-addr.
             15 e1. 182 e1. 0 e1. 73 e1. 137 e1. 70 e1. 248 e1. .end
def. vm-put1 73 e1. 131 e1. 238 e1. 16 e1. 73 e1. 139 e1. 70 e1. 8 e1.
             vm-addr. 65 e1. 138 e1. 22 e1. 136 e1. 16 e1. .end

# Dictionary lookup ( head -- xt | 0 ); reads next token from stdin
def. find-dict
    word hashpad tor
    begin dup while
        dup 12 add @@ 2 eq zeq if
            dup 4 add @@ fromr dup tor eq if
                fromr drop 8 add @@ exit
            then
        then
        @@
    repeat
    fromr drop
.end

# Inside a target-arena '.' word, main latest is swapped into target[4], target latest is latest@@
def. find-main  target@@ 4 add @@ find-dict. .end
def. find-tgt   latest@@ find-dict. .end

# Register intrinsic hook: hook. <main-forth-word> <target-emitter-word>
def. hook
    find-main.
    find-tgt.
    n_hook.@@ 8 mul hooks. add
    dup tor 4 add !!
    fromr !!
    n_hook.@@ 1 add n_hook.!!
.end

def. find-hook
    tor
    0 begin dup n_hook.@@ lt while
        dup 8 mul hooks. add
        dup @@ fromr dup tor eq if
            4 add @@ swap drop fromr drop exit
        then
        drop 1 add
    repeat
    drop fromr drop 0
.end

def. add-fix
    n_fix.@@ 8 mul fixups. add
    pc.@@ over !!
    4 add !!
    n_fix.@@ 1 add n_fix.!!
.end

def. enqueue
    dup 4 mul bc_map. add @@ if drop exit then
    wl_tl.@@ 4 mul wl. add !!
    wl_tl.@@ 1 add wl_tl.!!
.end

def. xlate-call
    dup find-hook. dup if
        swap drop exec exit
    then
    drop
    232 e1. dup add-fix. 0 e4. enqueue.
.end

# Translate one VM opcode ( op -- cont ), advancing cur_ip past any operands
def. xlate-op
    dup 32 ge over 128 lt and if 32 sub lit. 1 exit then
    dup 0  eq if drop ret. 0 exit then
    dup 1  eq if drop cur_ip.@@ @@ slit. cur_ip.@@ 4 add cur_ip.!! 1 exit then
    dup 2  eq if drop cur_ip.@@ @@ 233 e1. dup add-fix. 0 e4. enqueue. 0 exit then
    dup 3  eq if drop cur_ip.@@ @@ cur_ip.@@ 4 add cur_ip.!!
                 73 e1. 131 e1. 238 e1. 8 e1. 73 e1. 131 e1. 62 e1. 0 e1.
                 15 e1. 132 e1. dup add-fix. 0 e4. enqueue. 1 exit then
    dup 5  eq if drop 0 lit. bye. 0 exit then
    dup 6  eq if drop dup. 1 exit then
    dup 7  eq if drop drop. 1 exit then
    dup 8  eq if drop swap. 1 exit then
    dup 9  eq if drop over. 1 exit then
    dup 10 eq if drop tor. 1 exit then
    dup 11 eq if drop fromr. 1 exit then
    dup 12 eq if drop vm-get4. 1 exit then
    dup 13 eq if drop vm-put4. 1 exit then
    dup 140 eq if drop vm-get1. 1 exit then
    dup 141 eq if drop vm-put1. 1 exit then
    dup 14 eq if drop add. 1 exit then
    dup 15 eq if drop sub. 1 exit then
    dup 16 eq if drop mul. 1 exit then
    dup 17 eq if drop divmod. 1 exit then
    dup 18 eq if drop and. 1 exit then
    dup 19 eq if drop or. 1 exit then
    dup 20 eq if drop xor. 1 exit then
    dup 21 eq if drop shl. 1 exit then
    dup 22 eq if drop shr. 1 exit then
    dup 23 eq if drop eq. 1 exit then
    dup 24 eq if drop lt. 1 exit then
    dup 25 eq if drop key. 1 exit then
    dup 26 eq if drop emit. 1 exit then
    dup 27 eq if drop depth. 1 exit then
    dup 28 eq if drop cur_ip.@@ @@ cur_ip.@@ 4 add cur_ip.!! xlate-call. 1 exit then
    drop 15 e1. 11 e1. 0
.end

def. xlate-from
    cur_ip.!!
    begin
        cur_ip.@@ 4 mul bc_map. add @@ if
            233 e1. cur_ip.@@ 4 mul bc_map. add @@ pc.@@ 4 add sub e4.
            exit
        then
        pc.@@ cur_ip.@@ 4 mul bc_map. add !!
        cur_ip.@@ @
        cur_ip.@@ 1 add cur_ip.!!
        xlate-op.
    while repeat
.end

# Default dynamic header when compile. is called without prior dyn-begin./dyn-end.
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
    target@@ @@ main_here.!!
    0 begin dup main_here.@@ lt while
        dup 4 mul bc_map. add 0 swap !!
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
    # Translate all reachable bytecode blocks
    begin wl_hd.@@ wl_tl.@@ lt while
        wl_hd.@@ 4 mul wl. add @@
        wl_hd.@@ 1 add wl_hd.!!
        dup 4 mul bc_map. add @@ if drop else xlate-from. then
    repeat
    # Patch all relative call/jmp/je fixups
    0 begin dup n_fix.@@ lt while
        dup 8 mul fixups. add
        dup @@ swap 4 add @@
        4 mul bc_map. add @@
        over 4 add sub
        swap buf. add !!
        1 add
    repeat drop
    # Embed VM mem[0..main_here] at end of file (followed by zeroed .bss heap + DS)
    align8.
    pc.@@ o_mem.!!
    0 begin dup main_here.@@ lt while
        dup @ e1.
        1 add
    repeat drop
    o_mem.@@ va. add p_rbx.@@ p4.
    o_mem.@@ va. add 524288 add p_r12.@@ p4.
    dyn-dump.
    0 has_dyn.!!
.end

0 has_dyn.!!
0 n_hook.!!
0 o_mem.!!
