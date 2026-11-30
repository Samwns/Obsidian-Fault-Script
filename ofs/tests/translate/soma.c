#include <stdio.h>

int soma(int *v, int n) {
    int i;
    int s = 0;
    for (i = 0; i < n; i++) {
        s += v[i];
    }
    return s;
}

int main(void) {
    int a[6] = {3, 1, 4, 1, 5, 9};
    int b[4];
    int i;
    for (i = 0; i < 4; i++) {
        b[i] = i * i;
    }
    printf("soma a = %d\n", soma(a, 6));
    printf("soma b = %d\n", soma(b, 4));
    return 0;
}
