#include <stdio.h>

void bubble(int v[], int n) {
    int i, j, t;
    for (i = 0; i < n - 1; i++) {
        for (j = 0; j < n - 1 - i; j++) {
            if (v[j] > v[j + 1]) {
                t = v[j];
                v[j] = v[j + 1];
                v[j + 1] = t;
            }
        }
    }
}

void insertion(int v[], int n) {
    int i, j, chave;
    for (i = 1; i < n; i++) {
        chave = v[i];
        j = i - 1;
        while (j >= 0 && v[j] > chave) {
            v[j + 1] = v[j];
            j--;
        }
        v[j + 1] = chave;
    }
}

int main(void) {
    int a[7] = {9, 3, 7, 1, 8, 2, 5};
    int b[5] = {4, 2, 6, 1, 3};
    int i;
    bubble(a, 7);
    insertion(b, 5);
    for (i = 0; i < 7; i++) printf("%d ", a[i]);
    printf("\n");
    for (i = 0; i < 5; i++) printf("%d ", b[i]);
    printf("\n");
    return 0;
}
