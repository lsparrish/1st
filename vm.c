/* vm.c - 16-op 64-bit u4-stream Forth VM (16 u4s per u64, ISO C11)
 *   cc -O2 -Wall -Wextra -Wpedantic -Werror -std=c11 vm.c -o vm
 * Usage:
 *   ./vm < 1st.4th                 (load hex header from stdin, run from u4 0)
 *   ./vm repl.rom                  (load hex header from file, then payload + stdin)
 */
#include <stdint.h>
#include <stdio.h>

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

static void run_vm(VM *v, FILE **in) {
    u64 ip = 0;
    for (;;) {
        u64 op, t;
        i64 a, b, c;
        U4(op);
        switch (op) {
        case 0x0: /* exit  */ if (!v->rp) return; ip = v->rs[--v->rp]; break;
        case 0x1: { /* lit */
            u64 n, d, x = 0;
            WIDTH(n);
            for (u64 i = 0; i < n; i++) { U4(d); x = (x << 4) | d; }
            u64 s = 1ULL << (n * 4 - 1);
            PUSH((i64)((x ^ s) - s));
            break;
        }
        case 0x2: /* zbr   */ POP(b); POP(a); if (!a) { if ((u64)b >= HEAP_U4) FAIL("ip OOB"); ip = (u64)b; } break;
        case 0x3: /* exec  */ POP(a); t = (u64)a; if (!t) return; if (t >= HEAP_U4) FAIL("exec OOB"); RPUSH(ip); ip = t; break;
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
            if (a == 1) {
                fflush(stdout);
                int ch = fgetc(*in);
                if (ch == EOF && *in != stdin) { fclose(*in); *in = stdin; ch = fgetc(*in); }
                PUSH((i64)ch);
            } else if (a == 2) {
                POP(c); putchar((int)c);
            } else FAIL("bad sys");
            break;
        }
    }
}

static int load_hex(FILE *f) {
    u64 p = 0;
    for (int c; (c = fgetc(f)) != EOF; p++) {
        u64 v = (c >= '0' && c <= '9') ? (u64)(c - '0')
              : (c >= 'a' && c <= 'f') ? (u64)(c - 'a' + 10)
              : (c >= 'A' && c <= 'F') ? (u64)(c - 'A' + 10) : 16;
        if (v == 16) break;
        if ((p >> 4) >= HEAP) return 0;
        mem[p >> 4] |= v << ((15 - (p & 15)) * 4);
    }
    return !ferror(f) && p > 0;
}

int main(int argc, char **argv) {
    if (argc > 2) { fprintf(stderr, "vm: usage: %s [file]\n", argv[0]); return 1; }
    FILE *in = argc == 2 ? fopen(argv[1], "rb") : stdin;
    if (!in) { perror(argv[1]); return 1; }
    if (!load_hex(in)) { if (in != stdin) fclose(in); fprintf(stderr, "vm: bad input\n"); return 1; }
    VM v = {0};
    run_vm(&v, &in);
    if (in != stdin) fclose(in);
    return v.err;
}
