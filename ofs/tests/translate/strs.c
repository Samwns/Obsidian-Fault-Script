#include <stdio.h>

int minha_strlen(const char *s) {
    const char *p = s;
    while (*p) {
        p++;
    }
    return (int)(p - s);
}

int meu_strcmp(const char *a, const char *b) {
    while (*a && *a == *b) {
        a++;
        b++;
    }
    return (unsigned char)*a - (unsigned char)*b;
}

int main(void) {
    printf("%d\n", minha_strlen("ola mundo"));
    printf("%d\n", meu_strcmp("abc", "abd") < 0);
    printf("%d\n", meu_strcmp("abc", "abc"));
    return 0;
}
