#include <stdio.h>

struct ponto {
    int x;
    int y;
};

struct ponto soma_pontos(struct ponto a, struct ponto b) {
    struct ponto r;
    r.x = a.x + b.x;
    r.y = a.y + b.y;
    return r;
}

int distancia2(struct ponto p) {
    return p.x * p.x + p.y * p.y;
}

int main(void) {
    struct ponto p = {3, 4};
    struct ponto q = {10, -2};
    struct ponto r = soma_pontos(p, q);
    printf("r = (%d, %d)\n", r.x, r.y);
    printf("d2 = %d\n", distancia2(p));
    printf("p ainda = (%d, %d)\n", p.x, p.y);
    return 0;
}
