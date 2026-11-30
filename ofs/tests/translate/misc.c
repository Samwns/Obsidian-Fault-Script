#include <stdio.h>

#define N 5
#define DOBRO (2 * N)

enum Cor { VERM, VERDE = 5, AZUL };

int contador = 0;
static unsigned int semente = 7u;

int tern(int x) {
    return x > 3 ? x * 2 : x - 1;
}

unsigned int avanca(void) {
    semente = semente * 1103515245u + 12345u;
    return semente % 100u;
}

int conta(const char *s) {
    int n = 0;
    char c;
    while ((c = *s++) != '\0') {
        n++;
    }
    return n;
}

int main(void) {
    int a[N];
    int i = 0;
    int b[3] = {10, 20, 30};
    unsigned int u = 0;
    unsigned char ch = 250;
    int sz = sizeof(int) + sizeof(b);
    for (i = 0; i < N; i++) {
        a[i] = i * DOBRO;
    }
    i = 0;
    printf("%d\n", a[i++]);
    printf("%d %d\n", a[i++], i);
    u = u - 1;
    printf("u = %u\n", u);
    ch = ch + 10;
    printf("ch = %d\n", (int)ch);
    printf("cores %d %d %d\n", VERM, VERDE, AZUL);
    printf("tern %d %d\n", tern(5), tern(2));
    contador += 3;
    contador++;
    printf("contador = %d sz = %d\n", contador, sz);
    printf("conta = %d\n", conta("abcdef"));
    printf("rand = %u %u\n", avanca(), avanca());
    printf("b = %d %d\n", b[0], b[2]);
    return 0;
}
