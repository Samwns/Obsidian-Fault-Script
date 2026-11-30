#!/usr/bin/env bash
# Testes do `ofs translate` (X3). Cada .c desta pasta e traduzido para OFS
# (`ofs translate arq.c -o saida.ofs`) e o resultado roda nos dois modos
# (`ofs build` e `ofs run`); a saida tem de ser a do mesmo .c compilado com o
# clang. Tambem: a funcao nao traduzida vira aviso e o resto continua; e o
# `attach {xenolith:c:...}` com uma funcao nao traduzida dá erro claro.
#   OFSCC_BIN=<ofscc>   (padrao: ofs/dist/ofscc)
#   OFS_BIN=<launcher>  (padrao: src/packaging/linux/ofs)
#   OFS_RUNTIME=<magma.o> (o runtime do compilador testado)
# Nao roda no suite.sh: rode separado (bash ofs/tests/translate/run.sh).
set -uo pipefail
ulimit -v 4194304
cd "$(dirname "$0")"
HERE="$(pwd)"
ROOT="$(cd ../../.. && pwd)"
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib" NO_COLOR=1 OFS_PROGRESS=plain
export OFS_SEMI=off OFS_STRICT_FAULT=1
OFSCC="${OFSCC_BIN:-$ROOT/ofs/dist/ofscc}"
W="${OFS_BIN:-$ROOT/src/packaging/linux/ofs}"
export OFSCC
if ! command -v clang >/dev/null 2>&1; then echo "translate: clang ausente, testes pulados"; exit 0; fi
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-translate-XXXXXX")"
trap 'rm -rf "$T"' EXIT
export OFS_XENOLITH_CACHE="$T/cache"
FAILED=0
fail() { echo "FAIL: $*"; FAILED=$((FAILED + 1)); }
ok() { echo "ok: $*"; }
N=0

# referencia: o mesmo .c no clang
for c in "$HERE"/*.c; do
  name="$(basename "$c" .c)"
  N=$((N + 1))
  if ! clang -O0 -w -o "$T/$name.ref" "$c" -lm 2>"$T/$name.cerr"; then fail "$name: clang nao compila o C de referencia"; continue; fi
  "$T/$name.ref" > "$T/$name.ref.out" 2>&1
  ref_rc=$?
  # traducao
  bash "$W" translate "$c" -o "$T/$name.ofs" > "$T/$name.tr.log" 2> "$T/$name.tr.err"; trc=$?
  if [ "$trc" -ne 0 ]; then fail "$name: ofs translate rc=$trc"; tail -3 "$T/$name.tr.err"; continue; fi
  if grep -q 'nao traduzido' "$T/$name.ofs"; then
    if [ "$name" = nao_traduzido ]; then :; else fail "$name: sobrou funcao nao traduzida"; grep 'nao traduzido' "$T/$name.ofs"; continue; fi
  fi
  if [ "$name" = nao_traduzido ]; then
    if grep -q 'AVISO DE TRADUCAO nao_traduzido.c:' "$T/$name.tr.err" && grep -q 'com_goto' "$T/$name.tr.err" && grep -q 'varia' "$T/$name.tr.err"; then
      ok "$name: avisos de funcao nao traduzida (goto e variadica)"
    else
      fail "$name: avisos esperados ausentes"; cat "$T/$name.tr.err"
    fi
  fi
  # compilado (ofs build) e interpretado (ofs run)
  bash "$W" build "$T/$name.ofs" -o "$T/$name.nat" > "$T/$name.build.log" 2>&1
  if [ ! -x "$T/$name.nat" ]; then fail "$name: ofs build falhou"; tail -4 "$T/$name.build.log"; continue; fi
  "$T/$name.nat" > "$T/$name.nat.out" 2>&1; nrc=$?
  bash "$W" run "$T/$name.ofs" > "$T/$name.run.out" 2>&1; rrc=$?
  good=1
  if [ "$nrc" -ne "$ref_rc" ] || ! cmp -s "$T/$name.ref.out" "$T/$name.nat.out"; then fail "$name: ofs build difere do C (rc $nrc, ref $ref_rc)"; diff "$T/$name.ref.out" "$T/$name.nat.out" | head -4; good=0; fi
  if [ "$rrc" -ne "$ref_rc" ] || ! cmp -s "$T/$name.ref.out" "$T/$name.run.out"; then fail "$name: ofs run difere do C (rc $rrc, ref $ref_rc)"; diff "$T/$name.ref.out" "$T/$name.run.out" | head -4; good=0; fi
  [ "$good" -eq 1 ] && ok "$name: C = ofs build = ofs run"
done

# attach {xenolith:c:...} com uma funcao nao traduzida em uso: erro claro
printf '//! claim rift\nattach {xenolith:c:%s}\n\ncore main() {\n    echo(com_goto(1))\n}\n' "$HERE/nao_traduzido.c" > "$T/att_erro.ofs"
out="$(cd "$T" && OFSCC_MODE=run OFSCC_INPUT="$T/att_erro.ofs" timeout 60 "$OFSCC" 2>&1)"; rc=$?
if [ "$rc" -ne 0 ] && grep -q "ERRO DE XENOLITH" <<<"$out" && grep -q "funcao 'com_goto' do C nao foi traduzida" <<<"$out"; then
  ok "attach c: funcao nao traduzida em uso = erro claro"
else
  fail "attach c: erro esperado ausente (rc=$rc)"; echo "$out" | head -4
fi

if [ "$FAILED" -eq 0 ]; then echo "translate: tudo ok ($N programas)"; else echo "translate: $FAILED falha(s)"; exit 1; fi
