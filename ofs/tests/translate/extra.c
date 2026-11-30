#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct vetor {
    double x;
    double y;
};

struct corpo {
    int id;
    struct vetor pos;
};

struct corpo mundo;

double comprimento2(struct vetor v) {
    return v.x * v.x + v.y * v.y;
}

int escolhe(int a, int b) {
    return a > b ? a : b;
}

int main(void) {
    int *v;
    int n = 4;
    int i;
    int x = 3;
    char buf[32];
    struct vetor w;
    int total = 0;
    printf("tamanho struct = %d\n", (int)sizeof(struct vetor));
    v = (int *)malloc(n * sizeof(int));
    for (i = 0; i < n; i++) {
        v[i] = escolhe(i, 2);
    }
    for (i = 0; i < n; i++) {
        total += v[i];
    }
    free(v);
    printf("total = %d\n", total);
    w.x = 1.5;
    w.y = 2.0;
    printf("comp2 = %.2f\n", comprimento2(w));
    mundo.id = 7;
    mundo.pos.x = 3.0;
    mundo.pos.y = 4.0;
    printf("mundo %d %.1f\n", mundo.id, comprimento2(mundo.pos));
    while (x--) {
        printf("x = %d\n", x);
    }
    strcpy(buf, "texto");
    printf("buf = %s (%d)\n", buf, (int)strlen(buf));
    do {
        total--;
        if (total < 5) {
            break;
        }
    } while (total > 0);
    printf("final = %d\n", total);
    total = total > 3 ? 100 : 200;
    printf("ternario = %d\n", total);
    return 0;
}
