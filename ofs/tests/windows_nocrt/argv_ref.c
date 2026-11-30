/* Oraculo do argv do teste windows_nocrt: o CommandLineToArgvW do sistema (shell32) sobre a mesma
 * linha de comando. Imprime a contagem e cada argumento em UTF-8, uma linha por argumento. Compilado
 * com x86_64-w64-mingw32-gcc so para o teste (nao faz parte do runtime). */
#include <windows.h>
#include <shellapi.h>
#include <stdio.h>

int main(void) {
    int n = 0, i;
    LPWSTR *a = CommandLineToArgvW(GetCommandLineW(), &n);
    if (!a) return 1;
    printf("%d\n", n - 1);
    for (i = 1; i < n; i++) {
        char buf[4096];
        int len = WideCharToMultiByte(CP_UTF8, 0, a[i], -1, buf, sizeof buf, NULL, NULL);
        if (len <= 0) return 2;
        fwrite(buf, 1, (size_t)len - 1, stdout);
        fputc('\n', stdout);
    }
    LocalFree(a);
    return 0;
}
