#include <stdio.h>
#include <stdlib.h>

struct ponto {
    int x;
    int y;
};

void move(struct ponto *p, int dx) {
    p->x += dx;
    p->y = p->y * 2;
}

int soma(struct ponto *p) {
    return p->x + p->y;
}

int main(void) {
    struct ponto s = {3, 4};
    struct ponto *p = &s;
    printf("p: %d %d\n", p->x, p->y);
    move(&s, 10);
    printf("s: %d %d\n", s.x, s.y);
    printf("soma: %d\n", soma(p));
    struct ponto *q = malloc(sizeof(struct ponto));
    q->x = 7;
    q->y = 8;
    printf("q: %d %d\n", q->x, q->y);
    free(q);
    return 0;
}
