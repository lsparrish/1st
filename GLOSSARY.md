# 1st Glossary

Complete reference for the `1st` Forth language, VM primitives, Stage 3 standard library, [elf64.4th](elf64.4th) compiler/FFI/JIT API, and Stage 1 bootstrap grammar.

Stack effects use `( before -- after )` with top-of-stack (TOS) on the right. `R:` denotes return-stack effects.

---

## 1. VM Opcodes ([vm.c](vm.c))

16 core operations encoded as 4-bit nibbles (`0x0`–`0xf`). Single-op words (`<op> exit`, `op > 2`) are automatically inlined as 1 nibble by `compex`.

| Op | Word | Stack Effect | Description |
|---|---|---|---|
| `0x0` | `exit` | `( -- )` `R:( ret -- )` | Pop return stack into `ip` |
| `0x1` | *(lit)* | `( -- x )` | Push `(next_nib + 1)` nibbles, sign-extended to 64 bits |
| `0x2` | *(zbranch)* | `( cond target -- )` | Set `ip = target` if `cond == 0` |
| `0x3` | `exec` | `( xt -- )` `R:( -- ret )` | Call nibble address `xt` (`0` halts VM) |
| `0x4` | `dup` | `( a -- a a )` | Duplicate TOS |
| `0x5` | `drop` | `( a -- )` | Discard TOS |
| `0x6` | `swap` | `( a b -- b a )` | Exchange top two cells |
| `0x7` | `tor` | `( a -- )` `R:( -- a )` | Move TOS to return stack |
| `0x8` | `fromr` | `( -- a )` `R:( a -- )` | Move return stack top to data stack |
| `0x9` | `get` | `( cell -- val )` | Load `mem[cell]` |
| `0xa` | `put` | `( val cell -- )` | Store `mem[cell] = val` |
| `0xb` | `add` | `( a b -- a+b )` | 64-bit two's-complement addition |
| `0xc` | `nand` | `( a b -- ~(a&b) )` | Bitwise NAND |
| `0xd` | `shr` | `( a b -- a>>b )` | Logical shift right by `(b & 63)` |
| `0xe` | `lt` | `( a b -- flag )` | Signed `a < b` (`-1` if true, `0` otherwise) |
| `0xf` | `sys` | `( ... nr -- ... )` | System call: `0`=halt, `1`=getchar, `2`=putchar, `3`=depth |

---

## 2. System & Header Slots ([1st.4th](1st.4th))

Constants returning fixed cell addresses in `mem[1..7]`:

| Word | Stack Effect | Cell | Description |
|---|---|---|---|
| `entry` | `( -- 1 )` | `1` | Initial entrypoint nibble address (`128`) |
| `here` | `( -- 2 )` | `2` | Next free nibble address |
| `state` | `( -- 3 )` | `3` | Compiler state (`0` = interpret, `1` = compile) |
| `latest` | `( -- 4 )` | `4` | Cell address of newest dictionary entry |
| `lastc` | `( -- 5 )` | `5` | Last character code read by `word` |
| `target` | `( -- 6 )` | `6` | Cell address of active `arena` descriptor |
| `evalv` | `( -- 7 )` | `7` | XT of active token evaluator (`eval2`) |

---

## 3. Reader Syntax, Literals & Affixes

Handled by `eval2` and `number` in Stage 3:

| Syntax | Stack Effect | Description |
|---|---|---|
| `# ...` | `( -- )` | Line comment until `\n` or EOF (immediate word) |
| `123`, `-42` | `( -- n )` | Signed 64-bit decimal literal |
| `0x...`, `-0x...` | `( -- n )` | 64-bit hexadecimal literal (case-insensitive) |
| `'c` | `( -- ascii )` | 2-char character literal (e.g. `'a`, `''`, `'0`, `` '` ``) |
| `'word` | `( -- xt )` | Prefix `'`: quote XT of `word` instead of calling/compiling it |
| `.word` | *(varies)* | Prefix `.`: resolve/define `word` in the active `target` arena |
| `'.word` / `.'word` | `( -- xt )` | Combined prefixes: XT of `word` in the `target` arena |
| `word@` | `( -- val )` | Suffix `@`: run/compile `word` then `get` |
| `word!` | `( val -- )` | Suffix `!`: run/compile `word` then `put` |
| `word@@`, `word@!`, ... | *(varies)* | Chained suffixes execute left-to-right (up to 31 suffixes) |
| `'word!`, `'.word@`, ... | *(varies)* | Prefixes compose with suffixes (`'word` then `put` / `get`) |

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
| `depth` | `( -- n )` | Current data stack depth before `depth` pushed |

---

## 5. Memory & Nibble Emission

| Word | Stack Effect | Description |
|---|---|---|
| `get` | `( cell -- val )` | Load 64-bit cell `mem[cell]` |
| `put` | `( val cell -- )` | Store 64-bit cell `mem[cell] = val` |
| `getn` | `( nib -- n )` | Read 4-bit nibble at nibble address `nib` |
| `putn` | `( n nib -- )` | Write 4-bit nibble at nibble address `nib` |
| `emitn` | `( n -- )` | Emit nibble `n` at `here`, incrementing `here` by `1` |
| `align` | `( -- )` | Round `here` up to next 16-nibble cell boundary |
| `emitc` | `( x -- )` | Align `here`, store 64-bit cell `x`, advance `here` by `16` |
| `emitlit` | `( x -- )` | Emit variable-length `lit` instruction for 64-bit `x` |
| `patch6` | `( target addr -- )` | Patch a 6-nibble (`24`-bit) literal slot at `addr` with `target` |
| `allot` | `( ncells -- cell_addr )` | Align `here` and reserve `ncells` 64-bit cells |
| `var` | `( -- )` (`<name>`) | Allocate 1 cell and define a word pushing its cell address |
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

## 8. Compiler, Dictionary, Arenas & REPL

Dictionary entries occupy 4 cells: `[link, hash, xt, flags]` (`flags`: `0`=normal, `1`=immediate, `2`=hidden).

| Word | Stack Effect | Description |
|---|---|---|
| `word` | `( -- addr len )` | Read next whitespace-delimited token into `pad` (`len == 0` on EOF) |
| `hash` | `( addr len -- h )` | Case-insensitive DJB2 hash (`seed = 5381`) |
| `mkentry` | `( xt link flags hash -- )` | Emit 4-cell dictionary entry and update `latest` |
| `findin` | `( hash dict -- entry \| 0 )` | Search dictionary chain starting at `dict`, skipping `flags == 2` |
| `find` | `( addr len -- entry \| 0 )` | Hash token and search from `latest` |
| `find2` | `( addr len -- entry \| 0 )` | Search main dictionary, then `target` dictionary if `.` prefix set |
| `compex` | `( xt -- )` | Execute if `state == 0`, else inline 1-nibble op or emit call |
| `number` | `( addr len -- n -1 \| 0 )` | Parse decimal or `0x` hex literal |
| `digit` | `( c -- d \| -1 )` | Convert ASCII digit `'0'..'9'`, `'a'..'f'`, `'A'..'F'` |
| `affix` | `( addr len -- addr' len' )` | Strip `'` / `.` prefixes into `xtf`/`tgtf` and `@`/`!` suffixes into `sfx` |
| `xt` | `( -- xt )` (`<name>`) | Read next word and return its XT |
| `eval2` | `( addr len -- )` | Stage 3 token evaluator stored in `evalv` |
| `repl` | `( -- )` | Main read-eval loop |
| `arena` | `( cell -- )` | Initialize a target arena descriptor at `cell` (`here = (cell+2)*16`, `latest = 0`) and set `target` |
| `swaplat` | `( -- )` | Swap `latest` with `target`'s `latest` |
| `swaphere` | `( -- )` | Swap `here` with `target`'s `here` |

---

## 9. I/O & Debugging

| Word | Stack Effect | Description |
|---|---|---|
| `key` | `( -- c )` | Read byte from stdin (`-1` on EOF) |
| `emit` | `( c -- )` | Write low byte of `c` to stdout and flush |
| `print` | `( n -- )` | Print signed 64-bit integer followed by a space |
| `stack` | `( -- )` | Non-destructively print `<depth > elem0 elem1 ...` |
| `bye` | `( -- )` | Halt VM (`0 sys`) |

---

## 10. `elf64.4th` Compiler, FFI & JIT API

[elf64.4th](elf64.4th) installs into a `4096 arena`; call its words with the `.` target prefix:

| Word | Stack Effect | Description |
|---|---|---|
| `.compile` | `( -- )` (`<word>`) | Compile main-dictionary `<word>` (and reachable callees) to standalone x86-64 ELF64 on stdout |
| `.compile-repl` | `( -- )` | Emit self-compiled standalone x86-64 JIT `./repl` binary on stdout |
| `.hook` | `( -- )` (`<main> <emit>`) | Bind main-dictionary stub `<main>` XT to custom native emitter `<emit>` in target arena |
| `.scall` | `( arg... nr nargs -- ret )` | Emitter: invoke Linux x86-64 `syscall` with `0..6` stack arguments |
| `.dyn-begin` | `( -- )` | Begin dynamic ELF64 header (`PT_INTERP` = `/lib64/ld-linux-x86-64.so.2`) |
| `.need-lib` | `( -- )` (`<lib>\``) | Add `DT_NEEDED` shared library terminated by backtick `` ` `` |
| `.imp-sym` | `( -- )` (`<sym>\``) | Add dynamic symbol import terminated by backtick `` ` `` |
| `.dyn-end` | `( -- )` | Finalize `.dynsym`, `.hash`, `.rela.dyn`, `.dynamic`, and GOT slots |
| `.got-va` | `( idx -- va )` | Return virtual address of GOT entry `idx` |
| `.ccall` | `( arg... got_va nargs -- ret )` | Emitter: call SysV x86-64 C function via `got_va` with `nargs` stack arguments |
| `.jit-compile` | `( xt -- native_va )` | Runtime JIT entry called by native stubs when `[r15 + xt*4] == 0` |
| `.jit-putn` | `( nib addr -- )` | Native `putn` implementation that also zeros `BC_MAP[addr]` on write |

---

## 11. Stage 1 Bootstrap Grammar ([stage1.4th](stage1.4th))

Used internally on line 1 of [1st.4th](1st.4th) (509 nibbles, `org = 128`). Symbols resolve via `0x8000 + (hash & 0xfff)` or via the 64-bit `optable` MPH for the 16 primitives:

| Token Form | Action |
|---|---|
| `name=` | Define `name` at current `here` |
| `123 name@` | Bind constant `name = 123` |
| `name,` / `123,` | Emit primitive nibble or raw nibble |
| `123'` | Emit 6-nibble literal |
| `name:` | Emit call to `name` (`litref` + `exec`) |
| `name!` | Execute `name` immediately (`tor exit`) |
