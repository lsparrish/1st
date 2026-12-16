#!/bin/sh
set -eu

CC="${CC:-cc}"
CFLAGS="-O2 -Wall -Wextra -Wpedantic -Werror -std=c11"

echo "[1/6] Compiling vm.c ($CFLAGS)..."
$CC $CFLAGS vm.c -o vm

echo "[2/6] Bootstrapping repl.rom from 1st.4th and compiling standalone JIT ./repl via elf64.4th..."
{ cat 1st.4th; printf '\nsave-rom\n'; } | ./vm > repl.rom
{ cat elf64.4th; printf '\ncompile-repl\n'; } | ./vm repl.rom > repl
chmod +x repl

echo "[3/6] Verifying hexboot, gvboot, save-rom, and self-compilation fixed points..."
head -n 10 1st.4th > hex.tmp
printf 'hexboot\n' | ./vm repl.rom > s1_vm.tmp
printf 'hexboot\n' | ./repl > s1_elf.tmp
cmp hex.tmp s1_vm.tmp
cmp hex.tmp s1_elf.tmp
sed -n '4,10p' 1st.4th > gv.tmp
printf 'gvboot\n' | ./vm repl.rom > gv_vm.tmp
printf 'gvboot\n' | ./repl > gv_elf.tmp
cmp gv.tmp gv_vm.tmp
cmp gv.tmp gv_elf.tmp
printf 'save-rom\n' | ./vm repl.rom > rom_vm.tmp
printf 'save-rom\n' | ./repl > rom_elf.tmp
cmp repl.rom rom_vm.tmp
cmp repl.rom rom_elf.tmp
{ cat elf64.4th; printf '\ncompile-repl\n'; } | ./repl > repl2.tmp
cmp repl repl2.tmp
rm -f hex.tmp s1_vm.tmp s1_elf.tmp gv.tmp gv_vm.tmp gv_elf.tmp rom_vm.tmp rom_elf.tmp repl2.tmp

echo "[4/6] Running 64-bit Forth core, hex, JIT, marker, and suffix tests..."
out=$(./repl <<'EOF'
1 2 add print
0 print
42 print
-42 print
9223372036854775807 print
-9223372036854775808 print
0x0 print 0x2a print -0x10 print 0xDEADBEEF print 0xffffffffffffffff print
def fib { dup 2 lt | exit } dup 1 sub recurse swap 2 sub recurse add end 10 fib print 35 fib print
'- print '0 print '' print '@ print ', print '. print 'a print
def ch '- emit '0 emit '' emit ', emit '. emit 'a emit 32 emit end ch
5 'dup exec add print
def t1 7 'dup exec add end t1 print
def inc 1 add end 41 'inc exec print
'{ '{ eq print
marker -m def f 11 end f print -m
marker -m def f 22 end f print -m
def t 0 end 99 't! 't@ print
def + 1 add end suffix 41+ print
var pa var pb pa pb! 42 pb@! pb@@ print
'dup@ 'dup get eq print
var pv 'inc pv! 41 pv@ exec print
6 7 mul print -6 7 mul print 23 5 divmod print print 1 32 shl 31 shr print 12 10 xor print
2 u64 alloc const nb nb 15 and print 0 nb ! 0 nb 16 add !
0xDEADBEEF12345678 nb 13 add ! nb 13 add @ 0xDEADBEEF12345678 eq print
0xAB nb 3 add putu8 nb 3 add getu8 print
0xC nb 7 add putu4 nb 7 add getu4 print
0 nb ! 0 nb 16 add ! 0x123456 nb 13 add patch24 nb 13 add getu4 print nb 18 add getu4 print
-1 0 lt print 0 -1 lt print -1 0 slt print 0 -1 slt print -9223372036854775808 9223372036854775807 slt print -1 0 gt print -1 0 sgt print
'0 hexval print '9 hexval print 'a hexval print 'f hexval print 'A hexval print 'F hexval print 'g hexval print 32 hexval print -1 hexval print
15 { this! } node: t1 t1 { 10 add } node-push { 2 mul } node-push 5 $1 $2 print def use-tmp $1 $2 end 3 use-tmp print node-pop 7 swap exec print def use-anon { | 10 add } exec end 5 use-anon print 15 node dup { { | 10 add } node-push { | 2 mul } node-push } with dup { 5 1 slot@ exec 2 slot@ exec } with print drop node0
vocab priv priv def _hid 100 add end priv def pub1 priv _hid priv end def pub2 priv _hid priv 1 add end 5 pub1 print 5 pub2 print s" _hid" find print
priv vocab inner inner def _in 7 add end inner def _call inner _in inner end priv def pub3 priv _call priv end 35 pub3 print s" _in" find print
s" hi" s-type 32 emit s"   ab cd  " s-trim s-word s-type 32 emit s-trim s-type 32 emit
s" 0123456789abcdef" s" 0123456789abcdef" s-eq print s" 0123456789abcdef" s" 0123456789abcdee" s-eq print
s" 0123456789abcdef" 1 s-drop s-save s>s s" 123456789abcdef" s-eq print
marker -ta hi@ 4 u64 talloc 15 and print hi@ sub print 1 page talloc 255 and print -ta hi@ heap-end eq print
10 { add } bind +10  32 +10 print
1 field r_x  2 method r_op
2 node dup { 10 node-push { | r_x@ 10 add r_x! } node-push } with
2 node dup { 3 node-push { | r_x@ 2 mul r_x! } node-push } with
swap { r_op r_op r_x@ } with print  { r_op r_op r_x@ } with print
{ dup 0 sgt } { drop 1 } { } branch _sgnp
{ dup 0 slt } { drop -1 } '_sgnp branch sgn
-9 sgn print 0 sgn print 9 sgn print
1 u64 alloc const _tl
{ | tor rget 42 tri@ exec 0 swap lt 21 and fromr swap tri@ jump } _tl swap bind _tloop
{ dup 0 sgt } { 1 sub swap 1 add swap '_tloop jump } { drop } _tl tri!
0 2000 _tloop print
def _min_div -9223372036854775808 -1 divmod end _min_div print print
def _imm99 99 end immediate def _post ~_imm99 end _post print
var _cv 0 _cv! def _incv _cv@ 1 add _cv! end def _readv ~_incv _cv@ end _readv print
def ^ sfind { dup | 16 add 1 add { state@ | writelit } -1 exit } drop 0 end prefix ^dup 'dup 1 add eq print
var _t 77 _t! def _get77 ~_t ~@ ~writelit end _get77 print
s" @" find getu4 print s" '" find print s" ~" find print s" $" find print s" ^" find print
s" prefixes" find print s" suffixes" find print s" z-has" find print
def S 1 add end suffix 41S print 41s print
10 emit
EOF
)
expected="3 0 42 -42 9223372036854775807 -9223372036854775808 0 42 -16 3735928559 -1 55 9227465 45 48 39 64 44 46 97 -0',.a 10 14 42 -1 11 22 99 42 42 -1 42 42 -42 4 3 2 6 0 -1 171 12 1 6 0 -1 -1 0 -1 -1 0 0 9 10 15 10 15 16 16 16 30 26 14 15 30 105 106 0 42 0 hi ab cd -1 0 -1 0 64 0 -1 42 30 12 -1 0 1 2000 -9223372036854775808 0 99 1 -1 77 0 0 0 0 0 0 0 0 42 42 "
if [ "$out" != "$expected" ]; then
    echo "FAIL: expected [$expected], got [$out]" >&2
    exit 1
fi
vm_nib=$(./vm repl.rom <<'EOF'
2 u64 alloc const nb nb 15 and print 0 nb ! 0 nb 16 add !
0xDEADBEEF12345678 nb 13 add ! nb 13 add @ 0xDEADBEEF12345678 eq print
0xAB nb 3 add putu8 nb 3 add getu8 print
0xC nb 7 add putu4 nb 7 add getu4 print
0 nb ! 0 nb 16 add ! 0x123456 nb 13 add patch24 nb 13 add getu4 print nb 18 add getu4 print
-1 0 lt print 0 -1 lt print -1 0 slt print 0 -1 slt print -9223372036854775808 9223372036854775807 slt print -1 0 gt print -1 0 sgt print
'0 hexval print '9 hexval print 'a hexval print 'f hexval print 'A hexval print 'F hexval print 'g hexval print 32 hexval print -1 hexval print
EOF
)
if [ "$vm_nib" != "0 -1 171 12 1 6 0 -1 -1 0 -1 -1 0 0 9 10 15 10 15 16 16 16 " ]; then
    echo "FAIL: vm_nib expected [0 -1 171 12 1 6 0 -1 -1 0 -1 -1 0 0 9 10 15 10 15 16 16 16 ], got [$vm_nib]" >&2
    exit 1
fi
pipe_out=$({ cat repl.rom; printf '21 21 add print\n'; } | ./vm)
if [ "$pipe_out" != "42 " ]; then
    echo "FAIL: piped repl.rom expected [42 ], got [$pipe_out]" >&2
    exit 1
fi

echo "[5/6] Verifying drop-in Forth -> 64-bit x86-64 ELF64 compiler (elf64.4th)..."
{
    cat <<'EOF'
64000 const slot
def inc 1 add end
def apply exec end
{ 88 print } const q_exp
def fib { dup 2 lt | exit } dup 1 sub recurse swap 2 sub recurse add end
def sys_getpid end
def main
    35 fib print
    -42 print
    -9223372036854775808 print
    -123 slot ! slot @ print
    65 64016 ! 64016 @ emit 32 emit
    1 32 shl 31 shr print
    41 'inc apply print
    -9223372036854775808 -1 divmod print print
    { | 77 print } dup drop exec
    q_exp dup drop exec
    sys_getpid 0 sgt print
    key emit
    10 emit
end
EOF
    cat elf64.4th
    printf '\n'
    cat <<'EOF'
def _getpid 39 0 scall end
hook sys_getpid _getpid
q_exp export
compile main
EOF
} | ./repl > fib_native
chmod +x fib_native
aot_out=$(printf 'Z' | ./fib_native)
aot_exp="9227465 -42 -9223372036854775808 -123 A 2 42 -9223372036854775808 0 77 88 -1 Z"
if [ "$aot_out" != "$aot_exp" ]; then
    echo "FAIL: fib_native expected [$aot_exp], got [$aot_out]" >&2
    exit 1
fi
rm -f fib_native

{
    cat <<'EOF'
def c_abs end
def c_getpid end
def main -77 c_abs print 39 0 0 0 0 0 0 c_getpid 0 sgt print 10 emit end
EOF
    cat elf64.4th
    printf '\n'
    cat <<'EOF'
dyn-begin
s" libm.so.6" need-lib
s" libc.so.6" need-lib
s" abs"       imp-sym
s" syscall"   imp-sym
dyn-end
def _abs    0 got-va 1 ccall end
def _getpid 1 got-va 7 ccall end
hook c_abs _abs
hook c_getpid _getpid
compile main
EOF
} | ./repl > ffi_native
chmod +x ffi_native
ffi_out=$(./ffi_native)
if [ "$ffi_out" != "77 -1 " ]; then
    echo "FAIL: ffi_native expected [77 -1 ], got [$ffi_out]" >&2
    exit 1
fi
rm -f ffi_native

echo "[6/6] Verifying bye (0 exec), suffix errors, fault exit codes, and CLI guards..."
bogus_vm=$(printf '99 bogus! 7 print\n' | ./vm repl.rom)
if [ "$bogus_vm" != "?
7 " ]; then
    echo "FAIL: vm bogus! expected [?\\n7 ], got [$bogus_vm]" >&2
    exit 1
fi
bogus_jit=$(printf '99 bogus! 7 print\n' | ./repl)
if [ "$bogus_jit" != "?
7 " ]; then
    echo "FAIL: repl bogus! expected [?\\n7 ], got [$bogus_jit]" >&2
    exit 1
fi
slot_guard=$(printf '1 node this! $1 $2 7 print\n' | ./repl)
if [ "$slot_guard" != "?
?
7 " ]; then
    echo "FAIL: repl slot guard expected [?\\n?\\n7 ], got [$slot_guard]" >&2
    exit 1
fi
vm_bye=$(printf '1 print bye 2 print\n' | ./vm repl.rom)
if [ "$vm_bye" != "1 " ]; then
    echo "FAIL: vm bye expected [1 ], got [$vm_bye]" >&2
    exit 1
fi
jit_bye=$(printf 'def q 0 exec end 7 print q 8 print\n' | ./repl)
if [ "$jit_bye" != "7 " ]; then
    echo "FAIL: repl 0 exec expected [7 ], got [$jit_bye]" >&2
    exit 1
fi
jit_bye2=$(printf '3 print bye 4 print\n' | ./repl)
if [ "$jit_bye2" != "3 " ]; then
    echo "FAIL: repl bye expected [3 ], got [$jit_bye2]" >&2
    exit 1
fi
if printf '0 sys\n' | ./vm repl.rom 2>/dev/null; then
    echo "FAIL: 0 sys should exit non-zero" >&2
    exit 1
fi
if printf '3 sys\n' | ./vm repl.rom 2>/dev/null; then
    echo "FAIL: 3 sys should exit non-zero" >&2
    exit 1
fi
if printf 'drop\n' | ./vm repl.rom 2>/dev/null; then
    echo "FAIL: ds underflow should exit non-zero" >&2
    exit 1
fi
if printf '1 0 div\n' | ./vm repl.rom 2>/dev/null; then
    echo "FAIL: division by zero should exit non-zero" >&2
    exit 1
fi
if printf '131072 u64 talloc\n' | ./vm repl.rom 2>/dev/null; then
    echo "FAIL: talloc overflow should exit non-zero" >&2
    exit 1
fi
if printf '0x100000 dp! def oob 1 end\n' | ./vm repl.rom 2>/dev/null; then
    echo "FAIL: dictionary link overflow should exit non-zero" >&2
    exit 1
fi
if ./vm repl.rom extra.4th 2>/dev/null; then
    echo "FAIL: extra positional arg should exit non-zero" >&2
    exit 1
fi

echo "ALL TESTS PASSED."
