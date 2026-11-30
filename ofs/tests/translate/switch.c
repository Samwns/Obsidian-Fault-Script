#include <stdio.h>

const char *nome(int d) {
    switch (d) {
        case 1: return "um";
        case 2: return "dois";
        default: return "outro";
    }
}

int classe(int c) {
    int r = 0;
    switch (c) {
        case 0:
        case 1:
            r = 10;
            break;
        case 2:
            r = 20;
            break;
        default:
            r = -1;
    }
    return r;
}

int main(void) {
    int i;
    for (i = 0; i < 4; i++) {
        printf("%d: %d\n", i, classe(i));
    }
    printf("%s %s\n", nome(1), nome(9));
    return 0;
}
