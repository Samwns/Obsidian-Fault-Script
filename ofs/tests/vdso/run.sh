#!/usr/bin/env bash
# vDSO do Linux (L1b, ofs/stdlib/runtime/xen_vdso.ofs). Confere: (1) o vDSO e achado e o
# relogio da via direta bate com a libc (saida igual a .expected, nativo e ofs run);
# (2) OFS_VDSO=off cai na syscall e a saida continua a mesma (reserva); (3) a sombra
# compara o vDSO com a libc sem divergencia. A presenca vai para o relatorio da Metamorfose.
# Uso: OFSCC=<ofscc> bash ofs/tests/vdso/run.sh   (ofs/dist/ofscc por padrao)
# So o Linux tem vDSO; fora dele o teste pula.
export OFS_SEMI=off NO_COLOR=1 OFS_PROGRESS=plain
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
OFSCC="${OFSCC:-${OFSCC_BIN:-$ROOT/ofs/dist/ofscc}}"
OPT_LVL="${OFS_TEST_OPT:-2}"
# clang 14 (ponteiros opacos experimentais) compila errado com -O1/-O2: -O0, como o ofs build
if [ -z "${OFS_TEST_OPT:-}" ] && clang --version 2>/dev/null | grep -Eq 'version 14\.|clang-1400\.'; then OPT_LVL=0; fi
[ "$(uname -s)" = "Linux" ] || { echo "vdso: pulado (so Linux)"; exit 0; }
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-vdso-XXXXXX")"
trap 'rm -rf "$T"' EXIT
FAILED=0
fail() { echo "FAIL: $*"; FAILED=$((FAILED + 1)); }
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib"

( cd "$ROOT/ofs/stdlib/runtime" && OFSCC_MODE=ir OFSCC_INPUT=magma.ofs OFSCC_C_OUT="$T/magma.ll" "$OFSCC" ) >"$T/magma.log" 2>&1 \
  && clang -Wno-override-module -O"$OPT_LVL" -c "$T/magma.ll" -o "$T/magma.o" 2>>"$T/magma.log" \
  || { tail -20 "$T/magma.log"; echo "FAIL: runtime magma.ofs nao compila"; exit 1; }

SRC="$HERE/vdso_basico.ofs"
esperado="$(cat "$HERE/vdso_basico.expected")"
mkdir -p "$T/run" && cd "$T/run" || exit 1

# (1) direta com vDSO: nativo e interpretado
rel="$T/rel_direta.txt"; rm -f "$rel"
out="$(OFS_METAMORFOSE=direta OFS_METAMORFOSE_RELATORIO="$rel" OFSCC_MODE=run OFSCC_INPUT="$SRC" OFS_RUNTIME="$T/magma.o" "$OFSCC" 2>"$T/run_direta.err")"
[ "$out" = "$esperado" ] && echo "ok: vdso direta (ofs run)" || { fail "vdso direta (ofs run): saida"; echo "$out" | tail -3; tail -3 "$T/run_direta.err"; }
if OFS_METAMORFOSE=direta OFSCC_MODE=ir OFSCC_INPUT="$SRC" OFSCC_C_OUT="$T/p.ll" "$OFSCC" >"$T/build.log" 2>&1 \
   && clang -Wno-override-module -Wl,--allow-multiple-definition -no-pie -O"$OPT_LVL" "$T/p.ll" "$T/magma.o" -lm -lpthread -o "$T/p" 2>>"$T/build.log"; then
  out="$(OFS_METAMORFOSE=direta OFS_METAMORFOSE_RELATORIO="$rel" "$T/p" 2>"$T/nat.err")"
  [ "$out" = "$esperado" ] && echo "ok: vdso direta (nativo)" || { fail "vdso direta (nativo): saida"; echo "$out" | tail -3; }
else fail "vdso: nao compila"; tail -3 "$T/build.log"; fi
grep -q '^vdso clock_gettime achado$' "$rel" && echo "ok: vDSO achado (relatorio)" || fail "vDSO nao achado no relatorio ($(head -2 "$rel" 2>/dev/null))"

# (2) reserva: OFS_VDSO=off cai na syscall, a saida e a mesma
rel2="$T/rel_off.txt"; rm -f "$rel2"
out="$(OFS_VDSO=off OFS_METAMORFOSE=direta OFS_METAMORFOSE_RELATORIO="$rel2" "$T/p" 2>/dev/null)"
[ "$out" = "$esperado" ] && grep -q '^vdso desligado' "$rel2" && echo "ok: reserva na syscall (OFS_VDSO=off)" || fail "reserva: saida ou relatorio"

# (3) sombra: vDSO contra a libc, sem divergencia
rel3="$T/rel_sombra.txt"; rm -f "$rel3"
out="$(OFS_METAMORFOSE=sombra OFS_METAMORFOSE_RELATORIO="$rel3" "$T/p" 2>/dev/null)"
if [ "$out" = "$esperado" ] && ! grep -q 'difere' "$rel3" && grep -q '^sombra xen_now_ns ok$' "$rel3"; then
  echo "ok: sombra vDSO x libc sem divergencia ($(grep -c '^sombra .* ok$' "$rel3") comparacoes)"
else fail "sombra: saida, divergencia ou sem comparacao"; tail -3 "$rel3" 2>/dev/null; fi

if [ "$FAILED" -eq 0 ]; then echo "vdso: tudo ok"; else echo "vdso: $FAILED falha(s)"; exit 1; fi
