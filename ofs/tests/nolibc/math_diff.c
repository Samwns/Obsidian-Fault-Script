/* confere a saida de math_diff.ofs contra a glibc: entrada "nome xbits ybits rbits" por linha.
 * Recalcula a glibc sobre as mesmas entradas e mede a distancia em ulps. Saida: uma linha por
 * funcao; sai com 1 se alguma distancia passar de 1 ulp (ou aparecer NaN onde a glibc nao tem). */
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <math.h>
#include <stdlib.h>
static double dbl(uint64_t b) { double d; memcpy(&d, &b, 8); return d; }
static int64_t ord(uint64_t b) { return (b >> 63) ? -(int64_t)(b & 0x7fffffffffffffffULL) : (int64_t)b; }
static int isnan_bits(uint64_t b) { return (b & 0x7fffffffffffffffULL) > 0x7ff0000000000000ULL; }
typedef struct { const char *name; long n, igual, um, mais, nanx; long pior; } st_t;
static st_t S[16]; static int ns = 0;
static st_t *get(const char *name) {
    for (int i = 0; i < ns; i++) if (!strcmp(S[i].name, name)) return &S[i];
    S[ns].name = strdup(name); S[ns].n = S[ns].igual = S[ns].um = S[ns].mais = S[ns].nanx = S[ns].pior = 0; return &S[ns++];
}
int main(void) {
    char name[32]; unsigned long long xb, yb, rb; int bad = 0; long lines = 0;
    while (scanf("%31s %llx %llx %llx", name, &xb, &yb, &rb) == 4) {
        double x = dbl(xb), y = dbl(yb), g;
        lines++;
        if (!strcmp(name, "exp") || !strcmp(name, "exp_wide")) g = exp(x);
        else if (!strcmp(name, "log")) g = log(x);
        else if (!strcmp(name, "pow") || !strcmp(name, "pow_int")) g = pow(x, y);
        else if (!strcmp(name, "sin") || !strcmp(name, "sin_big")) g = sin(x);
        else if (!strcmp(name, "cos") || !strcmp(name, "cos_small")) g = cos(x);
        else if (!strcmp(name, "tan") || !strcmp(name, "tan_small")) g = tan(x);
        else { fprintf(stderr, "funcao desconhecida: %s\n", name); return 2; }
        st_t *s = get(name); s->n++;
        uint64_t gb; memcpy(&gb, &g, 8);
        if (isnan_bits(gb) || isnan_bits(rb)) { if (isnan_bits(gb) && isnan_bits(rb)) s->igual++; else { s->nanx++; bad = 1; } continue; }
        if (gb == rb) { s->igual++; continue; }
        int64_t d = ord(rb) - ord(gb); if (d < 0) d = -d;
        if (d == 1) s->um++; else { s->mais++; bad = 1; }
        if (d > s->pior) s->pior = d;
    }
    for (int i = 0; i < ns; i++) {
        st_t *s = &S[i];
        printf("%-10s n=%ld igual=%ld 1ulp=%ld >1ulp=%ld nan_diff=%ld pior=%ld\n", s->name, s->n, s->igual, s->um, s->mais, s->nanx, s->pior);
    }
    if (lines == 0) { printf("sem linhas\n"); return 1; }
    printf("math: %s\n", bad ? "FALHA (mais de 1 ulp)" : "ok (ate 1 ulp da glibc)");
    return bad;
}
