#include <stdio.h>

typedef struct {
    int w;
    int h;
} Retangulo;

int area(Retangulo r) {
    return r.w * r.h;
}

int fat(int n) {
    if (n <= 1) return 1;
    return n * fat(n - 1);
}

void saudacao(const char *nome) {
    printf("ola, %s\n", nome);
}

int main(void) {
    return 0;
}
