# elf64.4th - Pure-1st 64-bit native x86-64 dynamic ELF64 emitter
# Runs on untouched 1st (vm.c + 1st.4th / ./repl).
# Emits a standalone Linux x86-64 ELF64 with PT_INTERP + PT_DYNAMIC
# that links directly against a shared library (e.g. libcuda.so.1) with zero C.
#
# Runtime register convention in emitted ELF:
#   r14 = 64-bit data stack pointer ([r14-8] = TOS, grows upward)
#   rsp = native return stack (16-byte aligned across all ccall invocations)

32768 arena

4194304 const. va         # Base load virtual address (0x400000)
81920   const. buf        # Scratch buffer for emitted ELF bytes (448 KiB headroom)
73728   const. pc         # Current file offset (= vaddr - va)

# Dynamic ELF bookkeeping slots (in 1st scratch memory @ 49156..49320)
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
73772   const. imp_str    # array of up to 32 .dynstr offsets (49196..49320)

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
    pc.@@ 208 p4. pc.@@ 262144 add 216 p4. 4096 224 p4.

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
