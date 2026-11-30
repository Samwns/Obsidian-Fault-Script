/* cabecalho local de teste do xenolith: #define numericos, enum e declaracoes
   de funcoes que existem na libc (o teste nao tem C proprio para linkar) */
#ifndef XENOLITH_LOCAL_H
#define XENOLITH_LOCAL_H
#include <stddef.h>

#define XL_LIMITE 42
#define XL_RAZAO 0.5
#define XL_MASCARA (1 << 4)

enum xl_cor { XL_VERDE, XL_AZUL = 7, XL_VERMELHO };

int abs(int v);
long labs(long v);
size_t strlen(const char *s);

#endif
