/* cabecalho de teste do leitor proprio (cread.ofs): guarda, #if/#elif
   aninhado, defined() e __has_include; so constantes (o teste nao linka C) */
#ifndef XENOLITH_OWN_PP_H
#define XENOLITH_OWN_PP_H
#define XOWN_BASE 7
#if defined(XOWN_BASE) && XOWN_BASE > 5
#  if XOWN_BASE == 7
#    define XOWN_ESCOLHA 70
#  else
#    define XOWN_ESCOLHA 0
#  endif
#elif 1
#  define XOWN_ESCOLHA 1
#else
#  define XOWN_ESCOLHA 2
#endif
#if __has_include(<stdio.h>)
#  define XOWN_TEM_STDIO 1
#else
#  define XOWN_TEM_STDIO 0
#endif
#endif
