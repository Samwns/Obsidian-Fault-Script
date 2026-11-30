#include <stdio.h>

/* funcoes que o tradutor nao cobre: o resto do arquivo continua traduzido */

union dado {
    int i;
    float f;
};

int com_goto(int n) {
    if (n > 2) goto fim;
    n = n * 3;
fim:
    return n;
}

int varia(int n, ...) {
    return n;
}

int soma(int a, int b) {
    return a + b;
}

int main(void) {
    printf("%d\n", soma(2, 3));
    printf("%d\n", soma(10, -4));
    return 0;
}
