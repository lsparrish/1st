# 1st

A self-hosting, 64-bit nibble-stream Forth and x86-64 ELF64 compiler/JIT in four files.

## Overview

`1st` bootstraps from a small (<200-line) ISO C11 VM ([vm.c](vm.c)) through a three-stage Forth tower ([1st.4th](1st.4th)), regenerates its own Stage 1 hex seed ([stage1.4th](stage1.4th)), and compiles itself into a standalone, self-compiling x86-64 Linux ELF64 JIT binary ([elf64.4th](elf64.4th)).

| File | Role |
|---|---|
| [vm.c](vm.c) | 16-opcode, 64-bit nibble-stream VM (`HEAP = 131072` cells, `STACK = 1024`) |
| [1st.4th](1st.4th) | Stage 1 (509-nibble hex) → Stage 2 (bootstrap Forth) → Stage 3 (full 64-bit stdlib, affixes, arenas) |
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

# 2. Bootstrap the portable big-endian ROM from 1st.4th
./vm -o repl.rom < 1st.4th

# 3. Compile the standalone native x86-64 JIT REPL
{ cat elf64.4th; printf '\n.compile-repl\n'; } | ./vm repl.rom > repl
chmod +x repl

# 4. Run interactively or pipe Forth source
./repl
```

### Fixed-Point Checks

`1st` verifies two fixed points in [test.sh](test.sh):
1. **Stage 1 fixed point**: Both `./vm repl.rom < stage1.4th` and `./repl < stage1.4th` emit line 1 of [1st.4th](1st.4th) byte-for-byte.
2. **Self-compiling JIT fixed point**: `{ cat elf64.4th; printf '\n.compile-repl\n'; } | ./repl` emits a byte-identical `./repl` binary.

## Architecture

### The 16-Opcode Nibble VM ([vm.c](vm.c))

Instructions are 4-bit nibbles packed big-endian (MSN first) into 64-bit cells (`16` nibbles per cell). Bytecode addresses (`xt`, `ip`, `here`) are **nibble indices**; memory access (`get`, `put`) operates on **cell indices** (`mem[0..131071]`).

| Nibble | Name | Stack Effect | Semantics |
|---|---|---|---|
| `0x0` | `exit` | `( -- )` | Pop return stack into `ip` |
| `0x1` | `lit` | `( -- x )` | Read `n = next_nib + 1` nibbles, sign-extend from `4*n` bits |
| `0x2` | `zbranch` | `( cond target -- )` | Jump to nibble `target` if `cond == 0` |
| `0x3` | `exec` | `( target -- )` | Push `ip` to return stack, jump to `target` (`0` halts) |
| `0x4` | `dup` | `( x -- x x )` | Duplicate top of data stack |
| `0x5` | `drop` | `( x -- )` | Discard top of data stack |
| `0x6` | `swap` | `( a b -- b a )` | Swap top two items |
| `0x7` | `tor` | `( x -- )` | Move top of data stack to return stack |
| `0x8` | `fromr` | `( -- x )` | Move top of return stack to data stack |
| `0x9` | `get` | `( cell -- val )` | `mem[cell]` |
| `0xa` | `put` | `( val cell -- )` | `mem[cell] = val` |
| `0xb` | `add` | `( a b -- a+b )` | 64-bit wrapping addition |
| `0xc` | `nand` | `( a b -- ~(a&b) )` | Bitwise NAND |
| `0xd` | `shr` | `( a b -- a>>b )` | Logical shift right by `(b & 63)` |
| `0xe` | `lt` | `( a b -- a<b )` | Signed less-than (`-1` true, `0` false) |
| `0xf` | `sys` | `( ... nr -- ... )` | `1`=getchar, `2`=putchar (any other `nr` faults) |

### Memory Header (`mem[0..7]`) & ROM Format

`.rom` snapshots are serialized as portable big-endian 64-bit cells, matching MSB-first nibble order on disk.

- `mem[0]`: Reserved (`0`, used by `load_stream` to auto-detect binary `.rom` vs. hex text)
- `mem[1]` (`entry`): Entrypoint nibble address (`128`, i.e. cell `8`)
- `mem[2]` (`here`): Next free nibble address
- `mem[3]` (`state`): `0` = interpret, `1` = compile
- `mem[4]` (`latest`): Head cell of the active dictionary linked list
- `mem[5]` (`lastc`): Last byte read by `word` (used by `#` comments)
- `mem[6]` (`target`): Pointer to current target arena descriptor (`[here, latest, ...]`)
- `mem[7]` (`evalv`): XT of active evaluator (`eval` in Stage 2, `eval2` in Stage 3)
- Cell `128000` (`pad`): Scratch buffer for `word`

### Bootstrap Tower ([1st.4th](1st.4th) & [stage1.4th](stage1.4th))

1. **Stage 1 (line 1 of `1st.4th`)**: A 509-nibble hex reader/assembler. It searches no symbol table for primitives—instead, [stage1.4th](stage1.4th) discovers a minimal perfect hash seed (`opseed`) at assembly time so all 16 primitive names hash to distinct 4-bit nibbles packed into a single 64-bit `optable` constant.
2. **Stage 2**: Bootstraps plain Forth (`def`/`end`, `if`/`else`/`then`, `begin`/`while`/`repeat`/`until`/`again`, hash-only 4-cell dictionary entries) and installs `compex`, which automatically inlines any word whose body is `<op> exit` (`op > 2`) as a single nibble.
3. **Stage 3**: Upgrades the system to full 64-bit arithmetic (`shl`, `mul`, `divmod`, `ult`, `xor`), variable-width `emitlit`, `0x` hex & `'c` character literals, target `arena`s, and the prefix/suffix affix reader (`eval2`).

## Prefix & Suffix Affix Grammar

In Stage 3, tokens separate cleanly into **prefixes** (left: how to look up or quote the stem) and **suffixes** (right: fused postfix operations executed after the stem):

```
[prefixes] stem [suffixes]
```

- **Prefixes (resolution / quoting mode, any order for length > 1):**
  - `'` — **Quote**: push/compile the XT (execution token) of the word instead of calling it. (A 2-char token `'c` is a character literal pushing ASCII `c`.)
  - `.` — **Target arena**: look up/define the word in the active `target` arena rather than the main dictionary.
- **Suffixes (fused postfix actions, chainable left-to-right):**
  - `@` — **Fetch** (`get`, `mem[addr]`)
  - `!` — **Store** (`put`, `mem[addr] = val`)

Examples:

| Token | Equivalent | Meaning |
|---|---|---|
| `var!` | `var !` | Store TOS into `var` |
| `'token` | XT of `token` | Push execution token of `token` |
| `'pointer!` | `'pointer !` | Push XT of `pointer`, then store TOS into it |
| `.pc@` | `.pc @` | Fetch target variable `pc` |
| `'.jit-putn` | XT of `.jit-putn` | Push XT of `jit-putn` in the target arena |
| `pb@!` | `pb @ !` | Dereference `pb`, then store through it |
| `pb@@` | `pb @ @` | Double-dereference `pb` |

## Native x86-64 AOT, FFI & JIT ([elf64.4th](elf64.4th))

[elf64.4th](elf64.4th) loads into a `4096 arena` so its compiler words stay isolated from user programs and from the compiled target image.

### Register Convention
- `r14`: 64-bit data stack pointer (`[r14-8]` is TOS, grows upward)
- `rbx`: VM `mem` base (`mem[0..131071]`)
- `r15`: `BC_MAP` base (32-bit native VA per nibble address; `jit-putn` zeros entries on self-modifying writes)
- `rsp`: Native return stack (16-byte aligned across SysV C FFI calls)

### AOT Compilation Example

```forth
def sys_getpid end
.def _getpid 39 0 .scall .end
.hook sys_getpid _getpid

def main
    sys_getpid print 10 emit
end
.compile main
```

### Dynamic C FFI Example

```forth
.dyn-begin
.need-lib libc.so.6`
.imp-sym abs`
.dyn-end

def c_abs end
.def _abs 0 .got-va 1 .ccall .end
.hook c_abs _abs

def main -77 c_abs print 10 emit end
.compile main
```

## Reference

See [GLOSSARY.md](GLOSSARY.md) for the complete word and syntax reference.
