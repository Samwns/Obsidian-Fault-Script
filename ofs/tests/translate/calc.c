#include <stdio.h>

static const char *pos;

static int numero(void) {
    int v = 0;
    while (*pos >= '0' && *pos <= '9') {
        v = v * 10 + (*pos - '0');
        pos++;
    }
    return v;
}

static int expr(void);

static int fator(void) {
    int v;
    if (*pos == '(') {
        pos++;
        v = expr();
        pos++;
        return v;
    }
    return numero();
}

static int termo(void) {
    int v = fator();
    while (*pos == '*' || *pos == '/') {
        char op = *pos;
        pos++;
        if (op == '*') v = v * fator();
        else v = v / fator();
    }
    return v;
}

static int expr(void) {
    int v = termo();
    while (*pos == '+' || *pos == '-') {
        char op = *pos;
        pos++;
        if (op == '+') v = v + termo();
        else v = v - termo();
    }
    return v;
}

int avalia(const char *s) {
    pos = s;
    return expr();
}

int main(void) {
    printf("%d\n", avalia("2+3*4"));
    printf("%d\n", avalia("10-4/2"));
    printf("%d\n", avalia("7*6"));
    return 0;
}
