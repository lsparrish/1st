/* vm.c - 16-op 64-bit u4-stream Forth VM (16 u4s per u64, ISO C11)
 *   cc -O2 -Wall -Wextra -Wpedantic -Werror -std=c11 vm.c -o vm
 * Usage:
 *   ./vm -o repl.rom < 1st.4th      (hex bootstrap -> portable .rom)
 *   ./vm repl.rom                   (run a binary .rom)
 */
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#define HEAP    131072
#define HEAP_U4 ((u64)HEAP * 16)
#define STACK   1024

typedef int64_t  i64;
typedef uint64_t u64;
typedef struct { i64 ds[STACK]; u64 rs[STACK]; int sp, rp, err; } VM;

static u64 mem[HEAP];

#define TOS      (v->ds[v->sp - 1])
#define NOS      (v->ds[v->sp - 2])
#define FAIL(m)  do { v->err = 1; fprintf(stderr, "vm: %s\n", m); return; } while (0)
#define NEED(n)  do { if (v->sp < (n)) FAIL("ds underflow"); } while (0)
#define PUSH(x)  do { i64 _x = (x); if (v->sp >= STACK) FAIL("ds overflow"); v->ds[v->sp++] = _x; } while (0)
#define POP(d)   do { NEED(1); (d) = v->ds[--v->sp]; } while (0)
#define RPUSH(x) do { if (v->rp >= STACK) FAIL("rs overflow"); v->rs[v->rp++] = (u64)(x); } while (0)
#define RPOP(d)  do { if (v->rp <= 0) FAIL("rs underflow"); (d) = v->rs[--v->rp]; } while (0)
#define U4_AT(p) ((mem[(p) >> 4] >> ((15 - ((p) & 15)) * 4)) & 15)
#define U4(d)    do { if (ip >= HEAP_U4) FAIL("ip OOB"); (d) = U4_AT(ip); ip++; } while (0)
#define WIDTH(n) do { U4(n); if (!(n)) (n) = 16; } while (0)
#define BINOP(e) do { POP(b); NEED(1); TOS = (i64)(e); } while (0)

static void run_vm(VM *v, u64 entry, FILE *in) {
    u64 ip = entry;
    v->rs[0] = 0;
    v->rp = 1;
    while (ip) {
        u64 op, t;
        i64 a, b, c;
        U4(op);
        switch (op) {
        case 0x0: /* exit  */ RPOP(ip); break;
        case 0x1: { /* lit */
            u64 n, d, x = 0;
            WIDTH(n);
            for (u64 i = 0; i < n; i++) { U4(d); x = (x << 4) | d; }
            u64 s = 1ULL << (n * 4 - 1);
            PUSH((i64)((x ^ s) - s));
            break;
        }
        case 0x2: /* zbr   */ POP(b); POP(a); if (!a) { if ((u64)b >= HEAP_U4) FAIL("ip OOB"); ip = (u64)b; } break;
        case 0x3: /* exec  */ POP(a); t = (u64)a; if (!t) { ip = 0; break; } if (t >= HEAP_U4) FAIL("exec OOB"); RPUSH(ip); ip = t; break;
        case 0x4: /* dup   */ NEED(1); PUSH(TOS); break;
        case 0x5: /* drop  */ NEED(1); v->sp--; break;
        case 0x6: /* swap  */ NEED(2); a = TOS; TOS = NOS; NOS = a; break;
        case 0x7: /* tor   */ POP(a); RPUSH(a); break;
        case 0x8: /* fromr */ RPOP(t); PUSH((i64)t); break;
        case 0x9: { /* get */
            u64 n, x = 0;
            WIDTH(n); NEED(1); t = (u64)TOS;
            if (t > HEAP_U4 || n > HEAP_U4 - t) FAIL("get OOB");
            if (n == 16 && !(t & 15)) x = mem[t >> 4];
            else for (u64 i = 0; i < n; i++) x = (x << 4) | U4_AT(t + i);
            TOS = (i64)x;
            break;
        }
        case 0xa: { /* put */
            u64 n;
            WIDTH(n); POP(a); POP(b); t = (u64)a;
            if (t > HEAP_U4 || n > HEAP_U4 - t) FAIL("put OOB");
            if (n == 16 && !(t & 15)) mem[t >> 4] = (u64)b;
            else for (u64 i = 0; i < n; i++) {
                u64 p = t + i;
                u64 sh = (15 - (p & 15)) * 4;
                u64 v4 = ((u64)b >> ((n - 1 - i) * 4)) & 15;
                mem[p >> 4] = (mem[p >> 4] & ~(15ULL << sh)) | (v4 << sh);
            }
            break;
        }
        case 0xb: /* add   */ BINOP((u64)TOS + (u64)b); break;
        case 0xc: /* nand  */ BINOP(~((u64)TOS & (u64)b)); break;
        case 0xd: /* shr   */ BINOP((u64)TOS >> (b & 63)); break;
        case 0xe: /* lt    */ BINOP(-(i64)((u64)TOS < (u64)b)); break;
        case 0xf: /* sys   */
            POP(a);
            if (a == 1) { fflush(stdout); PUSH((i64)fgetc(in)); }
            else if (a == 2) { POP(c); putchar((int)c); }
            else FAIL("bad sys");
            break;
        }
    }
}

static u64 load_stream(FILE *f) {
    int c = fgetc(f);
    if (c == 0) { /* binary .rom: copy big-endian bytes into mem[0..] */
        u64 n = 0;
        for (; c != EOF; c = fgetc(f), n++) {
            if ((n >> 3) >= HEAP) return 0;
            mem[n >> 3] = (mem[n >> 3] << 8) | (unsigned char)c;
        }
        return (!ferror(f) && n >= 320 && !(n & 7) && !mem[0] && mem[1] < HEAP_U4) ? mem[1] : 0;
    }
    /* populate 256-byte c8chars table in mem[8..39] (u4 128..639) */
    for (int i = 0, p = 0x40; i < 256; i++) {
        unsigned char v = (i >= '0' && i <= '9') ? (unsigned char)(i - '0')
                        : (i >= 'a' && i <= 'z') ? (unsigned char)(i - 'a' + 10)
                        : (i >= 'A' && i <= 'Z') ? (unsigned char)(i - 'A' + 10)
                        : (i >= 33 && i <= 126)  ? (unsigned char)p++
                        : (i <= 32)              ? 0x80 : 0xff;
        mem[8 + (i >> 3)] |= (u64)v << ((7 - (i & 7)) * 8);
    }
    /* hex bootstrap: pack u4 hex digits into mem[40..] (origin = 640) */
    u64 p = 640;
    for (; c != EOF; c = fgetc(f), p++) {
        u64 v = (mem[8 + ((unsigned char)c >> 3)] >> ((7 - (c & 7)) * 8)) & 255;
        if (v >> 4) break;
        if ((p >> 4) >= HEAP) return 0;
        mem[p >> 4] |= v << ((15 - (p & 15)) * 4);
    }
    if (c != EOF) ungetc(c, f);
    mem[1] = 640;
    mem[2] = p;
    return (!ferror(f) && p > 640) ? 640 : 0;
}

int main(int argc, char **argv) {
    const char *in_path = NULL, *out_path = NULL;
    for (int i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "-o")) {
            if (++i >= argc) { fprintf(stderr, "vm: missing -o arg\n"); return 1; }
            out_path = argv[i];
        } else if (!in_path) {
            in_path = argv[i];
        } else {
            fprintf(stderr, "vm: unexpected arg %s\n", argv[i]); return 1;
        }
    }
    FILE *f = in_path ? fopen(in_path, "rb") : stdin;
    if (!f) { perror(in_path); return 1; }
    u64 entry = load_stream(f);
    if (!entry) { if (in_path) fclose(f); fprintf(stderr, "vm: bad input\n"); return 1; }
    FILE *in = (in_path && !feof(f)) ? f : stdin;
    if (in_path && in == stdin) fclose(f);
    VM v = {0};
    run_vm(&v, entry, in);
    if (in != stdin) fclose(in);
    if (v.err) return 1;
    if (out_path) {
        u64 nu64 = (mem[2] + 15) >> 4;
        if (nu64 < 40 || nu64 > HEAP) { fprintf(stderr, "vm: bad here=%llu\n", (unsigned long long)mem[2]); return 1; }
        FILE *of = fopen(out_path, "wb");
        for (u64 i = 0; of && i < nu64 * 8; i++)
            fputc((int)(mem[i >> 3] >> ((7 - (i & 7)) * 8)) & 255, of);
        int err = !of || ferror(of);
        if ((of && fclose(of)) || err) { fprintf(stderr, "vm: save failed\n"); return 1; }
    }
    return 0;
}
