#include <stdio.h>
#include <string.h>

int main(void) {
    const char *msg = "ola, C!";
    int n = (int)strlen(msg);
    printf("tamanho = %d\n", n);
    printf("%s\n", msg);
    printf("%c%c\n", msg[0], msg[1]);
    return 0;
}
