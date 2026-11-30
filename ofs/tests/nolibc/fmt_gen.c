/* fmt_gen.c: gerador do teste diferencial de float do --nolibc (ferramenta de teste, nao roda no OFS).
 * uso: fmt_gen <n> <semente> <dir>
 *   dir/g15_in.txt   : bits de cada double (i64 decimal), com casos de borda + aleatorios (sem NaN)
 *   dir/g15_exp.txt  : "%.15g" da glibc de cada um
 *   dir/sd_in.txt    : texto decimal (strtod) aleatorio e de borda
 *   dir/sd_exp.txt   : bits (i64 decimal) de strtod da glibc de cada texto
 * Compilar: cc -O2 fmt_gen.c -o fmt_gen -lm */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <math.h>

static uint64_t s;
static uint64_t rnd(void) { /* xorshift64* */
    s ^= s >> 12; s ^= s << 25; s ^= s >> 27;
    return s * 2685821657736338717ULL;
}
static int isnan_bits(uint64_t b) {
    return ((b >> 52) & 2047) == 2047 && (b & ((1ULL << 52) - 1)) != 0;
}
static int64_t as_i64(uint64_t b) { int64_t r; memcpy(&r, &b, 8); return r; }
static double from_bits(uint64_t b) { double d; memcpy(&d, &b, 8); return d; }

int main(int argc, char **argv) {
    long n = argc > 1 ? atol(argv[1]) : 1000000;
    s = argc > 2 ? strtoull(argv[2], 0, 10) * 2654435761ULL + 1 : 88172645463325252ULL;
    char path[4096];
    FILE *fi, *fe;
    /* g15: bordas primeiro */
    uint64_t edge[] = {0, 0x8000000000000000ULL, 1, 2, 0x000FFFFFFFFFFFFFULL, 0x0010000000000000ULL,
        0x7FEFFFFFFFFFFFFFULL, 0xFFEFFFFFFFFFFFFFULL, 0x7FF0000000000000ULL, 0xFFF0000000000000ULL};
    snprintf(path, sizeof path, "%s/g15_in.txt", argv[3]);
    fi = fopen(path, "w");
    snprintf(path, sizeof path, "%s/g15_exp.txt", argv[3]);
    fe = fopen(path, "w");
    for (size_t i = 0; i < sizeof edge / sizeof edge[0]; i++) {
        fprintf(fi, "%lld\n", (long long)as_i64(edge[i]));
        fprintf(fe, "%.15g\n", from_bits(edge[i]));
    }
    /* potencias de 10 e de 2 (fronteiras de arredondamento) */
    for (int k = -323; k <= 308; k++) {
        char t[64]; snprintf(t, sizeof t, "1e%d", k);
        double d = strtod(t, 0); uint64_t b; memcpy(&b, &d, 8);
        fprintf(fi, "%lld\n", (long long)as_i64(b));
        fprintf(fe, "%.15g\n", d);
    }
    for (int k = -1074; k <= 1023; k++) {
        double d = ldexp(1.0, k); uint64_t b; memcpy(&b, &d, 8);
        fprintf(fi, "%lld\n", (long long)as_i64(b));
        fprintf(fe, "%.15g\n", d);
    }
    for (long i = 0; i < n; i++) {
        uint64_t b = rnd();
        if (isnan_bits(b)) b ^= 1ULL << 62; /* tira o NaN */
        if (isnan_bits(b)) b = 0x3FF0000000000000ULL;
        fprintf(fi, "%lld\n", (long long)as_i64(b));
        fprintf(fe, "%.15g\n", from_bits(b));
    }
    fclose(fi); fclose(fe);
    /* strtod: textos aleatorios (1..25 algarismos, expoente -330..310) e de borda */
    snprintf(path, sizeof path, "%s/sd_in.txt", argv[3]);
    fi = fopen(path, "w");
    snprintf(path, sizeof path, "%s/sd_exp.txt", argv[3]);
    fe = fopen(path, "w");
    const char *fixed[] = {"0", "-0", "0.0", "1e-400", "1e400", "2.4703282292062327e-324", "2.4703282292062328e-324",
        "4.9406564584124654e-324", "2.2250738585072011e-308", "2.2250738585072014e-308", "1.7976931348623157e308",
        "1.7976931348623158e308", "9007199254740993", "9007199254740995", "0.1", "0.2", "123.456e-7", "  42  ", "+3.5", "-.5e3"};
    for (size_t i = 0; i < sizeof fixed / sizeof fixed[0]; i++) {
        double d = strtod(fixed[i], 0); uint64_t b; memcpy(&b, &d, 8);
        fprintf(fi, "%s\n", fixed[i]); fprintf(fe, "%lld\n", (long long)as_i64(b));
    }
    for (long i = 0; i < n; i++) {
        int nd = 1 + (int)(rnd() % 25);
        char t[128]; int p = 0;
        if (rnd() & 1) t[p++] = '-';
        for (int k = 0; k < nd; k++) t[p++] = (char)('0' + (int)(rnd() % 10));
        if (rnd() % 3 == 0) {
            int dot = (int)(rnd() % (nd + 1));
            memmove(t + dot + 1 + (t[0] == '-'), t + dot + (t[0] == '-'), (size_t)(p - dot - (t[0] == '-')));
            t[dot + (t[0] == '-')] = '.'; p++;
        }
        t[p] = 0;
        if (rnd() % 2) {
            int e = (int)(rnd() % 661) - 330;
            p += sprintf(t + p, "e%d", e);
        }
        double d = strtod(t, 0); uint64_t b; memcpy(&b, &d, 8);
        fprintf(fi, "%s\n", t); fprintf(fe, "%lld\n", (long long)as_i64(b));
    }
    fclose(fi); fclose(fe);
    return 0;
}
