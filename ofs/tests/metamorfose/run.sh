#!/usr/bin/env bash
# Metamorfose do xen_sys (L1): o mesmo programa nas tres vias (OFS_METAMORFOSE=libc,
# direta, sombra), no interpretador (ofs run) e no nativo (ofs build). A saida tem de
# ser a de .expected (a da libc) nos seis casos. Na sombra, o relatorio nao pode ter
# divergencia e tem de ter comparacoes. Na direta, o relatorio tem de ter usos.
# O runtime e montado do fonte (magma.ofs) com o OFSCC dado.
# Uso: OFSCC=<ofscc> bash ofs/tests/metamorfose/run.sh
export OFS_SEMI=off NO_COLOR=1 OFS_PROGRESS=plain
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
OFSCC="${OFSCC:-${OFSCC_BIN:-$ROOT/ofs/dist/ofscc}}"
OPT_LVL="${OFS_TEST_OPT:-2}"
# clang 14 (ponteiros opacos experimentais) compila errado com -O1/-O2: -O0, como o ofs build
if [ -z "${OFS_TEST_OPT:-}" ] && clang --version 2>/dev/null | grep -Eq 'version 14\.|clang-1400\.'; then OPT_LVL=0; fi
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-meta-XXXXXX")"
trap 'rm -rf "$T"' EXIT
FAILED=0
fail() { echo "FAIL: $*"; FAILED=$((FAILED + 1)); }
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib"

# runtime do fonte, como o regress
( cd "$ROOT/ofs/stdlib/runtime" && OFSCC_MODE=ir OFSCC_INPUT=magma.ofs OFSCC_C_OUT="$T/magma.ll" "$OFSCC" ) >"$T/magma.log" 2>&1 \
  && clang -Wno-override-module -O"$OPT_LVL" -c "$T/magma.ll" -o "$T/magma.o" 2>>"$T/magma.log" \
  || { tail -20 "$T/magma.log"; echo "FAIL: runtime magma.ofs nao compila"; exit 1; }

SRC="$HERE/metamorfose_basico.ofs"
mkdir -p "$T/run" && cd "$T/run" || exit 1
esperado="$(cat "$HERE/metamorfose_basico.expected")"
for m in libc direta sombra; do
  rel="$T/rel_$m.txt"; rm -f "$rel"
  # ofs run (interpretador): o runtime nativo do magma.o e o mesmo do nativo
  out="$(OFS_METAMORFOSE=$m OFS_METAMORFOSE_RELATORIO="$rel" OFSCC_MODE=run OFSCC_INPUT="$SRC" OFS_RUNTIME="$T/magma.o" "$OFSCC" 2>"$T/run_$m.err")"
  [ "$out" = "$esperado" ] && echo "ok: metamorfose $m (ofs run)" || { fail "metamorfose $m (ofs run): saida"; echo "$out" | tail -4; tail -3 "$T/run_$m.err"; }
  # nativo
  if OFS_METAMORFOSE=$m OFS_METAMORFOSE_RELATORIO="$rel" OFSCC_MODE=ir OFSCC_INPUT="$SRC" OFSCC_C_OUT="$T/p_$m.ll" "$OFSCC" >"$T/build_$m.log" 2>&1 \
     && clang -Wno-override-module -Wl,--allow-multiple-definition -no-pie -O"$OPT_LVL" "$T/p_$m.ll" "$T/magma.o" -lm -lpthread -o "$T/p_$m" 2>>"$T/build_$m.log"; then
    out="$(OFS_METAMORFOSE=$m OFS_METAMORFOSE_RELATORIO="$rel" "$T/p_$m" 2>"$T/nat_$m.err")"
    [ "$out" = "$esperado" ] && echo "ok: metamorfose $m (nativo)" || { fail "metamorfose $m (nativo): saida"; echo "$out" | tail -4; }
  else fail "metamorfose $m: nao compila"; tail -3 "$T/build_$m.log"; fi
  # o relatorio: direta tem usos; sombra tem comparacoes sem divergencia
  case "$m" in
    direta) grep -q '^uso xen_read direta$' "$rel" 2>/dev/null && echo "ok: direta usa a syscall (relatorio)" || fail "direta: sem usos no relatorio";;
    sombra) if [ -f "$rel" ] && ! grep -q 'difere' "$rel" && grep -q '^sombra .* ok$' "$rel"; then echo "ok: sombra sem divergencia ($(grep -c '^sombra .* ok$' "$rel") comparacoes)"; else fail "sombra: divergencia ou sem comparacao"; cat "$rel" 2>/dev/null | tail -5; fi;;
  esac
done
# a libc (padrao) nao registra nada no relatorio
out="$(OFS_METAMORFOSE_RELATORIO="$T/rel_padrao.txt" OFSCC_MODE=run OFSCC_INPUT="$SRC" OFS_RUNTIME="$T/magma.o" "$OFSCC" 2>/dev/null)"
[ "$out" = "$esperado" ] && [ ! -s "$T/rel_padrao.txt" ] && echo "ok: padrao (sem OFS_METAMORFOSE) e libc, sem relatorio" || fail "padrao: saida ou relatorio"

if [ "$FAILED" -eq 0 ]; then echo "metamorfose: tudo ok"; else echo "metamorfose: $FAILED falha(s)"; exit 1; fi
