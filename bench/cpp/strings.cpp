#include <cstdio>
#include <cstdlib>
#include <cstring>
/* Concatenação que copia os dois lados a cada passo (como o OFS e o Go), com o
   tamanho carregado junto: sem strlen por passo. */
struct Str { char *p; size_t n; };
static Str cat(Str a, const char *b, size_t m) {
    char *r = static_cast<char *>(std::malloc(a.n + m + 1));
    std::memcpy(r, a.p, a.n);
    std::memcpy(r + a.n, b, m + 1);
    std::free(a.p);
    return Str{r, a.n + m};
}
int main() {
    Str chunk{static_cast<char *>(std::malloc(1)), 0}; chunk.p[0] = 0;
    for (int k = 0; k < 64; k++) chunk = cat(chunk, "abcdefghijklmnop", 16);
    Str s{static_cast<char *>(std::malloc(1)), 0}; s.p[0] = 0;
    for (int j = 0; j < 1024; j++) s = cat(s, chunk.p, chunk.n);
    long n = (long)s.n, h = 0;
    for (long i = 0; i < n; i++) h = (h * 31 + (unsigned char)s.p[i]) % 1000003;
    std::printf("%ld\n%ld\n", n, h);
    return 0;
}
