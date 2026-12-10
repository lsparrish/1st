# 1st Glossary

Complete reference for the `1st` Forth language, VM primitives, Stage 3 standard library, [elf64.4th](elf64.4th) compiler/FFI/JIT API, and Stage 1 bootstrap grammar.

Stack effects use `( before -- after )` with top-of-stack (TOS) on the right. `R:` denotes return-stack effects.

---

## 1. VM Opcodes ([vm.c](vm.c))

16 core operations encoded as 4-bit nibbles (`0x0`–`0xf`) over a unified nibble-addressed memory space (`0..2097151`). Variable-width ops (`lit`, `get`, `put`) read a 4-bit inline width nibble `w` where `0 -> 16`. `compex` automatically inlines `<op> exit` (`op > 2`) as 1 nibble and `<get|put> <w> exit` as 2 nibbles.

| Op | Word | Stack Effect | Description |
|---|---|---|---|
| `0x0` | `exit` | `( -- )` `R:( ret -- )` | Pop return stack into `ip` |
| `0x1` | *(lit)* | `( -- x )` | Push `w = next_nib` (`0 -> 16`) nibbles MSB-first, sign-extended to 64 bits |
| `0x2` | *(zbranch)* | `( cond target -- )` | Set `ip = target` if `cond == 0` |
| `0x3` | `exec` | `( xt -- )` `R:( -- ret )` | Call nibble address `xt` (`0` halts VM) |
| `0x4` | `dup` | `( a -- a a )` | Duplicate TOS |
| `0x5` | `drop` | `( a -- )` | Discard TOS |
| `0x6` | `swap` | `( a b -- b a )` | Exchange top two cells |
| `0x7` | `tor` | `( a -- )` `R:( -- a )` | Move TOS to return stack |
| `0x8` | `fromr` | `( -- a )` `R:( a -- )` | Move return stack top to data stack |
| `0x9` | `get` | `( addr -- val )` | Load `w = next_nib` (`0 -> 16`) nibbles MSB-first from nibble `addr`, zero-extended |
| `0xa` | `put` | `( val addr -- )` | Store low `4*w` bits of `val` MSB-first into `w = next_nib` (`0 -> 16`) nibbles at `addr` |
| `0xb` | `add` | `( a b -- a+b )` | 64-bit two's-complement addition |
| `0xc` | `nand` | `( a b -- ~(a&b) )` | Bitwise NAND |
| `0xd` | `shr` | `( a b -- a>>b )` | Logical shift right by `(b & 63)` |
| `0xe` | `lt` | `( a b -- flag )` | Signed `a < b` (`-1` if true, `0` otherwise) |
| `0xf` | `sys` | `( ... nr -- ... )` | System call: `1`=getchar, `2`=putchar (any other `nr` faults) |

---

## 2. System & Header Slots ([1st.4th](1st.4th))

Constants returning fixed nibble addresses in `mem[1..6]`:

| Word | Stack Effect | Addr | Description |
|---|---|---|---|
| `entry` | `( -- 16 )` | `16` | Initial entrypoint nibble address (`128`) |
| `here` | `( -- 32 )` | `32` | Next free nibble address |
| `state` | `( -- 48 )` | `48` | Compiler state (`0` = interpret, `1` = compile) |
| `latest` | `( -- 64 )` | `64` | Nibble address of newest dictionary entry |
| `lastc` | `( -- 80 )` | `80` | Last character code read by `word` |
| `evalv` | `( -- 96 )` | `96` | XT of active token evaluator (`eval2`) |

---

## 3. Reader Syntax, Literals & Suffixes

Handled by `eval2`, `eval1`, and `number` in Stage 3:

| Syntax | Stack Effect | Description |
|---|---|---|
| `# ...` | `( -- )` | Line comment until `\n` or EOF (immediate word) |
| `123`, `-42` | `( -- n )` | Signed 64-bit decimal literal |
| `0x...`, `-0x...` | `( -- n )` | 64-bit hexadecimal literal (case-insensitive) |
| `'c` | `( -- ascii )` | 2-char character literal (e.g. `'a`, `''`, `'0`, `` '` ``) |
| `'word` | `( -- xt )` | Prefix `'`: quote XT of `word` instead of calling/compiling it |
| `word@` | `( -- val )` | Suffix `@`: run/compile `word` then `get` |
| `word!` | `( val -- )` | Suffix `!`: run/compile `word` then `put` |
| `word@@`, `word@!`, ... | *(varies)* | Any `suffix` word (`flags = 3`) chains left-to-right |
| `'word!`, ... | *(varies)* | Prefix `'` composes with suffixes (`'word` then `put` / `get`) |

---

## 4. Stack & Return Stack

| Word | Stack Effect | Description |
|---|---|---|
| `dup` | `( a -- a a )` | Duplicate TOS |
| `drop` | `( a -- )` | Drop TOS |
| `swap` | `( a b -- b a )` | Swap top two items |
| `over` | `( a b -- a b a )` | Copy second item to TOS |
| `rot` | `( a b c -- b c a )` | Rotate third item to TOS |
| `tor` | `( a -- )` `R:( -- a )` | Push TOS to return stack |
| `fromr` | `( -- a )` `R:( a -- )` | Pop return stack to data stack |
| `rget` | `( -- a )` `R:( a -- a )` | Copy top of return stack without popping |

---

## 5. Memory & Nibble Emission

| Word | Stack Effect | Description |
|---|---|---|
| `get` | `( addr -- val )` | Load 64-bit cell (`9 0`) at nibble address `addr` |
| `put` | `( val addr -- )` | Store 64-bit cell (`a 0`) at nibble address `addr` |
| `getn` | `( nib -- n )` | Read 4-bit nibble (`9 1`) at nibble address `nib` |
| `putn` | `( n nib -- )` | Write 4-bit nibble (`a 1`) at nibble address `nib` |
| `getb` | `( addr -- b )` | Read 8-bit byte (`9 2`) at nibble address `addr` |
| `putb` | `( b addr -- )` | Write 8-bit byte (`a 2`) at nibble address `addr` |
| `emitn` | `( n -- )` | Emit nibble `n` at `here`, incrementing `here` by `1` |
| `align` | `( -- )` | Round `here` up to next 16-nibble cell boundary |
| `emitlit` | `( x -- )` | Emit variable-length `lit` instruction for 64-bit `x` |
| `patch6` | `( target addr -- )` | Patch a 6-nibble (`24`-bit) literal slot (`a 6`) at `addr` with `target` |
| `allot` | `( nnib -- addr )` | Align `here` and reserve `nnib` nibbles |
| `var` | `( -- )` (`<name>`) | Allocate 16 nibbles (1 cell) and define a word pushing its nibble address |
| `const` | `( val -- )` (`<name>`) | Define a word pushing constant `val` |

---

## 6. Arithmetic, Logic & Comparison

Booleans use `-1` (all bits set) for true and `0` for false.

| Word | Stack Effect | Description |
|---|---|---|
| `add` | `( a b -- a+b )` | 64-bit addition |
| `sub` | `( a b -- a-b )` | 64-bit subtraction |
| `neg` | `( a -- -a )` | Two's-complement negation |
| `mul` | `( a b -- a*b )` | 64-bit wrapping multiplication |
| `udivmod` | `( u1 u2 -- rem quot )` | Unsigned 64-bit division with remainder (faults on `0`) |
| `divmod` | `( a b -- rem quot )` | Signed truncated division with remainder |
| `div` | `( a b -- quot )` | Signed quotient |
| `mod` | `( a b -- rem )` | Signed remainder |
| `not` | `( a -- ~a )` | Bitwise complement |
| `and` | `( a b -- a&b )` | Bitwise AND |
| `or` | `( a b -- a|b )` | Bitwise OR |
| `xor` | `( a b -- a^b )` | Bitwise XOR |
| `shl` | `( a b -- a<<b )` | Logical shift left by `(b & 63)` |
| `shr` | `( a b -- a>>b )` | Logical shift right by `(b & 63)` |
| `eq` | `( a b -- flag )` | Equality (`a == b`) |
| `zeq` | `( a -- flag )` | Zero equality (`a == 0`) |
| `lt` | `( a b -- flag )` | Signed `a < b` |
| `gt` | `( a b -- flag )` | Signed `a > b` |
| `le` | `( a b -- flag )` | Signed `a <= b` |
| `ge` | `( a b -- flag )` | Signed `a >= b` |
| `ult` | `( a b -- flag )` | Unsigned `a < b` |

---

## 7. Control Flow & Definitions

All control-flow words are immediate.

| Word | Stack Effect | Description |
|---|---|---|
| `def` | `( -- )` (`<name>`) | Begin compiling a word (hidden until `end`) |
| `end` | `( -- )` | Emit `exit`, unhide word, set `state = 0` |
| `immediate` | `( -- )` | Mark the `latest` word as immediate (`flags = 1`) |
| `recurse` | `( -- )` | Compile a recursive call to the word currently being defined |
| `if` | `( cond -- )` | Compile conditional branch; push patch address |
| `else` | `( addr1 -- addr2 )` | Compile unconditional skip and patch `if` |
| `then` | `( addr -- )` | Patch `if` or `else` target to `here` |
| `begin` | `( -- addr )` | Mark loop start at `here` |
| `until` | `( addr cond -- )` | Branch back to `addr` while `cond == 0` |
| `again` | `( addr -- )` | Unconditional branch back to `addr` |
| `while` | `( addr cond -- addr2 addr )` | Exit loop if `cond == 0` |
| `repeat` | `( addr2 addr -- )` | Branch back to `addr` and patch `while` exit `addr2` |

---

## 8. Compiler, Dictionary, Markers & REPL

Dictionary entries occupy 4 cells (64 nibbles: `+0` link, `+16` hash, `+32` xt, `+48` flags; `flags`: `0`=normal, `1`=immediate, `2`=hidden, `3`=suffix).

| Word | Stack Effect | Description |
|---|---|---|
| `word` | `( -- addr len )` | Read next whitespace-delimited token as `len` packed bytes at `pad` (`2048000`, `len == 0` on EOF) |
| `hash` | `( addr len -- h )` | Case-insensitive DJB2 hash (`seed = 5381`) |
| `reg` | `( xt flags -- )` (`<name>`) | Read next word, hash it, and register 4-cell dictionary entry |
| `find` | `( addr len -- entry \| 0 )` | Hash token and search from `latest` |
| `compex` | `( xt -- )` | Execute if `state == 0`, else inline 1-nibble op, 2-nibble `get`/`put`, or emit call |
| `decnum` | `( addr len -- n -1 \| 0 )` | Parse signed 64-bit decimal literal |
| `number` | `( addr len -- n -1 \| 0 )` | Parse `0x` hex literal or delegate decimal parsing to `decnum` |
| `digit` | `( c -- d \| -1 )` | Convert ASCII digit `'0'..'9'`, `'a'..'f'`, `'A'..'F'` |
| `marker` | `( -- )` (`<name>`) | Define `<name>` to restore `here` and `latest` back to before `<name>` |
| `suffix` | `( -- )` | Mark the `latest` word as a trailing suffix (`flags = 3`, immediate) |
| `@` | `( addr -- val )` | Suffix alias for `get` (`flags = 3`) |
| `!` | `( val addr -- )` | Suffix alias for `put` (`flags = 3`) |
| `eval1` | `( addr len -- ok )` | Recursive token evaluator for `find`, `suffix`, `'word`, and `number` |
| `eval2` | `( addr len -- )` | Stage 3 token evaluator stored in `evalv` (handles `'c` then calls `eval1`) |
| `repl` | `( -- )` | Main read-eval loop |

---

## 9. I/O & Debugging

| Word | Stack Effect | Description |
|---|---|---|
| `key` | `( -- c )` | Read byte from stdin (`-1` on EOF) |
| `emit` | `( c -- )` | Write low byte of `c` to stdout |
| `print` | `( n -- )` | Print signed 64-bit integer followed by a space |
| `bye` | `( -- )` | Halt VM (`0 exec`) |

---

## 10. `elf64.4th` Compiler, FFI & JIT API

Load user code *before* [elf64.4th](elf64.4th). On load, [elf64.4th](elf64.4th) snapshots `main_here` / `main_lat` and registers `marker -elf` so compiled images exclude the compiler itself.

| Word | Stack Effect | Description |
|---|---|---|
| `-elf` | `( -- )` | `marker` word that rolls back `elf64.4th` definitions and buffers |
| `compile` | `( -- )` (`<word>`) | Compile main-dictionary `<word>` (and reachable callees) to standalone x86-64 ELF64 on stdout |
| `compile-repl` | `( -- )` | Emit self-compiled standalone x86-64 JIT `./repl` binary on stdout |
| `hook` | `( -- )` (`<main> <emit>`) | Bind main-dictionary stub `<main>` XT to custom native emitter `<emit>` |
| `scall` | `( arg... nr nargs -- ret )` | Emitter: invoke Linux x86-64 `syscall` with `0..6` stack arguments |
| `dyn-begin` | `( -- )` | Begin dynamic ELF64 header (`PT_INTERP` = `/lib64/ld-linux-x86-64.so.2`) |
| `need-lib` | `( -- )` (`<lib>\``) | Add `DT_NEEDED` shared library terminated by backtick `` ` `` |
| `imp-sym` | `( -- )` (`<sym>\``) | Add dynamic symbol import terminated by backtick `` ` `` |
| `dyn-end` | `( -- )` | Finalize `.dynsym`, `.hash`, `.rela.dyn`, `.dynamic`, and GOT slots |
| `got-va` | `( idx -- va )` | Return virtual address of GOT entry `idx` |
| `ccall` | `( arg... got_va nargs -- ret )` | Emitter: call SysV x86-64 C function via `got_va` with `nargs` stack arguments |
| `jit-compile` | `( xt -- native_va )` | Runtime JIT entry called by native stubs when `[r15 + xt*4] == 0` |

---

## 11. Stage 1 Bootstrap Grammar ([stage1.4th](stage1.4th))

Used internally on line 1 of [1st.4th](1st.4th) (451 nibbles, `origin = 128`). Stage 2's 16 bootstrap symbols resolve via a 16-cell MPH `symbol-table` (`h & 15`) allocated at initial `here`; the 16 VM primitives resolve via the 64-bit `opcode-table` MPH (`h & 15`); and prefixes dispatch via a 14-nibble prefix table (`c & 7`):

| Token Form | Action |
|---|---|
| `# ...` | Line comment until `\n` or EOF |
| `=name` | Define `name` at current `here` |
| `123 @name` | Bind constant `name = 123` |
| `,name` / `,123` | Emit primitive nibble or raw nibble |
| `'123` / `'name` | Emit 6-nibble literal |
| `:name` | Emit call to `name` (`lit` + `exec`) |
| `!name` | Execute `name` immediately (`tor exit`) |
