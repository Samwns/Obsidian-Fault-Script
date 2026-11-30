#include <stdio.h>

int main(void) {
    int i;
    int total = 0;
    for (i = 0; i < 20; i++) {
        if (i % 3 == 0) {
            continue;
        }
        if (i > 14) {
            break;
        }
        total += i;
    }
    printf("total = %d, parou em %d\n", total, i);
    for (int k = 0; k < 3; k++) {
        printf("k = %d\n", k);
    }
    return 0;
}
