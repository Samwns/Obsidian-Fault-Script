#!/usr/bin/env bash
# Otimizacao do IR no `ofs build` (OFS_OPT, padrao -O2; `--debug` = OFS_OPT=0):
#  - a saida do programa e a mesma em -O0, -O2 e -Os, e confere com .expected;
#  - estouro de inteiro da a volta (sem nsw), sem erro;
#  - shift com contagem mascarada pela largura, INT_MIN / -1 = INT_MIN (sem SIGFPE) e
#    float -> inteiro saturante (opt_semantica, nos mesmos modos, e tambem no `ofs run`);
#  - divisao por zero, indice fora do limite e array nulo: erro claro e rc 1 em -O2;
#  - OFS_OPT invalido: rc 2 com a mensagem;
#  - ligacao so com as bibliotecas usadas (--as-needed): sem libX11 num programa sem janela.
# Uso: OFSCC_BIN=<ofscc> OFS_RUNTIME=<magma.o> bash ofs/tests/opt/run.sh
export OFS_SEMI="${OFS_SEMI:-off}" NO_COLOR=1 OFS_PROGRESS=plain
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
OFS="$ROOT/src/packaging/linux/ofs"
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib" OFS_STDLIB="$ROOT/ofs/stdlib"
[ -n "${OFSCC_BIN:-}" ] && export OFSCC="$OFSCC_BIN"
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-opt-XXXXXX")"
trap 'rm -rf "$T"' EXIT
FAILED=0
fail() { echo "FAIL: $*"; FAILED=$((FAILED + 1)); }
cd "$HERE"

# saida do programa conferida com .expected, em -O2, -Os e -O0 (--debug)
for t in opt_mix opt_wrap opt_semantica; do
  for mode in o2 os debug; do
    case "$mode" in
      o2) env -u OFS_OPT "$OFS" build "$t.ofs" -o "$T/$t.$mode" >"$T/$t.$mode.log" 2>&1 ;;
      os) OFS_OPT=s "$OFS" build "$t.ofs" -o "$T/$t.$mode" >"$T/$t.$mode.log" 2>&1 ;;
      debug) "$OFS" build "$t.ofs" --debug -o "$T/$t.$mode" >"$T/$t.$mode.log" 2>&1 ;;
    esac || { fail "$t ($mode): build"; tail -5 "$T/$t.$mode.log"; continue; }
    if "$T/$t.$mode" 2>/dev/null | cmp -s - "$t.expected"; then echo "ok: $t ($mode)"
    else fail "$t ($mode): saida difere do .expected"; fi
  done
done

# o interpretador (`ofs run`) da o mesmo resultado que o nativo
if "$OFS" run opt_semantica.ofs 2>/dev/null | cmp -s - opt_semantica.expected; then echo "ok: opt_semantica (ofs run)"
else fail "opt_semantica (ofs run): saida difere do .expected"; fi

# erros em -O2 (padrao) e em --debug: mensagem e rc 1
expect_err() { # expect_err <programa> <padrao-stderr> <OFS_LANG>
  local t="$1" pat="$2" lang="${3:-en}" mode rc
  for mode in o2 debug; do
    if [ "$mode" = o2 ]; then env -u OFS_OPT "$OFS" build "$t.ofs" -o "$T/$t.$mode" >/dev/null 2>&1
    else "$OFS" build "$t.ofs" --debug -o "$T/$t.$mode" >/dev/null 2>&1; fi || { fail "$t ($mode): build"; continue; }
    OFS_LANG="$lang" "$T/$t.$mode" >/dev/null 2>"$T/$t.$mode.err"; rc=$?
    if [ "$rc" -eq 1 ] && grep -q "$pat" "$T/$t.$mode.err"; then echo "ok: $t ($mode) rc=1"
    else fail "$t ($mode): rc=$rc, stderr: $(head -c 200 "$T/$t.$mode.err")"; fi
  done
}
expect_err opt_div "divisao por zero" pt
expect_err opt_oob "fora do limite do array (tamanho 1)"
expect_err opt_nil "acesso a array nulo"

# OFS_OPT invalido: rc 2 e mensagem (antes de compilar)
OFS_OPT=9 "$OFS" build opt_mix.ofs -o "$T/x" >"$T/bad.log" 2>&1; rc=$?
if [ "$rc" -eq 2 ] && grep -q "OFS_OPT deve ser" "$T/bad.log"; then echo "ok: OFS_OPT invalido (rc 2)"
else fail "OFS_OPT invalido: rc=$rc"; fi

# --as-needed: o binario sem janela nao liga libX11
if command -v ldd >/dev/null 2>&1; then
  if ldd "$T/opt_mix.o2" | grep -q libX11; then fail "ligacao: libX11 sem uso (--as-needed)"
  else echo "ok: ligacao so com as libs usadas"; fi
fi

# driver interno (OFSCC_MODE=build-ir, sem o launcher): o objeto usa o mesmo nivel
# do launcher. OFS_OPT=0 e llc; 2 e s passam pelo clang -O<n> (ou opt + llc). O
# objeto de cada nivel tem que ser igual ao que o clang/llc produz sobre o mesmo .ll,
# e o -O2 tem que mudar o codigo em relacao ao -O0 (nao so o rc).
CCBIN="${OFSCC:-$ROOT/ofs/dist/ofscc}"
RT_DRV="${OFS_RUNTIME:-$ROOT/ofs/dist/magma.o}"
OFS_RUNTIME="$RT_DRV" OFSCC_MODE=ir OFSCC_INPUT=opt_mix.ofs OFSCC_C_OUT="$T/ir.ll" "$CCBIN" >"$T/ir.log" 2>&1
for lvl in 0 2 s; do
  OFS_RUNTIME="$RT_DRV" OFS_OPT="$lvl" OFSCC_INPUT=opt_mix.ofs OFSCC_C_OUT="$T/drv_$lvl.ll" OFSCC_OUTPUT="$T/drv_$lvl.bin" "$CCBIN" >"$T/drv_$lvl.log" 2>&1
  if [ "$lvl" = 0 ]; then llc -filetype=obj "$T/ir.ll" -o "$T/ref_$lvl.o" 2>/dev/null
  else clang -Wno-override-module -c "-O$lvl" "$T/ir.ll" -o "$T/ref_$lvl.o" 2>/dev/null; fi
  if [ -f "$T/drv_$lvl.ll.o" ] && cmp -s "$T/drv_$lvl.ll.o" "$T/ref_$lvl.o"; then echo "ok: driver build-ir OFS_OPT=$lvl = objeto de referencia"
  else fail "driver build-ir OFS_OPT=$lvl: objeto difere do clang/llc sobre o mesmo IR"; fi
done
if [ -f "$T/drv_0.ll.o" ] && [ -f "$T/drv_2.ll.o" ] && ! cmp -s "$T/drv_0.ll.o" "$T/drv_2.ll.o"; then echo "ok: driver build-ir -O2 muda o codigo (nao e so o llc)"
else fail "driver build-ir: -O2 nao mudou o objeto"; fi

if [ "$FAILED" -eq 0 ]; then echo "opt: tudo ok"; else echo "opt: $FAILED falha(s)"; exit 1; fi
