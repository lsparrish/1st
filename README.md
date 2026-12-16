# 1st

A self-hosting, 64-bit `u4`-stream Forth and x86-64 ELF64 compiler/JIT in four files.

## Overview

`1st` bootstraps from a small (<120-line) ISO C11 VM ([vm.c](vm.c)) through a self-regenerating three-stage Forth tower ([1st.4th](1st.4th)) and compiles itself into a standalone, self-compiling x86-64 Linux ELF64 JIT binary ([elf64.4th](elf64.4th)).

| File | Role |
|---|---|
| [vm.c](vm.c) | 16-opcode, 64-bit `u4`-stream VM (`HEAP = 131072` `u64`s, `STACK = 1024`) |
| [1st.4th](1st.4th) | `hexinit` (line 1: 64-`u4` hex loader) + `hexboot` (lines 2–3: `g`–`v` decoder) + `gvboot` (lines 4–10) → `avxwords` (lines 11–101, `0–9a–v` + `w`/`x`/`z` over 64-slot hash table) → Stage 2/3 Forth (64-bit stdlib, `tri` jumps, vocabularies, `unhash`, suffixes) |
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

# 4. Run interactively, pass source files (read in order before stdin), or pipe Forth source
./repl [file.4th ...]
```

### Fixed-Point Checks

`1st` verifies four fixed points in [test.sh](test.sh):
1. **Bootstrap fixed points (`hexboot` & `gvboot`)**: Both `./vm repl.rom` and `./repl` regenerate lines 1–10 (`hexboot`) and lines 4–10 (`gvboot`) of [1st.4th](1st.4th) byte-for-byte.
2. **ROM fixed point**: Both `printf 'save-rom\n' | ./vm repl.rom` and `printf 'save-rom\n' | ./repl` emit a byte-identical `repl.rom`.
3. **Self-compiling JIT fixed point**: `{ cat elf64.4th; printf '\ncompile-repl\n'; } | ./repl` emits a byte-identical `./repl` binary.

## Architecture

### The 16-Opcode `u4` VM ([vm.c](vm.c))

Instructions are 4-bit `u4` units packed big-endian (MSN first) into 64-bit `u64` words (`16` `u4`s per `u64`). All addresses (`xt`, `ip`, `here`, `get`, `put`) share a single **`u4`-addressed** memory space (`0..2097151` across `131072` `u64`s). The three variable-width opcodes (`lit`, `get`, `put`) take a 4-bit inline width `w` where `0 -> 16` (`1..15` `u4`s, `0` = full `u64`).

| `u4` | Name | Stack Effect | Semantics |
|---|---|---|---|
| `0x0` | `exit` | `( -- )` | Pop return stack into `ip` |
| `0x1` | `lit` | `( -- x )` | Read `w = next_u4` (`0 -> 16`) `u4`s MSB-first, zero-extended |
| `0x2` | `get` | `( addr -- val )` | Load `w = next_u4` (`0 -> 16`) `u4`s MSB-first from `u4` `addr`, zero-extended |
| `0x3` | `put` | `( val addr -- )` | Store low `4*w` bits of `val` MSB-first into `w = next_u4` (`0 -> 16`) `u4`s at `addr` |
| `0x4` | `drop` | `( x -- )` | Discard top of data stack |
| `0x5` | `dup` | `( x -- x x )` | Duplicate top of data stack |
| `0x6` | `swap` | `( a b -- b a )` | Swap top two items |
| `0x7` | `tor` | `( x -- )` | Move top of data stack to return stack |
| `0x8` | `fromr` | `( -- x )` | Move top of return stack to data stack |
| `0x9` | `add` | `( a b -- a+b )` | 64-bit wrapping addition |
| `0xa` | `nand` | `( a b -- ~(a&b) )` | Bitwise NAND |
| `0xb` | `shr` | `( a b -- a>>b )` | Logical shift right by `(b & 63)` |
| `0xc` | `lt` | `( a b -- a<b )` | Unsigned less-than (`-1` true, `0` false) |
| `0xd` | `zbranch` | `( cond target -- )` | Jump to `u4` `target` if `cond == 0` |
| `0xe` | `exec` | `( target -- )` | Push `ip` to return stack, jump to `target` (`0` halts) |
| `0xf` | `sys` | `( ... nr -- ... )` | `1`=getchar, `2`=putchar (any other `nr` faults) |

### Uniform Stream Format & Memory Map

`vm.c` has a single loader: it packs hex `u4`s into `mem[0..]` until the first non-hex delimiter byte (typically `\n`), starts executing at `u4` address `0`, and feeds the rest of the stream (then `stdin` after EOF) to `sys 1`.

- `mem[0..31]` (`0..511`): Bootloader zone (64-`u4` `hexinit` loader at `0..63` during Stage 1, replaced by the binary-read loop in `repl.rom`)
- `mem[32..47]` (`512..767`, page 2): System header page (`512` `entry`, `528` `dp`, `544` `state`, `560` `latest`, `576` `lastc`, `592` `evalv`, `608` `hi`, `624` `this`, `640` `vtop`)
- `mem[48..63]` (`768..1023`, page 3): Stage 1 `gvboot` character lookup table; `hexboot` loads at `1024..1140` and `avxwords` then compiles starting at `1024` (overwriting `hexboot`), using a 64-slot 16-bit hash table at `0xf000..0xf0ff` (`61440..61695`)
- `here + 256` (`pad`): Scratch buffer for `word` (packed `u8` bytes, 2 `u4`s each)

### Bootstrap Tower ([1st.4th](1st.4th))

1. **Stage 1 (`hexinit`, `hexboot`, `gvboot`, and `avxwords`, lines 1–101 of `1st.4th`)**: `hexinit` (line 1, 64-`u4` pure-hex loader) loads `hexboot` (lines 2–3, pure hex) into `1024` and jumps to `1024`. `hexboot` decodes `gvboot` (lines 4–10, hex `0–9a–f` + `g–v` `lit1` nibbles, terminated by `z`) into `gv-origin` (`0`) and jumps to it. `gvboot` sets `dp = 1024` (overwriting `hexboot`) and runs the `avxwords` reader (`0–9a–v` + `w`/`x`/`z` over a 64-slot 16-bit hash table at `0xf000..0xf0ff` indexed by `((h >> 7) & 63)` with `h = h * 66 + c`), which compiles lines 11–101 up to `xsetup ... xrepl` (exporting the real 1-`u64` hash-table dictionary entries `define`, `end`, `immediate`, etc.). Both `hexboot` (lines 1–10) and `gvboot` (lines 4–10) are regenerated byte-for-byte from readable Forth inside [1st.4th](1st.4th).
2. **Stage 2**: Bootstraps plain Forth (`def`/`end`, unified `{ cond | then | else }` / `{ | body }` inline-jump triples, `begin`/`while`/`repeat`/`until`/`again`, 1-`u64` node dictionary entries) and installs `compex`, which automatically inlines `<op> exit` (`op > 3`) as 1 `u4` and `<get|put> <w> exit` as 2 `u4`s.
3. **Stage 3**: Upgrades the system to full 64-bit arithmetic (`shl`, `mul`, `divmod`, `slt`, `xor`), variable-width `writelit`, `0x` hex & `'c` character literals, `s"` strings, `talloc` top-down scratch with `marker` rollback, flexible `u64`-aligned `n`-slot nodes (`node`/`tnode`, `$1`..`$f`), 1-`u64` relative `tri` jumps (`tri!`/`tri@`/`branch`/`jump`), scoped vocabularies (`vocab`), hash-inverting `unhash`/`words`, and the prefix/suffix reader (`eval1`).

### Unified 1-`u64` Node Header & Hash-Only Dictionary

Every `u64`-aligned node and dictionary entry shares a 16-`u4` (64-bit) header layout:

- `u4 0`: `flags` (dictionary: `0` normal, `1` immediate, `2` hidden, `3` inline) or `focus`/state (`node-push`/`node-pop`, `vocab`)
- `u4 1`: inline slot count `n` (`0..15` trailing `u64` payload slots)
- `u4 2..5`: 16-bit `link >> 4` (for `u64`-aligned links; persistent dictionary chains and optional node links)
- `u4 6..15`: 40-bit name `hash` (`(h * 127 + c) & 0xffffffffff`, case-insensitive)

Dictionary entries are `n = 0` nodes immediately followed by their bytecode (`xt = entry + 16`). No name strings are stored in dictionary headers; instead, `unhash` and `words` (`_unhash` in `1st.4th`) recover names by inverting the 40-bit rolling hash via base-127 decoding, known-word extension, and carry search.

## Prefix & Suffix Grammar

In Stage 3, tokens support extensible single-character `prefix` words (by default `'`, `~`, and `$`, moved off the root dictionary into `_eval`'s prefix chain), extensible `suffix` words (by default `@` and `!`, resolved via `sfind`), and trailing numeric suffixes, tracked in 128-bit bitsets inside `_eval`:

```
['|~|$] stem [suffixes | <digits>]
```

- **Prefixes**: `'` pushes/compiles the XT (execution token) of `stem` instead of calling it (a 2-char token `'c` is a character literal pushing ASCII `c`). `~` flips immediacy: compiling an immediate word via `compex`, or executing a normal word immediately even in compile mode.
- **Suffixes**: Any word marked `suffix` (by default `@` for `get` and `!` for `put`) can be chained left-to-right onto the end of a stem when the full token isn't in the dictionary.
- **Numeric suffixes**: Trailing decimal digits (`<stem><digits>`, e.g. `write4`, `patch2`, `align16`, `mov64`, `r8`) push/compile `<digits>` before running/compiling `<stem>`. `getu<bits>` / `putu<bits>` (e.g. `getu4`, `getu16`, `putu40`) dispatch directly to VM `get`/`put` with width `bits >> 2`.

Examples:

| Token | Equivalent | Meaning |
|---|---|---|
| `var!` | `var !` | Store TOS into `var` |
| `'token` | XT of `token` | Push execution token of `token` |
| `~token` | Flip immediacy of `token` | Compile immediate `token` or execute normal `token` at compile time |
| `'pointer!` | `'pointer !` | Push XT of `pointer`, then store TOS into it |
| `pb@!` | `pb @ !` | Dereference `pb`, then store through it |
| `pb@@` | `pb @ @` | Double-dereference `pb` |

## Native x86-64 AOT, FFI & JIT ([elf64.4th](elf64.4th))

Load user programs *before* [elf64.4th](elf64.4th). On load, [elf64.4th](elf64.4th) snapshots `main-here` / `main-latest` / `main-hi` and creates `marker -elf`, so compiled target images exclude [elf64.4th](elf64.4th) and `-elf` can reclaim compiler memory afterward.

### Register Convention
- `r14`: 64-bit data stack pointer (`[r14-8]` is TOS, grows upward)
- `rbx`: VM `mem` base (`mem[0..131071]`)
- `r15`: `BC_MAP` base (32-bit native VA per `u4` address; `context-put` zeros entries on self-modifying writes)
- `rsp`: Native return stack (16-byte aligned across SysV C FFI calls)

In compiled ELF64 binaries, `context-get`/`context-put` use dual addressing: `addr < 0x4000000` (`va`) indexes `u4` offsets from `rbx` (`mem`, extending past `HEAP_U4` into `BC_MAP` and JIT arenas with no bounds check), while `addr >= 0x4000000` dereferences a raw 64-bit native virtual address (ignoring width). The standalone `./repl` also accepts optional source file paths on the command line, reading each in order (with a synthetic `\n` at EOF) before falling back to `stdin`.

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
