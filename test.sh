#!/bin/sh
set -eu

CC="${CC:-cc}"
CFLAGS="-O2 -Wall -Wextra -Wpedantic -Werror -std=c11"

echo "[1/6] Compiling vm.c ($CFLAGS)..."
$CC $CFLAGS vm.c -o vm

echo "[2/6] Bootstrapping repl.rom and standalone ./repl ELF from 1st.4th..."
./vm -o repl.rom -e repl < 1st.4th

echo "[3/6] Verifying stage1.4th fixed-point via both ./vm and standalone ./repl..."
head -n 1 1st.4th > line1.tmp
./vm repl.rom < stage1.4th > s1_vm.tmp
./repl < stage1.4th > s1_elf.tmp
cmp line1.tmp s1_vm.tmp
cmp line1.tmp s1_elf.tmp
rm -f line1.tmp s1_vm.tmp s1_elf.tmp

echo "[4/6] Running Forth core & edge-case tests..."
out=$(printf '%s\n' \
    '1 2 add print' \
    '0 print' \
    '42 print' \
    '-42 print' \
    '2147483647 print' \
    '-2147483648 print' \
    'def fib dup 2 lt if exit then dup 1 sub recurse swap 2 sub recurse add end 10 fib print' \
    '10 emit' | ./repl)
expected="3 0 42 -42 2147483647 -2147483648 55 "
if [ "$out" != "$expected" ]; then
    echo "FAIL: expected [$expected], got [$out]" >&2
    exit 1
fi

echo "[5/6] Verifying pure-Forth AOT compiler (aot.4th -> native x86-64 ELF)..."
./repl < aot.4th > fib_native
chmod +x fib_native
aot_out=$(./fib_native)
if [ "$aot_out" != "9227465" ]; then
    echo "FAIL: fib_native expected [9227465], got [$aot_out]" >&2
    exit 1
fi
rm -f fib_native

echo "[6/6] Verifying fault exit codes and CLI guards..."
rm -f bad.rom
if printf 'drop\n' | ./vm repl.rom -o bad.rom 2>/dev/null; then
    echo "FAIL: ds underflow should exit non-zero" >&2
    exit 1
fi
if [ -e bad.rom ]; then
    echo "FAIL: -o snapshot should not be written on VM fault" >&2
    exit 1
fi
if ./vm repl.rom extra.4th 2>/dev/null; then
    echo "FAIL: extra positional arg should exit non-zero" >&2
    exit 1
fi

echo "ALL TESTS PASSED."
