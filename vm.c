/* vm.c - 28-op Forth bytecode VM with 256-entry direct dispatch, latching hex loader,
 *        and direct x86-64 Linux ELF64 emitter (ISO C11)
 *   cc -O2 -Wall -Wextra -Wpedantic -Werror -std=c11 vm.c -o vm
 * Usage:
 *   ./vm -o repl.rom < 1st.4th      (hex bootstrap -> portable .rom)
 *   ./vm -o repl.rom -e repl < 1st.4th  (also emit ~4 KB standalone Linux x86-64 ELF)
 *   ./vm repl.rom                   (run a binary .rom)
 */
#include <limits.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>

#define HEAP  (512 * 1024)
#define STACK 1024
#define MAGIC 0x48545246u

typedef int32_t  cell;
typedef uint32_t ucell;
typedef struct { cell ds[STACK + 1], rs[STACK]; int err; } VM;
typedef void (*Op)(VM *v, ucell ip, cell top, int sp, int rp, uint8_t op);

static uint8_t mem[HEAP + 1];
static Op jt[256];

static ucell rd32(ucell a) { ucell v; memcpy(&v, mem + a, 4); return v; }
static int is_hex(uint64_t mask, int c) { unsigned d = (unsigned)(c - '0'); return d < 64 && ((mask >> d) & 1); }
static int hexval(int c) { return c <= '9' ? c - '0' : c - 'a' + 10; }
static void fail(VM *v, const char *m) { v->err = 1; fprintf(stderr, "vm: %s\n", m); }

#define FAIL(m)  do { fail(v, m); return; } while (0)
#define NEED(n)  do { if (sp < (n)) FAIL("ds underflow"); } while (0)
#define PUSH(x)  do { if (sp >= STACK) FAIL("ds overflow"); v->ds[sp++] = top; top = (x); } while (0)
#define POP(dst) do { NEED(1); (dst) = top; top = v->ds[--sp]; } while (0)
#define NEXT()   do { uint8_t n = mem[ip]; jt[n](v, ip + 1, top, sp, rp, n); return; } while (0)
#define JUMP(t)  do { ip = (t); if (!ip) return; if (ip >= HEAP) FAIL("ip OOB"); NEXT(); } while (0)
#define OP(name) static void op_##name(VM *v, ucell ip, cell top, int sp, int rp, uint8_t op)

OP(bad)     { (void)top; (void)sp; (void)rp; (void)op; FAIL(ip > HEAP ? "ip OOB" : "bad opcode"); }
OP(push)    { PUSH((cell)(op - 32)); NEXT(); }
OP(call)    { (void)op; if (ip > HEAP - 4) FAIL("rd32 OOB");
              if (rp >= STACK) FAIL("rs overflow");
              ucell t = rd32(ip); v->rs[rp++] = (cell)(ip + 4); JUMP(t); }
OP(exit)    { (void)op; if (rp <= 0) FAIL("rs underflow"); JUMP((ucell)v->rs[--rp]); }
OP(lit)     { (void)op; if (ip > HEAP - 4) FAIL("rd32 OOB"); { cell x = (cell)rd32(ip); ip += 4; PUSH(x); } NEXT(); }
OP(branch)  { (void)op; if (ip > HEAP - 4) FAIL("rd32 OOB"); JUMP(rd32(ip)); }
OP(zbranch) { (void)op; if (ip > HEAP - 4) FAIL("rd32 OOB"); { ucell t = rd32(ip); ip += 4; cell c; POP(c); if (!c) JUMP(t); } NEXT(); }
OP(exec)    { (void)op; cell x; POP(x);
              if ((ucell)x < 256 && (x & 0x7f) < 28) { jt[x](v, ip, top, sp, rp, (uint8_t)x); return; }
              if ((ucell)x >= HEAP) FAIL("exec OOB");
              if (rp >= STACK) FAIL("rs overflow");
              v->rs[rp++] = (cell)ip; JUMP((ucell)x); }
OP(bye)     { (void)v; (void)ip; (void)top; (void)sp; (void)rp; (void)op; }
OP(dup)     { (void)op; NEED(1); PUSH(top); NEXT(); }
OP(drop)    { (void)op; NEED(1); top = v->ds[--sp]; NEXT(); }
OP(swap)    { (void)op; NEED(2); { cell t = top; top = v->ds[sp - 1]; v->ds[sp - 1] = t; } NEXT(); }
OP(over)    { (void)op; NEED(2); { cell x = v->ds[sp - 1]; PUSH(x); } NEXT(); }
OP(tor)     { (void)op; if (rp >= STACK) FAIL("rs overflow"); { cell x; POP(x); v->rs[rp++] = x; } NEXT(); }
OP(fromr)   { (void)op; if (rp <= 0) FAIL("rs underflow"); PUSH(v->rs[--rp]); NEXT(); }
OP(get)     { NEED(1); ucell a = (ucell)top;
              if (op & 0x80) { if (a >= HEAP) FAIL("get1 OOB"); top = mem[a]; }
              else           { if (a > HEAP - 4) FAIL("get4 OOB"); top = (cell)rd32(a); } NEXT(); }
OP(put)     { NEED(2); ucell a = (ucell)top; cell x = v->ds[--sp]; top = v->ds[--sp];
              if (op & 0x80) { if (a >= HEAP) FAIL("put1 OOB"); mem[a] = (uint8_t)x; }
              else           { if (a > HEAP - 4) FAIL("put4 OOB"); memcpy(mem + a, &x, 4); } NEXT(); }
OP(add)     { (void)op; NEED(2); top = (cell)((ucell)v->ds[--sp] + (ucell)top); NEXT(); }
OP(sub)     { (void)op; NEED(2); top = (cell)((ucell)v->ds[--sp] - (ucell)top); NEXT(); }
OP(mul)     { (void)op; NEED(2); top = (cell)((ucell)v->ds[--sp] * (ucell)top); NEXT(); }
OP(divmod)  { (void)op; NEED(2); { cell a = v->ds[sp - 1], b = top;
              if (!b || (a == INT32_MIN && b == -1)) FAIL("div error");
              v->ds[sp - 1] = a % b; top = a / b; } NEXT(); }
OP(and)     { (void)op; NEED(2); top = v->ds[--sp] & top; NEXT(); }
OP(or)      { (void)op; NEED(2); top = v->ds[--sp] | top; NEXT(); }
OP(xor)     { (void)op; NEED(2); top = v->ds[--sp] ^ top; NEXT(); }
OP(shl)     { (void)op; NEED(2); top = (cell)((ucell)v->ds[--sp] << (top & 31)); NEXT(); }
OP(shr)     { (void)op; NEED(2); top = (cell)((ucell)v->ds[--sp] >> (top & 31)); NEXT(); }
OP(eq)      { (void)op; NEED(2); top = -(cell)(v->ds[--sp] == top); NEXT(); }
OP(lt)      { (void)op; NEED(2); top = -(cell)(v->ds[--sp] < top); NEXT(); }
OP(key)     { (void)op; PUSH(getchar()); NEXT(); }
OP(emit)    { (void)op; cell c; POP(c); putchar(c); fflush(stdout); NEXT(); }
OP(depth)   { (void)op; cell d = sp; PUSH(d); NEXT(); }

static void init_jt(void) {
    static const Op core[29] = {
        [ 0] = op_exit,   [ 1] = op_lit,    [ 2] = op_branch, [ 3] = op_zbranch,
        [ 4] = op_exec,   [ 5] = op_bye,
        [ 6] = op_dup,    [ 7] = op_drop,   [ 8] = op_swap,   [ 9] = op_over,
        [10] = op_tor,    [11] = op_fromr,
        [12] = op_get,    [13] = op_put,
        [14] = op_add,    [15] = op_sub,    [16] = op_mul,    [17] = op_divmod,
        [18] = op_and,    [19] = op_or,     [20] = op_xor,    [21] = op_shl,
        [22] = op_shr,    [23] = op_eq,     [24] = op_lt,
        [25] = op_key,    [26] = op_emit,   [27] = op_depth,
        [28] = op_call,
    };
    for (int i = 0; i < 256; i++) jt[i] = op_bad;
    for (int i = 0; i < 28; i++)  jt[i] = jt[i | 128] = core[i];
    jt[28] = core[28];
    for (int i = 32; i < 128; i++) jt[i] = op_push;
}

static int run(ucell entry) {
    VM v; v.err = 0; v.rs[0] = 0; mem[HEAP] = 0xff;
    if (entry >= HEAP) { fprintf(stderr, "vm: ip OOB\n"); return 1; }
    uint8_t op = mem[entry];
    jt[op](&v, entry + 1, 0, 0, 1, op);
    return v.err;
}

static ucell load_stream(FILE *f) {
    uint64_t hex_mask = 0x007e0000000003ffULL;
    int c = fgetc(f);
    if (c == EOF) return 0;
    if (!is_hex(hex_mask, c)) {
        hex_mask = 0; mem[0] = (uint8_t)c;
        size_t n = 1 + fread(mem + 1, 1, HEAP - 1, f);
        return (n >= 8 && rd32(0) == MAGIC) ? rd32(4) : 0;
    }
    ucell p = 32, magic = MAGIC, ep = 32;
    while (hex_mask && c != EOF) {
        int b = fgetc(f);
        if (is_hex(hex_mask, b)) {
            if (p >= HEAP) return 0;
            mem[p++] = (uint8_t)((hexval(c) << 4) | hexval(b));
            c = fgetc(f);
            if (!is_hex(hex_mask, c)) hex_mask = 0;
        } else hex_mask = 0;
    }
    memcpy(mem, &magic, 4); memcpy(mem + 4, &ep, 4); memcpy(mem + 8, &p, 4);
    return ep;
}

/* --- Direct Linux x86-64 ELF64 emitter (120B header + ~430B x86-64 VM + ROM) --- */
typedef struct { uint8_t b[1024]; int n; } Code;
static void e1(Code *c, uint8_t x) { c->b[c->n++] = x; }
static void e2(Code *c, uint16_t x) { memcpy(c->b + c->n, &x, 2); c->n += 2; }
static void e4(Code *c, uint32_t x) { memcpy(c->b + c->n, &x, 4); c->n += 4; }
static void e8(Code *c, uint64_t x) { memcpy(c->b + c->n, &x, 8); c->n += 8; }
static void eb(Code *c, const uint8_t *p, int n) { memcpy(c->b + c->n, p, (size_t)n); c->n += n; }
static void ejmp(Code *c, int dst) { e1(c, 0xe9); e4(c, (uint32_t)(dst - (c->n + 4))); }
#define EB(...) do { const uint8_t _t[] = { __VA_ARGS__ }; eb(&c, _t, (int)sizeof(_t)); } while (0)

static int emit_elf(const char *path, ucell here) {
    const uint64_t VA = 0x400000ULL;
    Code c; c.n = 0;
    /* Reserve 120B for ELF64 header (64B) + 1 PT_LOAD (56B) */
    memset(c.b, 0, 120); c.n = 120;

    /* Entry @ VA + 120: init rbx=MEM, r14=DS, r15=RS, r12=TAB, esi=entry */
    int p_mem = c.n + 2; EB(0x48, 0xbb); e8(&c, 0);               /* mov rbx, MEM_VA */
    int p_ds  = c.n + 2; EB(0x49, 0xbe); e8(&c, 0);               /* mov r14, DS_VA  */
    int p_rs  = c.n + 2; EB(0x49, 0xbf); e8(&c, 0);               /* mov r15, RS_VA  */
    int p_tab = c.n + 3; EB(0x4c, 0x8d, 0x25); e4(&c, 0);         /* lea r12, [rip+tab] */
    EB(0x8b, 0x73, 0x04);                                         /* mov esi, [rbx+4] */
    EB(0x41, 0xc7, 0x07, 0, 0, 0, 0, 0x49, 0x83, 0xc7, 0x04);     /* rs[0]=0; r15+=4 */

    /* next: dispatch mem[ip++] */
    int L_next = c.n;
    EB(0x85, 0xf6, 0x0f, 0x84); int p_halt = c.n; e4(&c, 0);      /* test esi,esi; jz L_bye */
    EB(0x0f, 0xb6, 0x0c, 0x33, 0xff, 0xc6);                       /* movzx ecx, byte [rbx+rsi]; inc esi */
    EB(0x89, 0xc8);                                               /* mov eax, ecx */
    EB(0x3c, 28, 0x0f, 0x84); int p_call = c.n; e4(&c, 0);        /* cmp al,28; je L_call */
    EB(0x3c, 32, 0x72, 0x04, 0x3c, 128, 0x72, 0x0d);              /* <32->prim; <128->push */
    /* L_prim (4B after jb +4) */
    int L_prim = c.n;
    EB(0x83, 0xe0, 0x7f);                                         /* and eax, 0x7f */
    EB(0x49, 0x0f, 0xbf, 0x04, 0x44);                             /* movsx rax, word [r12+rax*2] */
    EB(0x4c, 0x01, 0xe0, 0xff, 0xe0);                             /* add rax, r12; jmp rax */
    /* L_push: sub eax,32; mov [r14],eax; add r14,4; jmp L_next */
    EB(0x83, 0xe8, 32, 0x41, 0x89, 0x06, 0x49, 0x83, 0xc6, 4); ejmp(&c, L_next);

    /* L_call (op 28) */
    int L_call = c.n;
    EB(0x8b, 0x04, 0x33, 0x83, 0xc6, 4);                          /* mov eax,[rbx+rsi]; add esi,4 */
    EB(0x41, 0x89, 0x37, 0x49, 0x83, 0xc7, 4, 0x89, 0xc6);        /* mov [r15],esi; r15+=4; esi=eax */
    ejmp(&c, L_next);

    int h[28];
    /* 0 exit */
    h[0] = c.n; EB(0x49, 0x83, 0xef, 4, 0x41, 0x8b, 0x37); ejmp(&c, L_next);
    /* 1 lit */
    h[1] = c.n; EB(0x8b, 0x04, 0x33, 0x83, 0xc6, 4, 0x41, 0x89, 0x06, 0x49, 0x83, 0xc6, 4); ejmp(&c, L_next);
    /* 2 branch */
    h[2] = c.n; EB(0x8b, 0x34, 0x33); ejmp(&c, L_next);
    /* 3 zbranch (branchless cmove) */
    h[3] = c.n; EB(0x8b, 0x04, 0x33, 0x83, 0xc6, 4, 0x49, 0x83, 0xee, 4,
                   0x41, 0x83, 0x3e, 0, 0x0f, 0x44, 0xf0); ejmp(&c, L_next);
    /* 4 exec */
    h[4] = c.n; EB(0x49, 0x83, 0xee, 4, 0x41, 0x8b, 0x06,         /* pop eax */
                   0x3d, 0, 1, 0, 0, 0x73, 15,                    /* cmp eax,256; jae .addr */
                   0x89, 0xc1, 0x83, 0xe0, 0x7f, 0x83, 0xf8, 28,  /* ecx=eax; eax&=7f; cmp 28 */
                   0x73, 5); ejmp(&c, L_prim);                    /* jae .addr; jmp L_prim */
    EB(0x41, 0x89, 0x37, 0x49, 0x83, 0xc7, 4, 0x89, 0xc6);        /* .addr: push rs; esi=eax */
    ejmp(&c, L_next);
    /* 5 bye */
    h[5] = c.n; int L_bye = c.n;
    EB(0x31, 0xff, 0xb8, 60, 0, 0, 0, 0x0f, 0x05);                /* xor edi,edi; mov eax,60; syscall */
    /* 6 dup */
    h[6] = c.n; EB(0x41, 0x8b, 0x46, 0xfc, 0x41, 0x89, 0x06, 0x49, 0x83, 0xc6, 4); ejmp(&c, L_next);
    /* 7 drop */
    h[7] = c.n; EB(0x49, 0x83, 0xee, 4); ejmp(&c, L_next);
    /* 8 swap */
    h[8] = c.n; EB(0x41, 0x8b, 0x46, 0xfc, 0x41, 0x87, 0x46, 0xf8, 0x41, 0x89, 0x46, 0xfc); ejmp(&c, L_next);
    /* 9 over */
    h[9] = c.n; EB(0x41, 0x8b, 0x46, 0xf8, 0x41, 0x89, 0x06, 0x49, 0x83, 0xc6, 4); ejmp(&c, L_next);
    /* 10 tor */
    h[10] = c.n; EB(0x49, 0x83, 0xee, 4, 0x41, 0x8b, 0x06, 0x41, 0x89, 0x07, 0x49, 0x83, 0xc7, 4); ejmp(&c, L_next);
    /* 11 fromr */
    h[11] = c.n; EB(0x49, 0x83, 0xef, 4, 0x41, 0x8b, 0x07, 0x41, 0x89, 0x06, 0x49, 0x83, 0xc6, 4); ejmp(&c, L_next);
    /* 12 get / get1 */
    h[12] = c.n; EB(0x41, 0x8b, 0x46, 0xfc, 0xf6, 0xc1, 0x80, 0x75, 5,
                    0x8b, 0x04, 0x03, 0xeb, 4, 0x0f, 0xb6, 0x04, 0x03,
                    0x41, 0x89, 0x46, 0xfc); ejmp(&c, L_next);
    /* 13 put / put1 */
    h[13] = c.n; EB(0x49, 0x83, 0xee, 8, 0x41, 0x8b, 0x56, 4, 0x41, 0x8b, 0x06,
                    0xf6, 0xc1, 0x80, 0x75, 5, 0x89, 0x04, 0x13, 0xeb, 3, 0x88, 0x04, 0x13); ejmp(&c, L_next);
    /* 14 add */
    h[14] = c.n; EB(0x49, 0x83, 0xee, 4, 0x41, 0x8b, 0x06, 0x41, 0x01, 0x46, 0xfc); ejmp(&c, L_next);
    /* 15 sub */
    h[15] = c.n; EB(0x49, 0x83, 0xee, 4, 0x41, 0x8b, 0x06, 0x41, 0x29, 0x46, 0xfc); ejmp(&c, L_next);
    /* 16 mul */
    h[16] = c.n; EB(0x49, 0x83, 0xee, 4, 0x41, 0x8b, 0x46, 0xfc, 0x41, 0x0f, 0xaf, 0x06, 0x41, 0x89, 0x46, 0xfc); ejmp(&c, L_next);
    /* 17 divmod */
    h[17] = c.n; EB(0x41, 0x8b, 0x46, 0xf8, 0x99, 0x41, 0xf7, 0x7e, 0xfc,
                    0x41, 0x89, 0x56, 0xf8, 0x41, 0x89, 0x46, 0xfc); ejmp(&c, L_next);
    /* 18 and */
    h[18] = c.n; EB(0x49, 0x83, 0xee, 4, 0x41, 0x8b, 0x06, 0x41, 0x21, 0x46, 0xfc); ejmp(&c, L_next);
    /* 19 or */
    h[19] = c.n; EB(0x49, 0x83, 0xee, 4, 0x41, 0x8b, 0x06, 0x41, 0x09, 0x46, 0xfc); ejmp(&c, L_next);
    /* 20 xor */
    h[20] = c.n; EB(0x49, 0x83, 0xee, 4, 0x41, 0x8b, 0x06, 0x41, 0x31, 0x46, 0xfc); ejmp(&c, L_next);
    /* 21 shl */
    h[21] = c.n; EB(0x49, 0x83, 0xee, 4, 0x41, 0x8b, 0x0e, 0x41, 0xd3, 0x66, 0xfc); ejmp(&c, L_next);
    /* 22 shr */
    h[22] = c.n; EB(0x49, 0x83, 0xee, 4, 0x41, 0x8b, 0x0e, 0x41, 0xd3, 0x6e, 0xfc); ejmp(&c, L_next);
    /* 23 eq */
    h[23] = c.n; EB(0x49, 0x83, 0xee, 4, 0x41, 0x8b, 0x06, 0x41, 0x39, 0x46, 0xfc,
                    0x0f, 0x94, 0xc0, 0x0f, 0xb6, 0xc0, 0xf7, 0xd8, 0x41, 0x89, 0x46, 0xfc); ejmp(&c, L_next);
    /* 24 lt */
    h[24] = c.n; EB(0x49, 0x83, 0xee, 4, 0x41, 0x8b, 0x06, 0x41, 0x39, 0x46, 0xfc,
                    0x0f, 0x9c, 0xc0, 0x0f, 0xb6, 0xc0, 0xf7, 0xd8, 0x41, 0x89, 0x46, 0xfc); ejmp(&c, L_next);
    /* 25 key */
    h[25] = c.n; EB(0x48, 0x83, 0xec, 8, 0x49, 0x89, 0xf5,        /* sub rsp,8; r13=rsi */
                    0x31, 0xc0, 0x31, 0xff, 0x48, 0x89, 0xe6,     /* eax=0; edi=0; rsi=rsp */
                    0xba, 1, 0, 0, 0, 0x0f, 0x05,                 /* edx=1; syscall */
                    0x4c, 0x89, 0xee,                             /* rsi=r13 */
                    0x48, 0x83, 0xf8, 1, 0x0f, 0xb6, 0x04, 0x24,  /* cmp rax,1; movzx eax,[rsp] */
                    0xba, 0xff, 0xff, 0xff, 0xff, 0x0f, 0x45, 0xc2,/* edx=-1; cmovne eax,edx */
                    0x48, 0x83, 0xc4, 8, 0x41, 0x89, 0x06, 0x49, 0x83, 0xc6, 4); ejmp(&c, L_next);
    /* 26 emit */
    h[26] = c.n; EB(0x49, 0x83, 0xee, 4, 0x41, 0x8a, 0x06,        /* pop al */
                    0x48, 0x83, 0xec, 8, 0x88, 0x04, 0x24,        /* sub rsp,8; [rsp]=al */
                    0x49, 0x89, 0xf5, 0xb8, 1, 0, 0, 0, 0xbf, 1, 0, 0, 0,
                    0x48, 0x89, 0xe6, 0xba, 1, 0, 0, 0, 0x0f, 0x05,
                    0x4c, 0x89, 0xee, 0x48, 0x83, 0xc4, 8); ejmp(&c, L_next);
    /* 27 depth */
    h[27] = c.n; EB(0x4c, 0x89, 0xf0, 0x48, 0x2d); int p_dep = c.n; e4(&c, 0);
    EB(0xc1, 0xe8, 2, 0x41, 0x89, 0x06, 0x49, 0x83, 0xc6, 4); ejmp(&c, L_next);

    /* 28-entry 16-bit signed relative offset table (relative to L_tab) */
    int L_tab = c.n;
    for (int i = 0; i < 28; i++) e2(&c, (uint16_t)(int16_t)(h[i] - L_tab));
    /* Patch table-relative jump in L_prim to sign-extend! Wait: h[i] < L_tab -> negative!
     * Fix: use movsx eax, word [r12+rax*2] (41 0f bf 04 44) instead of movzx! */
    /* L_prim already uses movsx rax */

    /* Align ROM start to 16 bytes */
    while (c.n & 15) e1(&c, 0);
    int rom_off = c.n;
    uint64_t mem_va = VA + (uint64_t)rom_off;
    uint64_t ds_va  = mem_va + HEAP;
    uint64_t rs_va  = ds_va + STACK * 4;
    uint64_t filesz = (uint64_t)rom_off + here;
    uint64_t memsz  = (uint64_t)rom_off + HEAP + STACK * 8 + 64;

    /* Patch immediates & branches */
    memcpy(c.b + p_mem, &mem_va, 8);
    memcpy(c.b + p_ds,  &ds_va,  8);
    memcpy(c.b + p_rs,  &rs_va,  8);
    uint32_t v;
    v = (uint32_t)(L_tab - (p_tab + 4));   memcpy(c.b + p_tab,  &v, 4);
    v = (uint32_t)(L_bye - (p_halt + 4));  memcpy(c.b + p_halt, &v, 4);
    v = (uint32_t)(L_call - (p_call + 4)); memcpy(c.b + p_call, &v, 4);
    
    v = (uint32_t)ds_va;                   memcpy(c.b + p_dep,  &v, 4);

    /* Fill 64B ELF64 header + 56B PT_LOAD */
    uint8_t *e = c.b;
    e[0]=0x7f; e[1]='E'; e[2]='L'; e[3]='F'; e[4]=2; e[5]=1; e[6]=1;
    uint16_t u16; uint32_t u32; uint64_t u64;
    u16=2;    memcpy(e+16,&u16,2); /* ET_EXEC */
    u16=62;   memcpy(e+18,&u16,2); /* EM_X86_64 */
    u32=1;    memcpy(e+20,&u32,4); /* EV_CURRENT */
    u64=VA+120; memcpy(e+24,&u64,8); /* e_entry */
    u64=64;   memcpy(e+32,&u64,8); /* e_phoff */
    u16=64;   memcpy(e+52,&u16,2); /* e_ehsize */
    u16=56;   memcpy(e+54,&u16,2); /* e_phentsize */
    u16=1;    memcpy(e+56,&u16,2); /* e_phnum */
    /* PT_LOAD @ e+64 */
    u32=1;    memcpy(e+64,&u32,4); /* PT_LOAD */
    u32=7;    memcpy(e+68,&u32,4); /* PF_R|PF_W|PF_X */
    u64=0;    memcpy(e+72,&u64,8); /* p_offset */
    u64=VA;   memcpy(e+80,&u64,8); /* p_vaddr */
    u64=VA;   memcpy(e+88,&u64,8); /* p_paddr */
    memcpy(e+96,  &filesz, 8);     /* p_filesz */
    memcpy(e+104, &memsz,  8);     /* p_memsz */
    u64=0x1000; memcpy(e+112,&u64,8); /* p_align */

    FILE *of = fopen(path, "wb");
    if (!of || fwrite(c.b, 1, (size_t)rom_off, of) != (size_t)rom_off
            || fwrite(mem, 1, here, of) != here) {
        if (of) fclose(of);
        return 1;
    }
    fclose(of);
    chmod(path, 0755);
    return 0;
}

int main(int argc, char **argv) {
    const char *in_path = NULL, *out_path = NULL, *elf_path = NULL;
    for (int i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "-o") && i + 1 < argc) out_path = argv[++i];
        else if (!strcmp(argv[i], "-e") && i + 1 < argc) elf_path = argv[++i];
        else if (!in_path) in_path = argv[i];
        else { fprintf(stderr, "vm: unexpected arg %s\n", argv[i]); return 1; }
    }
    init_jt();
    FILE *f = in_path ? fopen(in_path, "rb") : stdin;
    if (!f) { perror(in_path); return 1; }
    ucell entry = load_stream(f);
    if (in_path) fclose(f);
    if (!entry) { fprintf(stderr, "vm: bad input\n"); return 1; }
    if (run(entry)) return 1;
    ucell here = rd32(8);
    if (out_path) {
        if (here < 32 || here > HEAP) { fprintf(stderr, "vm: bad here=%u\n", here); return 1; }
        FILE *of = fopen(out_path, "wb");
        if (!of || fwrite(mem, 1, here, of) != here) { fprintf(stderr, "vm: save failed\n"); return 1; }
        fclose(of);
    }
    if (elf_path) {
        if (here < 32 || here > HEAP || emit_elf(elf_path, here)) { fprintf(stderr, "vm: elf failed\n"); return 1; }
    }
    return 0;
}
