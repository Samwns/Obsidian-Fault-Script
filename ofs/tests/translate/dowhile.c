#include <stdio.h>

int main(void) {
    int n = 5;
    int soma = 0;
    do {
        soma += n;
        n--;
    } while (n > 0);
    printf("soma = %d\n", soma);
    do {
        n++;
        if (n == 2) continue;
        printf("n = %d\n", n);
    } while (n < 4);
    return 0;
}
