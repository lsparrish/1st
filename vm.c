/* vm.c - 16-op 64-bit nibble-stream Forth VM (16 nibbles per cell, ISO C11)
 *   cc -O2 -Wall -Wextra -Wpedantic -Werror -std=c11 vm.c -o vm
 * Usage:
 *   ./vm -o repl.rom < 1st.4th      (hex bootstrap -> portable .rom)
 *   ./vm repl.rom                   (run a binary .rom)
 */
#include <limits.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#define HEAP  131072
#define STACK 1024
#define MAGIC 0x485452463634564dULL

typedef int64_t  cell;
typedef uint64_t ucell;
typedef struct { cell ds[STACK]; ucell rs[STACK]; int sp, rp, err; } VM;

static ucell mem[HEAP];

static int hexval(int c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    return -1;
}

static void fail(VM *v, const char *m) {
    v->err = 1;
    fprintf(stderr, "vm: %s\n", m);
}

#define FAIL(m)  do { fail(v, m); return; } while (0)
#define NEED(n)  do { if (v->sp < (n)) FAIL("ds underflow"); } while (0)
#define PUSH(x)  do { cell _x = (x); if (v->sp >= STACK) FAIL("ds overflow"); v->ds[v->sp++] = _x; } while (0)
#define POP(dst) do { NEED(1); (dst) = v->ds[--v->sp]; } while (0)

static ucell next_nib(VM *v, ucell *ip) {
    ucell p = *ip;
    if ((p >> 4) >= HEAP) { fail(v, "ip OOB"); return 0; }
    *ip = p + 1;
    return (mem[p >> 4] >> ((15 - (p & 15)) * 4)) & 15;
}

static void run_vm(VM *v, ucell entry) {
    ucell ip = entry;
    v->rs[0] = 0;
    v->rp = 1;
    while (ip && !v->err) {
        ucell op = next_nib(v, &ip);
        if (v->err) return;
        cell a, b, c;
        ucell t;
        switch (op) {
        case 0x0: /* exit */
            if (v->rp <= 0) FAIL("rs underflow");
            ip = v->rs[--v->rp];
            break;
        case 0x1: { /* lit: n = nib(ip++) + 1 nibbles, sign-extended */
            int n = (int)next_nib(v, &ip) + 1;
            if (v->err) return;
            ucell x = 0;
            for (int i = 0; i < n; i++) {
                ucell d = next_nib(v, &ip);
                if (v->err) return;
                x = (x << 4) | d;
            }
            if (n < 16 && (x & (1ULL << (n * 4 - 1))))
                x |= (~0ULL << (n * 4));
            PUSH((cell)x);
            break;
        }
        case 0x2: /* zbranch: ( cond target -- ) */
            POP(b);
            POP(a);
            if (!a) {
                if ((ucell)b >= (ucell)HEAP * 16) FAIL("ip OOB");
                ip = (ucell)b;
            }
            break;
        case 0x3: /* exec: ( target -- ) */
            POP(a);
            t = (ucell)a;
            if (!t) { ip = 0; break; }
            if (t >= (ucell)HEAP * 16) FAIL("exec OOB");
            if (v->rp >= STACK) FAIL("rs overflow");
            v->rs[v->rp++] = ip;
            ip = t;
            break;
        case 0x4: /* dup */
            NEED(1);
            PUSH(v->ds[v->sp - 1]);
            break;
        case 0x5: /* drop */
            NEED(1);
            v->sp--;
            break;
        case 0x6: /* swap */
            NEED(2);
            a = v->ds[v->sp - 1];
            v->ds[v->sp - 1] = v->ds[v->sp - 2];
            v->ds[v->sp - 2] = a;
            break;
        case 0x7: /* tor */
            POP(a);
            if (v->rp >= STACK) FAIL("rs overflow");
            v->rs[v->rp++] = (ucell)a;
            break;
        case 0x8: /* fromr */
            if (v->rp <= 0) FAIL("rs underflow");
            PUSH((cell)v->rs[--v->rp]);
            break;
        case 0x9: /* get */
            NEED(1);
            t = (ucell)v->ds[v->sp - 1];
            if (t >= HEAP) FAIL("get OOB");
            v->ds[v->sp - 1] = (cell)mem[t];
            break;
        case 0xa: /* put */
            POP(a);
            POP(b);
            t = (ucell)a;
            if (t >= HEAP) FAIL("put OOB");
            mem[t] = (ucell)b;
            break;
        case 0xb: /* add */
            POP(b);
            NEED(1);
            v->ds[v->sp - 1] = (cell)((ucell)v->ds[v->sp - 1] + (ucell)b);
            break;
        case 0xc: /* nand */
            POP(b);
            NEED(1);
            v->ds[v->sp - 1] = ~(v->ds[v->sp - 1] & b);
            break;
        case 0xd: /* shr */
            POP(b);
            NEED(1);
            v->ds[v->sp - 1] = (cell)((ucell)v->ds[v->sp - 1] >> (b & 63));
            break;
        case 0xe: /* lt */
            POP(b);
            NEED(1);
            v->ds[v->sp - 1] = -(cell)(v->ds[v->sp - 1] < b);
            break;
        case 0xf: /* sys */
            POP(a);
            if (a == 0) ip = 0;
            else if (a == 1) PUSH((cell)getchar());
            else if (a == 2) { POP(c); putchar((int)c); fflush(stdout); }
            else if (a == 3) PUSH((cell)v->sp);
            else FAIL("bad sys");
            break;
        }
    }
}

static ucell load_stream(FILE *f) {
    int c = fgetc(f);
    if (c == EOF) return 0;
    if (hexval(c) < 0) {
        ungetc(c, f);
        size_t n = fread(mem, 1, sizeof mem, f);
        return (n >= 16 && mem[0] == MAGIC) ? mem[1] : 0;
    }
    ucell p = 128;
    while (c != EOF) {
        int d = hexval(c);
        if (d < 0) break;
        if ((p >> 4) >= HEAP) return 0;
        mem[p >> 4] |= (ucell)d << ((15 - (p & 15)) * 4);
        p++;
        c = fgetc(f);
    }
    if (c != EOF) ungetc(c, f);
    mem[0] = MAGIC;
    mem[1] = 128;
    mem[2] = p;
    return 128;
}

int main(int argc, char **argv) {
    const char *in_path = NULL, *out_path = NULL;
    for (int i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "-o") && i + 1 < argc) out_path = argv[++i];
        else if (!in_path) in_path = argv[i];
        else { fprintf(stderr, "vm: unexpected arg %s\n", argv[i]); return 1; }
    }
    FILE *f = in_path ? fopen(in_path, "rb") : stdin;
    if (!f) { perror(in_path); return 1; }
    ucell entry = load_stream(f);
    if (in_path) fclose(f);
    if (!entry) { fprintf(stderr, "vm: bad input\n"); return 1; }
    VM v;
    memset(&v, 0, sizeof v);
    run_vm(&v, entry);
    if (v.err) return 1;
    if (out_path) {
        ucell ncells = (mem[2] + 15) >> 4;
        if (ncells < 8 || ncells > HEAP) { fprintf(stderr, "vm: bad here=%llu\n", (unsigned long long)mem[2]); return 1; }
        FILE *of = fopen(out_path, "wb");
        if (!of || fwrite(mem, 8, ncells, of) != ncells) { fprintf(stderr, "vm: save failed\n"); return 1; }
        fclose(of);
    }
    return 0;
}
