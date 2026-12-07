# aot.4th - Pure-Forth x86-64 Linux ELF AOT compiler (runs on repl.rom or standalone ./repl)
# Emits a tiny standalone native x86-64 ELF binary to stdout:
#   ./repl < aot.4th > fib_native && chmod +x fib_native && ./fib_native
# Register convention: r14 = data stack pointer (top at [r14-4]), rsp = native return stack.

32768 arena

49152 const. buf        # scratch buffer for emitted ELF bytes
65536 const. pc         # current file offset (= virtual addr - 0x400000)
65540 const. f_fib      # native offset of fib
65544 const. f_prt      # native offset of print
65548 const. p_ent      # patch slot for jump from _start -> main

def. e1   pc.@@ buf. add !   pc.@@ 1 add pc.!! .end
def. e2   dup 255 and e1. 8 shr 255 and e1. .end
def. e4   pc.@@ buf. add !!  pc.@@ 4 add pc.!! .end
def. e8   e4. 0 e4. .end

# Native x86-64 Forth primitives (r14 = DS pointer, [r14-4] = TOS)
def. lit    184 e1. e4. 65 e1. 137 e1. 6 e1. 73 e1. 131 e1. 198 e1. 4 e1. .end
def. dup    65 e1. 139 e1. 70 e1. 252 e1. 65 e1. 137 e1. 6 e1. 73 e1. 131 e1. 198 e1. 4 e1. .end
def. drop   73 e1. 131 e1. 238 e1. 4 e1. .end
def. swap   65 e1. 139 e1. 70 e1. 252 e1. 65 e1. 135 e1. 70 e1. 248 e1. 65 e1. 137 e1. 70 e1. 252 e1. .end
def. add    73 e1. 131 e1. 238 e1. 4 e1. 65 e1. 139 e1. 6 e1. 65 e1. 1 e1. 70 e1. 252 e1. .end
def. sub    73 e1. 131 e1. 238 e1. 4 e1. 65 e1. 139 e1. 6 e1. 65 e1. 41 e1. 70 e1. 252 e1. .end
def. divmod 65 e1. 139 e1. 70 e1. 248 e1. 153 e1. 65 e1. 247 e1. 126 e1. 252 e1.
            65 e1. 137 e1. 86 e1. 248 e1. 65 e1. 137 e1. 70 e1. 252 e1. .end
def. lt     73 e1. 131 e1. 238 e1. 4 e1. 65 e1. 139 e1. 6 e1. 65 e1. 57 e1. 70 e1. 252 e1.
            15 e1. 156 e1. 192 e1. 15 e1. 182 e1. 192 e1. 247 e1. 216 e1. 65 e1. 137 e1. 70 e1. 252 e1. .end
def. zeq    65 e1. 131 e1. 126 e1. 252 e1. 0 e1.
            15 e1. 148 e1. 192 e1. 15 e1. 182 e1. 192 e1. 247 e1. 216 e1. 65 e1. 137 e1. 70 e1. 252 e1. .end
def. tor    73 e1. 131 e1. 238 e1. 4 e1. 65 e1. 139 e1. 6 e1. 80 e1. .end
def. fromr  88 e1. 65 e1. 137 e1. 6 e1. 73 e1. 131 e1. 198 e1. 4 e1. .end
def. ret    195 e1. .end
def. call   232 e1. pc.@@ 4 add sub e4. .end

# Native control flow (32-bit relative jumps)
def. if     73 e1. 131 e1. 238 e1. 4 e1. 65 e1. 131 e1. 62 e1. 0 e1.
            15 e1. 132 e1. pc.@@ 0 e4. .end
def. then   dup 4 add pc.@@ swap sub swap buf. add !! .end
def. else   233 e1. pc.@@ 0 e4. swap then. .end
def. begin  pc.@@ .end
def. until  73 e1. 131 e1. 238 e1. 4 e1. 65 e1. 131 e1. 62 e1. 0 e1.
            15 e1. 132 e1. pc.@@ 4 add sub e4. .end

# Linux x86-64 syscalls: emit (write 1 byte to fd 1) and bye (exit 0)
def. emit   73 e1. 131 e1. 238 e1. 4 e1. 65 e1. 138 e1. 6 e1.
            72 e1. 131 e1. 236 e1. 8 e1. 136 e1. 4 e1. 36 e1.
            184 e1. 1 e4. 191 e1. 1 e4. 72 e1. 137 e1. 230 e1.
            186 e1. 1 e4. 15 e1. 5 e1. 72 e1. 131 e1. 196 e1. 8 e1. .end
def. bye    49 e1. 255 e1. 184 e1. 60 e4. 15 e1. 5 e1. .end

# Emit 120-byte ELF64 header (64B Ehdr + 56B PT_LOAD at VA = 0x400000)
def. elfhdr
    0 pc.!!
    127 e1. 69 e1. 76 e1. 70 e1. 2 e1. 1 e1. 1 e1. 0 e1. 0 e8.
    2 e2. 62 e2. 1 e4. 4194424 e8. 64 e8. 0 e8. 0 e4. 64 e2. 56 e2. 1 e2. 0 e2. 0 e2. 0 e2.
    1 e4. 7 e4. 0 e8. 4194304 e8. 4194304 e8. 0 e8. 0 e8. 4096 e8.
.end

def. dump
    pc.@@ 96 buf. add !!
    pc.@@ 65536 add 104 buf. add !!
    0 begin dup pc.@@ lt while
        dup buf. add @ emit
        1 add
    repeat drop
.end

# =========================================================================
# Compile native x86-64 fib(35) + print into a standalone Linux ELF
# =========================================================================
elfhdr.

# _start @ 0x400078: init r14 = 0x404000 (data stack in .bss), jmp main
73 e1. 190 e1. 4210688 e8.              # mov r14, 0x404000
233 e1. pc.@@ p_ent.!! 0 e4.            # jmp main (patched below)

# fib: dup 2 lt if ret then dup 1 sub fib swap 2 sub fib add ret
pc.@@ f_fib.!!
    dup. 2 lit. lt. if. ret. then.
    dup. 1 lit. sub. f_fib.@@ call.
    swap. 2 lit. sub. f_fib.@@ call.
    add. ret.

# print (non-negative): 0 tor begin 10 divmod swap 48 add tor dup zeq until drop ...
pc.@@ f_prt.!!
    0 lit. tor.
    begin. 10 lit. divmod. swap. 48 lit. add. tor. dup. zeq. until.
    drop.
    begin. fromr. dup. if. emit. 0 lit. else. drop. 1 lit. then. until.
    ret.

# Patch _start jmp -> main
p_ent.@@ dup 4 add pc.@@ swap sub swap buf. add !!

# main: 35 fib print 10 emit bye
35 lit. f_fib.@@ call.
f_prt.@@ call.
10 lit. emit.
bye.

dump.
