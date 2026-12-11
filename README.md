# 1st

A self-hosting, 64-bit `u4`-stream Forth and x86-64 ELF64 compiler/JIT in four files.

## Overview

`1st` bootstraps from a small (<120-line) ISO C11 VM ([vm.c](vm.c)) through a three-stage Forth tower ([1st.4th](1st.4th)), regenerates its own Stage 1 hex seed ([stage1.4th](stage1.4th)), and compiles itself into a standalone, self-compiling x86-64 Linux ELF64 JIT binary ([elf64.4th](elf64.4th)).

| File | Role |
|---|---|
| [vm.c](vm.c) | 16-opcode, 64-bit `u4`-stream VM (`HEAP = 131072` `u64`s, `STACK = 1024`) |
| [1st.4th](1st.4th) | Stage 1 (compact hex seed) → Stage 2 (bootstrap Forth) → Stage 3 (64-bit stdlib, strings, temp lambdas, scoping, suffixes) |
| [stage1.4th](stage1.4th) | Pure-Forth assembler that regenerates line 1 of [1st.4th](1st.4th) byte-for-byte |
| [elf64.4th](elf64.4th) | Unified x86-64 ELF64 AOT compiler, SysV C FFI builder, and self-compiling JIT |
| [test.sh](test.sh) | End-to-end build, fixed-point, AOT, FFI, and fault verification suite |

## Quick Start

Run the full build and verification suite:

```sh
./test.sh
```

Or build and run manually:

```sh
# 1. Build the C VM
cc -O2 -Wall -Wextra -Wpedantic -Werror -std=c11 vm.c -o vm

# 2. Bootstrap the self-loading ROM from 1st.4th
{ cat 1st.4th; printf '\nsave-rom\n'; } | ./vm > repl.rom

# 3. Compile the standalone native x86-64 JIT REPL
{ cat elf64.4th; printf '\ncompile-repl\n'; } | ./vm repl.rom > repl
chmod +x repl

# 4. Run interactively or pipe Forth source
./repl
```

### Fixed-Point Checks

`1st` verifies three fixed points in [test.sh](test.sh):
1. **Stage 1 fixed point**: Both `./vm repl.rom < stage1.4th` and `./repl < stage1.4th` emit line 1 of [1st.4th](1st.4th) byte-for-byte.
2. **ROM fixed point**: Both `printf 'save-rom\n' | ./vm repl.rom` and `printf 'save-rom\n' | ./repl` emit a byte-identical `repl.rom`.
3. **Self-compiling JIT fixed point**: `{ cat elf64.4th; printf '\ncompile-repl\n'; } | ./repl` emits a byte-identical `./repl` binary.

## Architecture

### The 16-Opcode `u4` VM ([vm.c](vm.c))

Instructions are 4-bit `u4` units packed big-endian (MSN first) into 64-bit `u64` words (`16` `u4`s per `u64`). All addresses (`xt`, `ip`, `here`, `get`, `put`) share a single **`u4`-addressed** memory space (`0..2097151` across `131072` `u64`s). The three variable-width opcodes (`lit`, `get`, `put`) take a 4-bit inline width `w` where `0 -> 16` (`1..15` `u4`s, `0` = full `u64`).

| `u4` | Name | Stack Effect | Semantics |
|---|---|---|---|
| `0x0` | `exit` | `( -- )` | Pop return stack into `ip` |
| `0x1` | `lit` | `( -- x )` | Read `w = next_u4` (`0 -> 16`) `u4`s MSB-first, sign-extend from `4*w` bits |
| `0x2` | `zbranch` | `( cond target -- )` | Jump to `u4` `target` if `cond == 0` |
| `0x3` | `exec` | `( target -- )` | Push `ip` to return stack, jump to `target` (`0` halts) |
| `0x4` | `dup` | `( x -- x x )` | Duplicate top of data stack |
| `0x5` | `drop` | `( x -- )` | Discard top of data stack |
| `0x6` | `swap` | `( a b -- b a )` | Swap top two items |
| `0x7` | `tor` | `( x -- )` | Move top of data stack to return stack |
| `0x8` | `fromr` | `( -- x )` | Move top of return stack to data stack |
| `0x9` | `get` | `( addr -- val )` | Load `w = next_u4` (`0 -> 16`) `u4`s MSB-first from `u4` `addr`, zero-extended |
| `0xa` | `put` | `( val addr -- )` | Store low `4*w` bits of `val` MSB-first into `w = next_u4` (`0 -> 16`) `u4`s at `addr` |
| `0xb` | `add` | `( a b -- a+b )` | 64-bit wrapping addition |
| `0xc` | `nand` | `( a b -- ~(a&b) )` | Bitwise NAND |
| `0xd` | `shr` | `( a b -- a>>b )` | Logical shift right by `(b & 63)` |
| `0xe` | `lt` | `( a b -- a<b )` | Unsigned less-than (`-1` true, `0` false) |
| `0xf` | `sys` | `( ... nr -- ... )` | `1`=getchar, `2`=putchar (any other `nr` faults) |

### Uniform Stream Format & Memory Map

`vm.c` has a single loader: it packs hex `u4`s into `mem[0..]` until the first non-hex delimiter byte (typically `\n`), starts executing at `u4` address `0`, and feeds the rest of the stream (then `stdin` after EOF) to `sys 1`.

- `mem[0..31]` (`0..511`): Bootloader zone (Stage 1 hex reader in `1st.4th`, or assembled binary-read loop in `repl.rom`)
- `mem[32]` (`512`, `entry`): Entrypoint `u4` address (`repl` XT)
- `mem[33]` (`528`, `dp`): Dictionary pointer (next free `u4` address; `here` reads `dp@`)
- `mem[34]` (`544`, `state`): `0` = interpret, `1` = compile
- `mem[35]` (`560`, `latest`): `u4` address of head of the active dictionary linked list
- `mem[36]` (`576`, `lastc`): Last byte read by `word` (used by `#` comments)
- `mem[37]` (`592`, `evalv`): XT of active evaluator (Stage 2 bootstrap evaluator, then `eval2` in Stage 3)
- `mem[38..53]` (`608..863`): Stage 1's 16-`u64` MPH `symbol-table` (Stage 2 begins at `864`)
- `here + 256` (`pad`): Scratch buffer for `word` (packed `u8` bytes, 2 `u4`s each)

### Bootstrap Tower ([1st.4th](1st.4th) & [stage1.4th](stage1.4th))

1. **Stage 1 (line 1 of `1st.4th`)**: A compact hex reader/assembler loaded at `u4` `0`. [stage1.4th](stage1.4th) discovers minimal perfect hash seeds (`h & 15`) at assembly time for both the 16 VM primitives (packed into a single `u64` `opcode-table` constant) and the Stage 2 bootstrap symbols (stored in a 16-`u64` `symbol-table` at `608`), while the 6 single-character prefixes (`!`, `#`, `,`, `:`, `=`, `@`) dispatch through a single 14-`u4` prefix table indexed by `char & 7`, `,` streams lowercase hex `u4`s or emits primitives, and `:name` compiles 16-bit calls.
2. **Stage 2**: Bootstraps plain Forth (`def`/`end`, `if`/`else`/`then`, `begin`/`while`/`repeat`/`until`/`again`, hash-only 4-`u64` dictionary entries) and installs `compex`, which automatically inlines `<op> exit` (`op > 2`) as 1 `u4` and `<get|put> <w> exit` as 2 `u4`s.
3. **Stage 3**: Upgrades the system to full 64-bit arithmetic (`shl`, `mul`, `divmod`, `slt`, `xor`), variable-width `emitlit`, `0x` hex & `'c` character literals, `s"` strings, `marker` checkpoints, `$1`..`$f` temp lambdas, `private`/`public`/`seal` dictionary scoping, and the prefix/suffix reader (`eval2`).

## Prefix & Suffix Grammar

In Stage 3, tokens support a leading `'` quote prefix and extensible single-character `suffix` words (such as `@` and `!`, marked with `flags = 3`):

```
['] stem [suffixes]
```

- **Prefix**: `'` pushes/compiles the XT (execution token) of `stem` instead of calling it. (A 2-char token `'c` is a character literal pushing ASCII `c`.)
- **Suffixes**: Any word marked `suffix` (by default `@` for `get` and `!` for `put`) can be chained left-to-right onto the end of a stem when the full token isn't in the dictionary.

Examples:

| Token | Equivalent | Meaning |
|---|---|---|
| `var!` | `var !` | Store TOS into `var` |
| `'token` | XT of `token` | Push execution token of `token` |
| `'pointer!` | `'pointer !` | Push XT of `pointer`, then store TOS into it |
| `pb@!` | `pb @ !` | Dereference `pb`, then store through it |
| `pb@@` | `pb @ @` | Double-dereference `pb` |

## Native x86-64 AOT, FFI & JIT ([elf64.4th](elf64.4th))

Load user programs *before* [elf64.4th](elf64.4th). On load, [elf64.4th](elf64.4th) snapshots `main_here` / `main_lat` and creates `marker -elf`, so compiled target images exclude [elf64.4th](elf64.4th) and `-elf` can reclaim compiler memory afterward.

### Register Convention
- `r14`: 64-bit data stack pointer (`[r14-8]` is TOS, grows upward)
- `rbx`: VM `mem` base (`mem[0..131071]`)
- `r15`: `BC_MAP` base (32-bit native VA per `u4` address; `o_put` zeros entries on self-modifying writes)
- `rsp`: Native return stack (16-byte aligned across SysV C FFI calls)

### AOT Compilation Example

```forth
# user program (loaded before elf64.4th)
def sys_getpid end
def main
    sys_getpid print 10 emit
end

# after loading elf64.4th:
def _getpid 39 0 scall end
hook sys_getpid _getpid
compile main
```

### Dynamic C FFI Example

```forth
# user program (loaded before elf64.4th)
def c_abs end
def main -77 c_abs print 10 emit end

# after loading elf64.4th:
dyn-begin
s" libc.so.6" need-lib
s" abs" imp-sym
dyn-end

def _abs 0 got-va 1 ccall end
hook c_abs _abs
compile main
```

## Reference

See [GLOSSARY.md](GLOSSARY.md) for the complete word and syntax reference.
