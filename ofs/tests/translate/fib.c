#include <stdio.h>

static long fib(int n) {
    if (n < 2) return n;
    return fib(n - 1) + fib(n - 2);
}

int main(void) {
    int i;
    for (i = 0; i < 15; i++) {
        printf("fib(%d) = %ld\n", i, fib(i));
    }
    return 0;
}
