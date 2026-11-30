#!/usr/bin/env bash
# Testes do `attach {xenolith:...}` (X1) que nao cabem no regress: cache de
# cabecalhos (o clang so roda no primeiro build), falta do clang com dica,
# cabecalho inexistente, aviso de extern conflitante sem OFS_STRICT_FAULT,
# invalidacao por mtime do cabecalho e a contagem do OFS_VERBOSE.
#   OFSCC_BIN=<ofscc>  (padrao: ofs/dist/ofscc)
# Nao roda no suite.sh: rode separado (bash ofs/tests/xenolith/run.sh).
set -uo pipefail
ulimit -v 4194304
cd "$(dirname "$0")"
HERE="$(pwd)"
ROOT="$(cd ../../.. && pwd)"
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib" NO_COLOR=1 OFS_PROGRESS=plain
export OFS_SEMI="${OFS_SEMI:-off}"
OFSCC="${OFSCC_BIN:-$ROOT/ofs/dist/ofscc}"
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-xenolith-XXXXXX")"
trap 'rm -rf "$T"' EXIT
FAILED=0
fail() { echo "FAIL: $*"; FAILED=$((FAILED + 1)); }
ok() { echo "ok: $*"; }

# o cache e o clang do teste: nunca o do usuario
export OFS_XENOLITH_CACHE="$T/cache"
unset OFS_XENOLITH_CFLAGS OFS_XENOLITH_CLANG OFSCC_TARGET OFS_STRICT_FAULT OFS_VERBOSE OFS_XENOLITH_INCDIRS
# os casos 1 a 7 testam o caminho do clang; o leitor proprio (cread.ofs) tem a secao 8
export OFS_XENOLITH_READER=clang

# clang de mentira: conta as chamadas e depois roda o clang de verdade
REAL_CLANG="$(command -v clang || true)"
if [ -z "$REAL_CLANG" ]; then echo "xenolith: clang ausente, testes pulados"; exit 0; fi
COUNT="$T/count.txt"; : > "$COUNT"
cat > "$T/clang_shim.sh" <<SHIM
#!/usr/bin/env bash
echo x >> "$COUNT"
exec "$REAL_CLANG" "\$@"
SHIM
chmod +x "$T/clang_shim.sh"

# 1. primeiro build roda o clang; o segundo nao (cache por cabecalho)
cat > "$T/hello.ofs" <<'EOF'
//! claim rift
#attach {xenolith:stdio.h}

core main() {
    puts("cache ok");
}
EOF
out1="$(cd "$T" && OFS_XENOLITH_CLANG="$T/clang_shim.sh" OFSCC_MODE=run OFSCC_INPUT=hello.ofs timeout 60 "$OFSCC" 2>&1)"; rc1=$?
n1=$(wc -l < "$COUNT")
out2="$(cd "$T" && OFS_XENOLITH_CLANG="$T/clang_shim.sh" OFSCC_MODE=run OFSCC_INPUT=hello.ofs timeout 60 "$OFSCC" 2>&1)"; rc2=$?
n2=$(wc -l < "$COUNT")
if [ "$rc1" -ne 0 ] || [ "$rc2" -ne 0 ] || [ "$out1" != "cache ok" ] || [ "$out2" != "cache ok" ]; then
  fail "cache: saida ou rc (rc=$rc1/$rc2): $out1 | $out2"
elif [ "$n1" -lt 1 ] || [ "$n2" -ne "$n1" ]; then
  fail "cache: o segundo build chamou o clang de novo (antes $n1, depois $n2)"
else
  ok "cache: clang chamado $n1 vez(es) no primeiro build e nenhuma no segundo"
fi

# 2. o clang faz parte da chave: outro caminho para o clang e outro cache, e
#    o resultado e o mesmo (o clang de verdade, sem o shim)
out3="$(cd "$T" && OFS_XENOLITH_CLANG="$REAL_CLANG" OFSCC_MODE=run OFSCC_INPUT=hello.ofs timeout 60 "$OFSCC" 2>&1)"; rc3=$?
if [ "$rc3" -eq 0 ] && [ "$out3" = "cache ok" ]; then
  ok "outro clang: cache proprio e mesma saida"
else
  fail "outro clang: rc=$rc3 $out3"
fi

# 3. sem clang e sem cache: erro claro com a dica
rm -rf "$T/cache2"
out4="$(cd "$T" && OFS_XENOLITH_CACHE="$T/cache2" OFS_XENOLITH_CLANG=/nao/existe/clang OFSCC_MODE=check OFSCC_INPUT=hello.ofs timeout 60 "$OFSCC" 2>&1)"; rc4=$?
if [ "$rc4" -ne 0 ] && grep -q "clang nao encontrado" <<<"$out4" && grep -q "OFS_XENOLITH_CLANG" <<<"$out4"; then
  ok "sem clang: erro com a dica (rc=$rc4)"
else
  fail "sem clang: mensagem inesperada (rc=$rc4)"; echo "$out4" | tail -4
fi

# 4. cabecalho local inexistente: erro com o caminho procurado
printf '//! claim rift\n#attach {xenolith:./nao_existe.h}\ncore main() { echo(1); }\n' > "$T/local_missing.ofs"
out5="$(cd "$T" && OFSCC_MODE=check OFSCC_INPUT=local_missing.ofs timeout 60 "$OFSCC" 2>&1)"; rc5=$?
if [ "$rc5" -ne 0 ] && grep -q "cabecalho './nao_existe.h' nao encontrado" <<<"$out5"; then
  ok "cabecalho local ausente: erro claro"
else
  fail "cabecalho local ausente: rc=$rc5"; echo "$out5" | tail -3
fi

# 5. local valido, e uma mudanca no cabecalho (mtime/tamanho) refaz o cache
printf '#define XT_VALOR 5\nint abs(int v);\n' > "$T/meu.h"
printf '//! claim rift\n#attach {xenolith:./meu.h}\ncore main() { echo(XT_VALOR); echo(abs(0 - 9)); }\n' > "$T/local_ok.ofs"
: > "$COUNT"
out6="$(cd "$T" && OFS_XENOLITH_CLANG="$T/clang_shim.sh" OFSCC_MODE=run OFSCC_INPUT=local_ok.ofs timeout 60 "$OFSCC" 2>&1)"; rc6=$?
a=$(wc -l < "$COUNT")
printf '#define XT_VALOR 5\n#define XT_OUTRO 1\nint abs(int v);\n' > "$T/meu.h"
out7="$(cd "$T" && OFS_XENOLITH_CLANG="$T/clang_shim.sh" OFSCC_MODE=run OFSCC_INPUT=local_ok.ofs timeout 60 "$OFSCC" 2>&1)"; rc7=$?
b=$(wc -l < "$COUNT")
if [ "$rc6" -eq 0 ] && [ "$out6" = "$(printf '5\n9')" ] && [ "$rc7" -eq 0 ] && [ "$b" -gt "$a" ]; then
  ok "cabecalho local: valores certos e cache refeito ao mudar o arquivo"
else
  fail "cabecalho local (rc=$rc6/$rc7, clang $a->$b): $out6 | $out7"
fi

# 6. extern conflitante com um xenolith: aviso sem OFS_STRICT_FAULT, erro com ele
cat > "$T/aviso.ofs" <<'EOF'
//! claim rift
#attach {xenolith:stdio.h}
extern vein puts(s: obsidian) -> stone
core main() { puts("x"); }
EOF
out8="$(cd "$T" && OFSCC_MODE=check OFSCC_INPUT=aviso.ofs timeout 60 "$OFSCC" 2>&1)"; rc8=$?
if [ "$rc8" -eq 0 ] && grep -q "AVISO DE EXTERN" <<<"$out8" && grep -q "viram erro em 2027-03-16" <<<"$out8"; then
  ok "extern conflitante: aviso sem OFS_STRICT_FAULT (rc 0)"
else
  fail "extern conflitante sem estrito: rc=$rc8"; echo "$out8" | tail -3
fi
out9="$(cd "$T" && OFS_STRICT_FAULT=1 OFSCC_MODE=check OFSCC_INPUT=aviso.ofs timeout 60 "$OFSCC" 2>&1)"; rc9=$?
if [ "$rc9" -ne 0 ] && grep -q "ERRO DE EXTERN" <<<"$out9"; then
  ok "extern conflitante: erro com OFS_STRICT_FAULT=1"
else
  fail "extern conflitante estrito: rc=$rc9"
fi

# 7. OFS_VERBOSE conta o que entrou e o que foi pulado (stderr)
out10="$(cd "$T" && OFS_VERBOSE=1 OFSCC_MODE=check OFSCC_INPUT=hello.ofs timeout 60 "$OFSCC" 2>&1 >/dev/null)"
if grep -q "xenolith stdio.h: 1 declaracao(oes) em uso" <<<"$out10" && grep -q "funcao(oes) fora do mapeamento" <<<"$out10"; then
  ok "OFS_VERBOSE: contagem de declaracoes e de puladas"
else
  fail "OFS_VERBOSE: contagem ausente"; echo "$out10" | tail -3
fi

# 8. leitor proprio (OFS_XENOLITH_READER=own): sem clang, sem chamar clang
export OFS_XENOLITH_READER=own
out11="$(cd "$T" && OFS_XENOLITH_CLANG=/nao/existe/clang OFS_XENOLITH_CACHE="$T/c11" OFSCC_MODE=run OFSCC_INPUT=hello.ofs timeout 60 "$OFSCC" 2>&1)"; rc11=$?
if [ "$rc11" -eq 0 ] && [ "$out11" = "cache ok" ]; then
  ok "own sem clang instalado: stdio.h funciona"
else
  fail "own sem clang (rc=$rc11): $out11"
fi
: > "$COUNT"
out12="$(cd "$T" && OFS_XENOLITH_CLANG="$T/clang_shim.sh" OFS_XENOLITH_CACHE="$T/c12" OFSCC_MODE=check OFSCC_INPUT=hello.ofs timeout 60 "$OFSCC" 2>&1)"; rc12=$?
if [ "$rc12" -eq 0 ] && [ "$(wc -l < "$COUNT")" -eq 0 ]; then
  ok "own: cache frio sem chamar o clang"
else
  fail "own chamou o clang (rc=$rc12, chamadas=$(wc -l < "$COUNT"))"
fi
printf '//! claim rift\n#attach {xenolith:nao_existe_h.h}\ncore main() { echo(1); }\n' > "$T/nao_tem.ofs"
out13="$(cd "$T" && OFS_XENOLITH_READER=own OFS_XENOLITH_CACHE="$T/c13" OFSCC_MODE=check OFSCC_INPUT=nao_tem.ofs timeout 60 "$OFSCC" 2>&1)"; rc13=$?
if [ "$rc13" -ne 0 ] && grep -q "leitor proprio" <<<"$out13" && grep -q "nao_existe_h.h' nao encontrado" <<<"$out13"; then
  ok "own: cabecalho inexistente com erro claro"
else
  fail "own: erro ausente (rc=$rc13)"; echo "$out13" | tail -3
fi
out14="$(cd "$T" && OFS_XENOLITH_READER=own OFSCC_TARGET=android OFS_XENOLITH_CACHE="$T/c14" OFSCC_MODE=check OFSCC_INPUT=hello.ofs timeout 60 "$OFSCC" 2>&1)"; rc14=$?
if [ "$rc14" -ne 0 ] && grep -q "so os cabecalhos do host" <<<"$out14"; then
  ok "own: alvo que nao e o host recusa com a dica do clang"
else
  fail "own: alvo nao-host (rc=$rc14)"; echo "$out14" | tail -3
fi
out15="$(cd "$T" && OFS_XENOLITH_READER=auto OFS_XENOLITH_CLANG=/nao/existe/clang OFS_XENOLITH_CACHE="$T/c15" OFSCC_MODE=run OFSCC_INPUT=hello.ofs timeout 60 "$OFSCC" 2>&1)"; rc15=$?
if [ "$rc15" -eq 0 ] && [ "$out15" = "cache ok" ]; then
  ok "auto sem clang: usa o leitor proprio"
else
  fail "auto sem clang (rc=$rc15): $out15"
fi
mkdir -p "$T/inc"; printf 'int minha_sys_fn(int a);\n#define MINHA_CONST 42\n' > "$T/inc/minha_sys.h"
printf '//! claim rift\n#attach {xenolith:minha_sys.h}\ncore main() { echo(MINHA_CONST); }\n' > "$T/incdirs.ofs"
out16="$(cd "$T" && OFS_XENOLITH_INCDIRS="$T/inc" OFS_XENOLITH_READER=own OFS_XENOLITH_CACHE="$T/c16" OFSCC_MODE=run OFSCC_INPUT=incdirs.ofs timeout 60 "$OFSCC" 2>&1)"; rc16=$?
if [ "$rc16" -eq 0 ] && [ "$out16" = "42" ]; then
  ok "own: OFS_XENOLITH_INCDIRS substitui as pastas de sistema"
else
  fail "own: OFS_XENOLITH_INCDIRS (rc=$rc16): $out16"
fi

# 9. preprocessador: guarda de inclusao, #if/#elif, defined(), ## e #,
#    __has_include e declaracao gerada por macro (conferida no texto do cache)
cat > "$T/pp.h" <<'PPEOF'
#ifndef PP_TESTE_H
#define PP_TESTE_H
#define CAT(a, b) a ## b
#define STR(x) #x
#define XY 7
#define DECL(n) extern int n ## _get(int a);
#if defined(XY) && XY > 5
#  if XY == 7
#    define SEVEN 7
#  else
#    define SEVEN 0
#  endif
#elif 1
#  define SEVEN 1
#else
#  define SEVEN 2
#endif
#if __has_include(<stdio.h>) && !defined(NAO_EXISTE)
#  define TEM_STDIO 1
#endif
DECL(foo)
extern int ppf(int a);
#endif
PPEOF
printf '#include "pp.h"\n#include "pp.h"\n' > "$T/pp_main.h"
printf '//! claim rift\n#attach {xenolith:./pp_main.h}\ncore main() { echo(SEVEN); }\n' > "$T/pp_use.ofs"
rm -rf "$T/c17"; out17="$(cd "$T" && OFS_XENOLITH_READER=own OFS_XENOLITH_CACHE="$T/c17" OFSCC_MODE=run OFSCC_INPUT=pp_use.ofs timeout 60 "$OFSCC" 2>&1)"; rc17=$?
cf17="$(ls "$T/c17"/xen_*.ofs 2>/dev/null | head -1)"
if [ "$rc17" -eq 0 ] && [ "$out17" = "7" ] && [ -n "$cf17" ] && grep -q "^const SEVEN: stone = 7$" "$cf17" &&
   grep -q "^const TEM_STDIO: stone = 1$" "$cf17" && grep -q "^extern vein foo_get(a0: i32) -> i32$" "$cf17" &&
   [ "$(grep -c '^extern vein ppf(' "$cf17")" -eq 1 ]; then
  ok "preprocessador: guarda, #if/#elif, defined, ## e # e __has_include"
else
  fail "preprocessador (rc=$rc17): $out17"; [ -n "$cf17" ] && grep -v "^//" "$cf17" | head -12
fi

# 10. os mesmos cabecalhos pelos dois leitores: o cache tem de ser igual, a menos
#     da ordem das constantes de #define (o clang nao a publica em ordem)
if [ -n "$REAL_CLANG" ]; then
  LISTA="stdio.h stdlib.h string.h unistd.h dlfcn.h time.h fcntl.h errno.h ctype.h stdint.h signal.h sys/stat.h sys/socket.h pthread.h math.h"
  for H in $LISTA; do
    N=$(echo "$H" | tr '/.' '__')
    printf '//! claim rift\n#attach {xenolith:%s}\ncore main() { }\n' "$H" > "$T/cmp_$N.ofs"
    ( cd "$T" && OFS_XENOLITH_READER=own OFS_XENOLITH_CACHE="$T/cmp_own_$N" OFSCC_MODE=check OFSCC_INPUT="cmp_$N.ofs" timeout 120 "$OFSCC" >/dev/null 2>&1 ); ro=$?
    ( cd "$T" && OFS_XENOLITH_READER=clang OFS_XENOLITH_CACHE="$T/cmp_clang_$N" OFSCC_MODE=check OFSCC_INPUT="cmp_$N.ofs" timeout 120 "$OFSCC" >/dev/null 2>&1 ); rc=$?
    fo="$(ls "$T/cmp_own_$N"/xen_*.ofs 2>/dev/null | head -1)"; fc="$(ls "$T/cmp_clang_$N"/xen_*.ofs 2>/dev/null | head -1)"
    if [ "$ro" -eq 0 ] && [ "$rc" -eq 0 ] && [ -n "$fo" ] && [ -n "$fc" ] && [ "$(sort "$fo")" = "$(sort "$fc")" ]; then
      ok "own = clang: $H"
    else
      fail "own != clang: $H (rc own=$ro clang=$rc)"
    fi
  done
else
  echo "skip: comparacao own x clang (clang ausente)"
fi


# 11. auto: o leitor proprio nao acha o cabecalho (OFS_XENOLITH_INCDIRS vazio) e o
#     clang le (o clang usa as pastas dele): aviso no modo verboso, saida certa
if [ -n "$REAL_CLANG" ]; then
  mkdir -p "$T/vazio"
  out18="$(cd "$T" && OFS_VERBOSE=1 OFS_XENOLITH_INCDIRS="$T/vazio" OFS_XENOLITH_READER=auto OFS_XENOLITH_CACHE="$T/c18" OFSCC_MODE=run OFSCC_INPUT=hello.ofs timeout 60 "$OFSCC" 2>&1)"; rc18=$?
  if [ "$rc18" -eq 0 ] && grep -q "usando clang" <<<"$out18" && grep -q "^cache ok$" <<<"$out18"; then
    ok "auto: cai para o clang quando o leitor proprio falha (aviso no verboso)"
  else
    fail "auto: fallback para o clang (rc=$rc18)"; echo "$out18" | tail -3
  fi
fi

# 12. leitor proprio com o host fingido (OFS_XENOLITH_HOST=android-aarch64): os predefinidos
#     do aarch64 e do bionic (__ANDROID_API__ 26, char sem sinal) valem sem clang, em qualquer PC
cat > "$T/plat.h" <<'PLEOF'
#ifndef PLAT_H
#define PLAT_H
#if defined(__aarch64__) && defined(__LP64__) && defined(__BIONIC__) && defined(__ANDROID__) && __ANDROID_API__ == 26
#define PLAT_ANDROID_A64 1
#endif
#if __CHAR_UNSIGNED__ == 1
#define PLAT_CHAR_U 1
#endif
extern int plat_fn(int a);
#endif
PLEOF
printf '#include "plat.h"\n' > "$T/plat_main.h"
printf '//! claim rift\n#attach {xenolith:./plat_main.h}\ncore main() { echo(PLAT_ANDROID_A64); }\n' > "$T/plat_use.ofs"
out21="$(cd "$T" && OFS_XENOLITH_HOST=android-aarch64 OFS_XENOLITH_READER=own OFS_XENOLITH_CACHE="$T/c21" OFSCC_MODE=run OFSCC_INPUT=plat_use.ofs timeout 60 "$OFSCC" 2>&1)"; rc21=$?
cf21="$(ls "$T/c21"/xen_*.ofs 2>/dev/null | head -1)"
if [ "$rc21" -eq 0 ] && [ "$out21" = "1" ] && [ -n "$cf21" ] && grep -q "^const PLAT_CHAR_U: stone = 1$" "$cf21" &&
   grep -q "^extern vein plat_fn(a0: i32) -> i32$" "$cf21"; then
  ok "own com host android-aarch64 fingido: predefinidos do aarch64 e do bionic"
else
  fail "own android-aarch64 (rc=$rc21): $out21"; [ -n "$cf21" ] && grep -v "^//" "$cf21" | head -8
fi
out22="$(cd "$T" && OFS_XENOLITH_HOST=linux-aarch64 OFS_XENOLITH_READER=own OFS_XENOLITH_CACHE="$T/c22" OFSCC_MODE=run OFSCC_INPUT=plat_use.ofs timeout 60 "$OFSCC" 2>&1)"; rc22=$?
if [ "$rc22" -ne 0 ] && grep -q "usando\|nao encontrado\|PLAT" <<<"$out22" || [ "$out22" != "1" ]; then
  ok "own com host linux-aarch64 fingido: sem __ANDROID__ o programa nao e o do android"
else
  fail "own linux-aarch64 deveria nao ser android (rc=$rc22): $out22"
fi

# 13. reserva: com o leitor e o clang falhando, os modulos da stdlib seguem com a reserva
#     (aviso no stderr, a conta certa); attach do usuario sem reserva continua erro
printf 'attach {chrono}\ncore main() { echo(chrono.fmt_duration(90061000)); }\n' > "$T/reserva.ofs"
out23="$(cd "$T" && OFS_XENOLITH_READER=clang OFS_XENOLITH_CLANG=/nao/existe/clang OFS_XENOLITH_CACHE="$T/c23" OFSCC_MODE=run OFSCC_INPUT=reserva.ofs timeout 60 "$OFSCC" 2>&1)"; rc23=$?
if [ "$rc23" -eq 0 ] && grep -q "AVISO DE XENOLITH" <<<"$out23" && grep -q "usando a reserva" <<<"$out23" && grep -q "^25h 01m 01s$" <<<"$out23"; then
  ok "reserva: chrono segue com time.h e unistd.h da reserva (aviso no stderr)"
else
  fail "reserva (rc=$rc23)"; echo "$out23" | tail -4
fi
printf '//! claim rift\n#attach {xenolith:nao_tem_reserva.h}\ncore main() { }\n' > "$T/sem_reserva.ofs"
out24="$(cd "$T" && OFS_XENOLITH_READER=clang OFS_XENOLITH_CLANG=/nao/existe/clang OFS_XENOLITH_CACHE="$T/c24" OFSCC_MODE=check OFSCC_INPUT=sem_reserva.ofs timeout 60 "$OFSCC" 2>&1)"; rc24=$?
if [ "$rc24" -ne 0 ] && grep -q "ERRO DE XENOLITH" <<<"$out24" && ! grep -q "usando a reserva" <<<"$out24"; then
  ok "sem reserva: attach do usuario continua erro (sem aviso de reserva)"
else
  fail "sem reserva deveria dar erro (rc=$rc24)"; echo "$out24" | tail -3
fi

# 14. NDK (opcional): o leitor proprio com host android-aarch64 e o clang do NDK (alvo android26)
#     geram o mesmo cache para os cabecalhos que os modulos da stdlib usam. Pula sem NDK.
NDKP="${OFS_XENOLITH_NDK:-${ANDROID_NDK_HOME:-${ANDROID_NDK:-}}}"
if [ -n "$NDKP" ] && [ -f "$NDKP/toolchains/llvm/prebuilt/linux-x86_64/sysroot/usr/include/stdio.h" ]; then
  SRN="$NDKP/toolchains/llvm/prebuilt/linux-x86_64/sysroot/usr/include"
  for H in stdio.h unistd.h sys/wait.h fcntl.h errno.h sys/socket.h dlfcn.h stdlib.h pthread.h \
           android/looper.h android/choreographer.h android/configuration.h android/log.h \
           sys/system_properties.h android/input.h aaudio/AAudio.h; do
    N=$(echo "$H" | tr '/.' '__')
    printf '//! claim rift\n#attach {xenolith:%s}\ncore main() { }\n' "$H" > "$T/ndk_$N.ofs"
    ( cd "$T" && OFS_XENOLITH_CLANG="$NDKP/toolchains/llvm/prebuilt/linux-x86_64/bin/clang" OFS_XENOLITH_READER=clang OFSCC_TARGET=android OFS_XENOLITH_CACHE="$T/ndk_clang_$N" OFSCC_MODE=check OFSCC_INPUT="ndk_$N.ofs" timeout 120 "$OFSCC" >/dev/null 2>&1 ); rc_c=$?
    ( cd "$T" && OFS_XENOLITH_HOST=android-aarch64 OFS_XENOLITH_INCDIRS="$SRN/aarch64-linux-android:$SRN" OFS_XENOLITH_READER=own OFS_XENOLITH_CACHE="$T/ndk_own_$N" OFSCC_MODE=check OFSCC_INPUT="ndk_$N.ofs" timeout 120 "$OFSCC" >/dev/null 2>&1 ); rc_o=$?
    fc="$(ls "$T/ndk_clang_$N"/xen_*.ofs 2>/dev/null | head -1)"; fo="$(ls "$T/ndk_own_$N"/xen_*.ofs 2>/dev/null | head -1)"
    # igualdade total, salvo nos cabecalhos com diferencas ja conhecidas (ver docs): retorno
    # size_t no bionic (o proprio usa u64, regra do Termux; o clang do NDK 29 da stone) e
    # enum de input.h (o proprio tambem emite as constantes). Nesses, valem os NOMES e os
    # PARAMETROS das funcoes, que e o que o callback e o `__` precisam.
    eq=0
    if [ -n "$fc" ] && [ -n "$fo" ] && [ "$(grep -v '^// puladas' "$fc" | sort)" = "$(grep -v '^// puladas' "$fo" | sort)" ]; then eq=1; fi
    case " stdlib.h pthread.h android/choreographer.h android/input.h aaudio/AAudio.h " in
      *" $H "*) if [ -n "$fc" ] && [ -n "$fo" ] && [ "$(grep '^extern vein' "$fc" | sed 's/ -> .*//' | sort)" = "$(grep '^extern vein' "$fo" | sed 's/ -> .*//' | sort)" ]; then eq=1; fi ;;
    esac
    if [ "$rc_c" -eq 0 ] && [ "$rc_o" -eq 0 ] && [ "$eq" -eq 1 ]; then
      ok "NDK: leitor proprio (android-aarch64) = clang do NDK: $H"
    else
      fail "NDK: leitor proprio != clang do NDK: $H (rc clang=$rc_c own=$rc_o)"
    fi
  done
else
  echo "skip: comparacao com o clang do NDK (defina OFS_XENOLITH_NDK ou ANDROID_NDK_HOME)"
fi

# 14. spawn.h (Termux sem clang): a reserva entra; o filtro ignora nomes so em comentario/string;
#     posix_spawn_file_actions_* sai como *stone (typedef de struct anonima)
printf 'attach {process}\ncore main() { }\n' > "$T/spawn_res.ofs"
out25="$(cd "$T" && OFS_XENOLITH_READER=clang OFS_XENOLITH_CLANG=/nao/existe/clang OFS_XENOLITH_CACHE="$T/c25" OFSCC_MODE=check OFSCC_INPUT=spawn_res.ofs timeout 60 "$OFSCC" 2>&1)"; rc25=$?
if [ "$rc25" -eq 0 ] && grep -q "usando a reserva" <<<"$out25"; then ok "reserva: spawn.h segue com a reserva (sem clang)"; else fail "reserva spawn.h (rc=$rc25)"; echo "$out25" | tail -3; fi
printf '#attach {xenolith:unistd.h}\n// getpid so no comentario\n/* getpid no bloco */\ncore main() {\n    echo("getpid na string");\n}\n' > "$T/filtro_a.ofs"
printf '#attach {xenolith:unistd.h}\ncore main() {\n    forge p: stone = getpid() as stone;\n    echo("ok");\n}\n' > "$T/filtro_b.ofs"
fa="$(cd "$T" && OFS_VERBOSE=1 OFS_XENOLITH_CACHE="$T/c26" OFSCC_MODE=ir OFSCC_INPUT=filtro_a.ofs OFSCC_C_OUT="$T/fa.ll" timeout 60 "$OFSCC" 2>&1 | grep "unistd" | head -1)"
fb="$(cd "$T" && OFS_VERBOSE=1 OFS_XENOLITH_CACHE="$T/c26" OFSCC_MODE=ir OFSCC_INPUT=filtro_b.ofs OFSCC_C_OUT="$T/fb.ll" timeout 60 "$OFSCC" 2>&1 | grep "unistd" | head -1)"
if grep -q ": 0 declaracao" <<<"$fa" && grep -q ": 1 declaracao" <<<"$fb"; then ok "filtro: nome so em comentario ou string nao conta como uso"; else fail "filtro de nomes (a: $fa / b: $fb)"; fi
printf '#attach {xenolith:spawn.h}\ncore main() { }\n' > "$T/spawn_map.ofs"
(cd "$T" && OFS_XENOLITH_CACHE="$T/c27" OFSCC_MODE=check OFSCC_INPUT=spawn_map.ofs timeout 60 "$OFSCC" >/dev/null 2>&1)
if grep -q "extern vein posix_spawn_file_actions_init(a0: \*stone)" "$T"/c27/*.ofs 2>/dev/null; then ok "spawn.h: posix_spawn_file_actions_init mapeado (*stone)"; else fail "spawn.h: file_actions sem mapeamento"; fi

# 15. cache frio com builds simultaneos: 4 programas diferentes que anexam os mesmos
#     cabecalhos ao mesmo tempo, num cache novo. Cada um tem de compilar e rodar com a
#     mesma saida que na serie (cache frio tambem), o cache tem de ter o mesmo conjunto
#     de arquivos (byte a byte) e nao pode sobrar temporario (.p<pid>., .tmp, .stamp...).
#     Rodada com o leitor proprio (padrao no host) e uma com o clang.
CONC="$T/conc"; mkdir -p "$CONC"
for I in 1 2 3 4; do
  case "$I" in
    1) ORD="stdio.h stdlib.h string.h" ;;
    2) ORD="string.h stdio.h unistd.h" ;;
    3) ORD="stdio.h unistd.h stdlib.h string.h errno.h" ;;
    4) ORD="stdio.h errno.h sys/socket.h dlfcn.h string.h" ;;
  esac
  { echo "//! claim rift"; for H in $ORD; do echo "#attach {xenolith:$H}"; done
    echo "core main() { puts(\"prog $I\"); echo(strlen(\"abc\") + $I); echo(EOF); }"; } > "$CONC/prog$I.ofs"
done
conc_run() { # conc_run <cache> <leitor> <saida-prefixo>: roda os 4 em paralelo, cache novo
  local cache="$1" rd="$2" pre="$3" i
  rm -rf "$cache"
  for i in 1 2 3 4; do
    ( cd "$CONC" && OFS_XENOLITH_READER="$rd" OFS_XENOLITH_CACHE="$cache" OFSCC_MODE=run OFSCC_INPUT="prog$i.ofs" timeout 120 "$OFSCC" > "$pre.$i.out" 2>&1; echo $? > "$pre.$i.rc" ) &
  done
  wait
}
conc_serial() { # conc_serial <cache> <leitor> <saida-prefixo>
  local cache="$1" rd="$2" pre="$3" i
  rm -rf "$cache"
  for i in 1 2 3 4; do
    ( cd "$CONC" && OFS_XENOLITH_READER="$rd" OFS_XENOLITH_CACHE="$cache" OFSCC_MODE=run OFSCC_INPUT="prog$i.ofs" timeout 120 "$OFSCC" > "$pre.$i.out" 2>&1; echo $? > "$pre.$i.rc" )
  done
}
for RD in own clang; do
  if [ "$RD" = clang ] && [ -z "$REAL_CLANG" ]; then echo "skip: builds simultaneos com o clang (clang ausente)"; continue; fi
  conc_serial "$CONC/serie_$RD" "$RD" "$CONC/s_$RD"
  SHA_S="$(cd "$CONC/serie_$RD" && md5sum xen_*.ofs 2>/dev/null | sort)"
  for RODADA in 1 2 3; do
    conc_run "$CONC/par_${RD}_$RODADA" "$RD" "$CONC/p_${RD}_$RODADA"
    bad=0
    for i in 1 2 3 4; do
      rc_p="$(cat "$CONC/p_${RD}_$RODADA.$i.rc" 2>/dev/null)"
      if [ "$rc_p" != "0" ] || ! cmp -s "$CONC/p_${RD}_$RODADA.$i.out" "$CONC/s_$RD.$i.out"; then
        bad=1; echo "  prog$i ($RD, rodada $RODADA): rc=$rc_p"; head -5 "$CONC/p_${RD}_$RODADA.$i.out" | sed 's/^/    /'
      fi
    done
    SHA_P="$(cd "$CONC/par_${RD}_$RODADA" && md5sum xen_*.ofs 2>/dev/null | sort)"
    if [ "$SHA_P" != "$SHA_S" ]; then bad=1; echo "  cache ($RD, rodada $RODADA) difere da serie"; fi
    LEFT="$(ls -A "$CONC/par_${RD}_$RODADA" 2>/dev/null | grep -E '\.p[0-9]+\.|\.tmp|\.stamp|\.host|\.ndk|\.incdirs|\.own_stamp' || true)"
    if [ -n "$LEFT" ]; then bad=1; echo "  temporarios sobrando ($RD, rodada $RODADA): $LEFT"; fi
    if [ "$bad" -eq 0 ]; then ok "4 builds simultaneos ($RD, rodada $RODADA): saida e cache iguais a serie, sem temporario"; else fail "builds simultaneos ($RD, rodada $RODADA)"; fi
  done
done

echo "xenolith: $([ "$FAILED" -eq 0 ] && echo tudo ok || echo "$FAILED falha(s)")"
[ "$FAILED" -eq 0 ]
