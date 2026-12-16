# 1st Glossary

Complete reference for the `1st` Forth language, VM primitives, Stage 3 standard library, [elf64.4th](elf64.4th) compiler/FFI/JIT API, and Stage 1 bootstrap grammar.

Stack effects use `( before -- after )` with top-of-stack (TOS) on the right. `R:` denotes return-stack effects.

---

## 1. VM Opcodes ([vm.c](vm.c))

16 core operations encoded as 4-bit `u4` values (`0x0`–`0xf`) over a unified `u4`-addressed memory space (`0..2097151`). Variable-width ops (`lit`, `get`, `put`) read a 4-bit inline width `w` where `0 -> 16`. `compex` automatically inlines `<op> exit` (`op > 3`) as 1 `u4` and `<get|put> <w> exit` as 2 `u4`s.

| Op | Word | Stack Effect | Description |
|---|---|---|---|
| `0x0` | `exit` | `( -- )` `R:( ret -- )` | Pop return stack into `ip` |
| `0x1` | *(lit)* | `( -- x )` | Push `w = next_u4` (`0 -> 16`) `u4`s MSB-first, zero-extended to 64 bits |
| `0x2` | `get` | `( addr -- val )` | Load `w = next_u4` (`0 -> 16`) `u4`s MSB-first from `u4` `addr`, zero-extended |
| `0x3` | `put` | `( val addr -- )` | Store low `4*w` bits of `val` MSB-first into `w = next_u4` (`0 -> 16`) `u4`s at `addr` |
| `0x4` | `drop` | `( a -- )` | Discard TOS |
| `0x5` | `dup` | `( a -- a a )` | Duplicate TOS |
| `0x6` | `swap` | `( a b -- b a )` | Exchange top two `u64`s |
| `0x7` | `tor` | `( a -- )` `R:( -- a )` | Move TOS to return stack |
| `0x8` | `fromr` | `( -- a )` `R:( a -- )` | Move return stack top to data stack |
| `0x9` | `add` | `( a b -- a+b )` | 64-bit two's-complement addition |
| `0xa` | `nand` | `( a b -- ~(a&b) )` | Bitwise NAND |
| `0xb` | `shr` | `( a b -- a>>b )` | Logical shift right by `(b & 63)` |
| `0xc` | `lt` | `( a b -- flag )` | Unsigned `a < b` (`-1` if true, `0` otherwise) |
| `0xd` | *(zbranch)* | `( cond target -- )` | Set `ip = target` if `cond == 0` |
| `0xe` | `exec` | `( xt -- )` `R:( -- ret )` | Call `u4` address `xt` (`0` halts VM) |
| `0xf` | `sys` | `( ... nr -- ... )` | System call: `1`=getchar, `2`=putchar (any other `nr` faults) |

---

## 2. System & Header Slots ([1st.4th](1st.4th))

Constants returning fixed `u4` addresses in page 2 (`mem[32..47]`, `512..767`, above the `0..511` bootloader zone):

| Word | Stack Effect | Addr | Description |
|---|---|---|---|
| `entry` | `( -- 512 )` | `512` | Entrypoint `u4` address (`repl` XT) |
| `dp` | `( -- 528 )` | `528` | Dictionary pointer slot (next free `u4` address; read via `here`) |
| `state` | `( -- 544 )` | `544` | Compiler state (`0` = interpret, `1` = compile) |
| `latest` | `( -- 560 )` | `560` | `u4` address of newest dictionary entry |
| `lastc` | `( -- 576 )` | `576` | Last character code read by `word` |
| `evalv` | `( -- 592 )` | `592` | XT of active token evaluator (`eval1`) |
| `hi` | `( -- 608 )` | `608` | Top-down transient scratch arena pointer (starts at `heap-end`) |
| `this` | `( -- 624 )` | `624` | Active `u64`-aligned node pointer (`u4 0` = focus, `u4 1` = slot count `n` `0..15`, `u4 2..15` = 56-bit free header) |
| `vtop` | `( -- 640 )` | `640` | Head of active scoped vocabulary stack (`0` = root only) |

---

## 3. Reader Syntax, Literals & Suffixes

Handled by `eval1` (installed in `evalv`) and `number` in Stage 3:

| Syntax | Stack Effect | Description |
|---|---|---|
| `# ...` | `( -- )` | Line comment until `\n` or EOF (immediate word) |
| `123`, `-42` | `( -- n )` | Signed 64-bit decimal literal |
| `0x...`, `-0x...` | `( -- n )` | 64-bit hexadecimal literal (case-insensitive) |
| `'c` | `( -- ascii )` | 2-char character literal (e.g. `'a`, `''`, `'0`, `` '` ``) |
| `'word` | `( -- xt )` | Prefix `'`: quote XT of `word` instead of calling/compiling it |
| `~word` | *(varies)* | Prefix `~`: flip immediacy of `word` (compile an immediate word via `compex`, or execute a normal word immediately even in compile mode) |
| `$1`..`$f` | *(varies)* | Prefix `$`: resolve XT in active `this` node slot `1..n` at parse/compile time and call `compex` (composes with suffixes; faults with `?` if slot is OOB or `0`) |
| `word@` | `( -- val )` | Suffix `@`: run/compile `word` then `get` |
| `word!` | `( val -- )` | Suffix `!`: run/compile `word` then `put` |
| `word@@`, `word@!`, ... | *(varies)* | Any `suffix` word (registered in `suffixes`) chains left-to-right |
| `'word!`, ... | *(varies)* | Prefix `'` composes with suffixes (`'word` then `put` / `get`) |
| `word<digits>` | *(varies)* | Numeric suffix: push/compile `<digits>` then run/compile `word` (e.g. `write4`, `align16`, `mov64`) |
| `getu<bits>`, `putu<bits>` | `( addr -- val )` / `( val addr -- )` | Bit-width `get`/`put` (`bits` multiple of 4 in `4..64`, e.g. `4, 8, 16, 40, 64`; emits/executes opcode `2`/`3` with `(bits >> 2) & 15`) |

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
| `2swap` | `( a b c d -- c d a b )` | Swap top two pairs |

---

## 5. Memory & `u4` Emission

| Word | Stack Effect | Description |
|---|---|---|
| `get` | `( addr -- val )` | Load `u64` (`2 0`) at `u4` address `addr` |
| `put` | `( val addr -- )` | Store `u64` (`3 0`) at `u4` address `addr` |
| `getu4` | `( addr -- v )` | Read 4-bit `u4` (`2 1`) at `u4` address `addr` |
| `putu4` | `( v addr -- )` | Write 4-bit `u4` (`3 1`) at `u4` address `addr` |
| `getu8` | `( addr -- b )` | Read 8-bit `u8` (`2 2`) at `u4` address `addr` |
| `putu8` | `( b addr -- )` | Write 8-bit `u8` (`3 2`) at `u4` address `addr` |
| `writeu4` | `( v -- )` | Write `u4` `v` at `here`, incrementing `here` by `1` |
| `write` | `( val bits -- )` | Write `bits >> 2` `u4`s of `val` at `here`, advancing `here` (e.g. `write8` / `writeu8` via suffix) |
| `here` | `( -- addr )` | Return current dictionary pointer (`dp@`) |
| `u4`, `u8`, `u64`, `page` | `( -- shift )` | Shift constants (`0`, `1`, `4`, `8`) for `1`, `2`, `16`, `256` `u4`s |
| `align` | `( -- )` | Round `dp` up to next 16-`u4` (`u64`) boundary |
| `align-s` | `( shift -- )` | Round `dp` up to next `(1 << shift)`-`u4` boundary |
| `writelit` | `( x -- )` | Write variable-length `lit` instruction for 64-bit `x` |
| `lit` | `( val bits -- )` | Write `lit` instruction of width `bits >> 2` `u4`s (`bits = 0` auto-sizes) |
| `patch24` | `( target addr -- )` | Patch a 24-bit (`6`-`u4`) literal slot (`3 6`) at `addr` with `target` |
| `allot` | `( nu4 -- )` | Advance `dp` by `nu4` `u4`s |
| `alloc` | `( count shift -- addr )` | Align `dp` to `1 << shift`, reserve `count << shift` `u4`s, return base address |
| `heap-end` | `( -- 2097152 )` | Upper bound of VM heap in `u4`s (`HEAP_U4`) |
| `talloc` | `( count shift -- addr )` | Allocate `(1 << shift)`-aligned (`>= u64`) scratch top-down from `hi` (rolled back by `marker`) |
| `var` | `( -- )` (`<name>`) | Allocate 1 `u64` (16 `u4`s) and define a word pushing its `u4` address |
| `const` | `( val -- )` (`<name>`) | Define a word pushing constant `val` |
| `bind` | `( data xt -- )` (`<name>`) | Define `<name>` to push `data` and call `xt` (`create`/`does>`) |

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
| `lt` | `( a b -- flag )` | Unsigned `a < b` |
| `gt` | `( a b -- flag )` | Unsigned `a > b` |
| `le` | `( a b -- flag )` | Unsigned `a <= b` |
| `ge` | `( a b -- flag )` | Unsigned `a >= b` |
| `msb` | `( -- 0x8000... )` | Bit 63 mask (`1 63 shl`) |
| `slt` | `( a b -- flag )` | Signed `a < b` |
| `sgt` | `( a b -- flag )` | Signed `a > b` |
| `sle` | `( a b -- flag )` | Signed `a <= b` |
| `sge` | `( a b -- flag )` | Signed `a >= b` |

---

## 7. Control Flow & Definitions

All words below except `def` are immediate.

| Word | Stack Effect | Description |
|---|---|---|
| `def` | `( -- )` (`<name>`) | Begin compiling a word (hidden until `end`) |
| `end` | `( -- )` | Emit `exit`, unhide word, set `state = 0` |
| `immediate` | `( -- )` | Mark the `latest` word as immediate (`flags = 1`) |
| `recurse` | `( -- )` | Compile a recursive call to the word currently being defined |
| `{` | `( -- ... )` | Open inline-jump triple `{ cond \| then \| else }` / `{ cond \| then }` or anonymous word `{ \| body }` (or `{ body }` in interpret mode) |
| `\|` | `( ... -- ... )` | Triple branch separator: empty first branch `{ \| body }` emits inline quotation; non-empty emits `zbranch` / `else` skip |
| `}` | `( ... -- [xt] )` | Close triple branch (patch target) or anonymous word (emit `exit` and yield `xt`) |
| `begin` | `( -- addr )` | Mark loop start at `here` |
| `until` | `( addr cond -- )` | Branch back to `addr` while `cond == 0` |
| `again` | `( addr -- )` | Unconditional branch back to `addr` |
| `while` | `( addr cond -- addr2 addr )` | Exit loop if `cond == 0` |
| `repeat` | `( addr2 addr -- )` | Branch back to `addr` and patch `while` exit `addr2` |

---

## 8. Compiler, Dictionary, Markers & REPL

Dictionary entries are single `u64`s (16 `u4`s, `u64`-aligned 0-slot nodes: `u4 0`=flags, `u4 1`=`0` node slot count, `u4 2..5`=16-bit `link >> 4`, `u4 6..15`=40-bit `hash`; implicit `xt = entry + 16`; `flags`: `0`=normal, `1`=immediate, `2`=hidden, `3`=inline). Headers store hashes only (no name strings); `unhash` and `words` invert the hash.

| Word | Stack Effect | Description |
|---|---|---|
| `word` | `( -- addr len )` | Read next whitespace-delimited token as `len` packed `u8`s at `here + 256` (`len == 0` on EOF) |
| `hash` | `( addr len -- h )` | Case-insensitive 40-bit hash (`(h * 127 + c) & 0xffffffffff`, `seed = 1`) |
| `reg` | `( flags -- )` (`<name>`) | Read next word, hash it, and register 1-`u64` node dictionary entry (`xt = entry + 16`) |
| `find` | `( addr len -- entry \| 0 )` | Hash token and search from `latest` |
| `d-link` / `d-hash` | `( entry -- val )` | Extract `u64`-aligned `link` or 40-bit `hash` from a 1-`u64` dictionary node |
| `compex` | `( xt -- )` | Execute if `state == 0`, else inline `flags == 3` (`inline`) bodies, 1-`u4` op, 2-`u4` `get`/`put`, or emit call |
| `inline` | `( -- )` | Mark `latest` word as `flags = 3` (immediate; `compex` copies bytecode up to `exit`) |
| `decnum` | `( addr len -- n -1 \| 0 )` | Parse signed 64-bit decimal literal |
| `number` | `( addr len -- n -1 \| 0 )` | Parse `0x` hex literal or delegate decimal parsing to `decnum` |
| `hexval` | `( c -- v )` | Decode ASCII hex digit `c` to `0..15` (case-insensitive), or `16` otherwise |
| `marker` | `( -- )` (`<name>`) | Define `<name>` to restore `here`, `latest`, and `hi` back to before `<name>` |
| `find-in` | `( hash list -- entry \| 0 )` | Search dictionary chain `list` for `hash`, skipping hidden (`flags == 2`) entries |
| `sfind` | `( addr len -- entry \| 0 )` | Scoped lookup across `vtop` vocabularies and `latest` (used by `eval1`) |
| `node` / `tnode` | `( n -- addr )` | Allocate persistent (`alloc`) or transient (`talloc`) `u64`-aligned node with `n` (`1..15`) `u64` payload slots |
| `node-cap` | `( addr -- cap )` | Return cell capacity (`n + 1`) encoded in node header `u4 1` |
| `node-push` / `node-pop` | `( x -- )` / `( -- x )` | Push or pop a slot in `this` using `node-cap` wraparound (`1..cap-1`) |
| `node:` | `( n xt -- )` (`<name>`) | Allocate a persistent `n`-slot node and bind `<name>` to call `xt` with its address |
| `with` | `( addr xt -- )` | Execute `xt` with `this` dynamically bound to `addr`, restoring previous `this` on return |
| `slot` | `( i -- addr )` | Return address of slot `i` in `this` (`this@ + (i << 4)`) |
| `field` / `method` | `( i -- )` (`<name>`) | Define `<name>` to address (`field`) or invoke (`method`) slot `i` of `this` |
| `tri!` / `tri@` | `( a b c addr -- )` / `( addr shift -- target )` | Pack or resolve 3 wrapping 21-bit relative `u4` offsets in a single `u64` |
| `jump` | `( target -- )` | Immediate computed jump / tail-call (`0 swap zbranch`) |
| `branch` | `( cond-xt then-xt else-xt -- )` (`<name>`) | Build a 1-`u64` relative `tri` `if/then/else` node bound to `<name>` |
| `node0` | `( -- )` | Default 15-slot (16-cell) root node (allocated on heap; selects itself into `this`) |
| `vocab` | `( -- )` (`<name>`) | Define an immediate scoped vocabulary backed by a 3-slot node; calling `<name>` toggles open/close (defining in interpret mode, searching in compile mode) |
| `_eval` | `( -- )` | Private vocabulary holding `prefixes`/`suffixes` 128-bit bitsets, `pfx-head`, `bit-has`/`bit-set`, and `eval1` |
| `prefix` | `( -- )` | Move the `latest` 1-char word into `_eval`'s `pfx-head` chain and register its byte in `prefixes` (immediate; not in root dictionary) |
| `suffix` | `( -- )` | Register the `latest` 1-char word's byte in `suffixes` (immediate; resolved via `sfind`) |
| `@` | `( addr -- val )` | Suffix alias for `get` |
| `!` | `( val addr -- )` | Suffix alias for `put` |
| `eval1` | `( addr len -- ok )` | Stage 3 token evaluator installed in `evalv` (handles `sfind`, `suffix`, `prefix`, `number`, and numeric suffixes) |
| `repl` | `( -- )` | Main read-eval loop |

---

## 9. I/O & Debugging

| Word | Stack Effect | Description |
|---|---|---|
| `key` | `( -- c )` | Read byte from stdin (`-1` on EOF) |
| `emit` | `( c -- )` | Write low byte of `c` to stdout |
| `print` | `( n -- )` | Print signed 64-bit integer followed by a space |
| `emithex` | `( val n -- )` | Emit `n` lowercase hex digits of `val` MSB-first |
| `unhash` | `( h -- )` | Invert and print a 40-bit dictionary hash via base-127 decoding, known-word extension, and carry search (or `<hex>` if non-invertible) |
| `words` | `( -- )` | Print all visible words in the dictionary |
| `save-rom` | `( -- )` | Assemble and emit self-loading binary `.rom` (hex bootloader + `\n` + raw bytes from `entry` to `here`) to stdout |
| `hexboot` | `( -- )` | Regenerate lines 1–10 (`hexinit` + `hexboot` + `gvboot`) of [1st.4th](1st.4th) to stdout |
| `gvboot` | `( -- )` | Regenerate lines 4–10 (`gvboot`) of [1st.4th](1st.4th) to stdout |
| `bye` | `( -- )` | Halt VM (`0 exec`) |

---

## 9b. Strings ([1st.4th](1st.4th))

Strings are `( addr len )` spans of packed `u8` bytes (`2` `u4`s per byte). Stored strings (`s"` and `s-save`) are `u64`-aligned, length-prefixed (`u64` at `addr - 16`), NUL-terminated, and zero-padded to a `u64` boundary; `s-eq` and `s-save` process 8 bytes per `u64` before any byte tail.

| Word | Stack Effect | Description |
|---|---|---|
| `s"` | `( -- addr len )` (`..."`) | Parse `"`-terminated string literal (immediate; works in interpret and compile state) |
| `s-save` | `( addr len -- saddr )` | Copy string into heap with length header and NUL terminator, returning byte start |
| `zlen` | `( zaddr -- len )` | Byte length of NUL-terminated string |
| `z>s` | `( zaddr -- addr len )` | Convert NUL-terminated string to `( addr len )` |
| `c>s` | `( caddr -- addr len )` | Convert counted string (pointer to length cell) to `( addr len )` |
| `s>s` | `( saddr -- addr len )` | Recover `( addr len )` from `s-save`/`s"` byte start |
| `s-type` | `( addr len -- )` | Write string bytes to stdout |
| `s-eq` | `( a1 l1 a2 l2 -- flag )` | Compare two strings for byte equality |
| `s-chr` | `( addr len c -- idx \| -1 )` | Find first index of byte `c`, or `-1` |
| `s-drop` | `( addr len n -- addr' len' )` | Drop up to `n` leading bytes |
| `s-take` | `( addr len n -- addr len' )` | Keep at most `n` leading bytes |
| `s-triml` | `( addr len -- addr' len' )` | Strip leading whitespace (`<= 32`) |
| `s-trimr` | `( addr len -- addr len' )` | Strip trailing whitespace (`<= 32`) |
| `s-trim` | `( addr len -- addr' len' )` | Strip leading and trailing whitespace |
| `s-split` | `( addr len c -- raddr rlen laddr llen )` | Split on first `c` into right remainder and left prefix |
| `s-line` | `( addr len -- raddr rlen laddr llen )` | Split on first newline (`10`) |
| `s-word` | `( addr len -- raddr rlen waddr wlen )` | Trim leading whitespace and split next whitespace-delimited word |

---

## 10. `elf64.4th` Compiler, FFI & JIT API

Load user code *before* [elf64.4th](elf64.4th). On load, [elf64.4th](elf64.4th) snapshots `main-here` / `main-latest` / `main-hi` and registers `marker -elf` so compiled images exclude the compiler itself. In compiled binaries, `get`/`put` treat `addr < 0x4000000` (`va`) as `u4` offsets from `rbx` (unbounded, allowing JIT access to `BC_MAP`/JIT arenas past `HEAP_U4`) and `addr >= 0x4000000` as raw 64-bit native pointers (ignoring width). The compiled `./repl` accepts optional CLI source files (`./repl f1.4th ...`), reading each in order before falling back to `stdin`.

| Word | Stack Effect | Description |
|---|---|---|
| `-elf` | `( -- )` | `marker` word that rolls back `elf64.4th` definitions and buffers |
| `compile` | `( -- )` (`<word>`) | Compile main-dictionary `<word>` (and reachable callees) to standalone x86-64 ELF64 on stdout |
| `compile-repl` | `( -- )` | Emit self-compiled standalone x86-64 JIT `./repl` binary on stdout |
| `hook` | `( -- )` (`<main> <emit>`) | Bind main-dictionary stub `<main>` XT to custom native emitter `<emit>` |
| `export` | `( xt -- )` | Register an anonymous quotation or computed XT for AOT compilation and `BC_MAP` export |
| `scall` | `( nr nargs -- )` | Emitter: invoke Linux x86-64 `syscall` with `0..6` runtime stack arguments `( arg... -- ret )` |
| `dyn-begin` | `( -- )` | Begin dynamic ELF64 header (`PT_INTERP` = `/lib64/ld-linux-x86-64.so.2`) |
| `need-lib` | `( addr len -- )` | Add `DT_NEEDED` shared library string |
| `imp-sym` | `( addr len -- )` | Add dynamic symbol import string |
| `dyn-end` | `( -- )` | Finalize `.dynsym`, `.hash`, `.rela.dyn`, `.dynamic`, and GOT slots |
| `got-va` | `( idx -- va )` | Return virtual address of GOT entry `idx` |
| `ccall` | `( got_va nargs -- )` | Emitter: call SysV x86-64 C function via `got_va` with `nargs` runtime stack arguments `( arg... -- ret )` |
| `jit-compile` | `( xt -- native_va )` | Runtime JIT entry (in private `_elf` vocab) called by native stubs when `[r15 + xt*4] == 0` |

---

## 11. Stage 1 Bootstrap (`hexboot`, `gvboot` & `avxwords` in [1st.4th](1st.4th))

Each Stage 1 section is named for its encoding: `hexinit` (line 1: 64-`u4` pure-hex loader at `0..63`), `hexboot` (lines 2–3: hex/`g`–`v` decoder at `1024..1140`), `gvboot` (lines 4–10, hex + `g`–`v` `lit1` stream terminated by `z`, decoded to `gv-origin` `0`), and `avxwords` (lines 11–101, written in the `0–9a–v` + `w`/`x`/`z` language). `gvboot` sets `dp = 1024` (overwriting `hexboot`) and parses alphanumeric tokens only (`{`, `|`, `}`, spaces, and newlines are visual guides) using a 64-slot 16-bit hash table at `0xf000..0xf0ff` (`61440..61695`) indexed by `((h >> 7) & 63)` with `h = h * 66 + c`:

| Form | Action |
|---|---|
| `a`..`v` (outer) | Hash token name to its 16-bit slot, store `dp@`, and enter body mode |
| `0`..`9`, `a`..`f` | Compile raw VM `u4`s `0..15` directly (no primitive dictionary headers) |
| `g`..`v` | Compile raw VM `u4`s `0..15` in body mode (also valid as outer definition names; in `gvboot` lines 4–10, `hexboot` decodes `g`..`v` as 3-`u4` `lit 1 <nibble>` instructions) |
| `w<name>` | Hash `<name>` to its 16-bit slot and compile 16-bit call (`1 4 xxxx e`) |
| `x<name>` | Hash `<name>` to its 16-bit slot and execute immediately (outer or body) |
| `z` | Emit `0` (`exit`) and close the current definition |
