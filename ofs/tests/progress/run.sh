#!/usr/bin/env bash
# Item 12 das pendencias: OFS_PROGRESS=json tambem nos modos run, tokens e ast
# (e no ofs refract, que e o run com OFS_REFRACT=1). Os eventos de estagio
# saem como JSON; a saida do programa (run), a lista de tokens e a AST
# continuam iguais. Sem OFS_PROGRESS=json nada muda.
#   OFSCC_BIN=<ofscc>  OFS_BIN=<launcher>  (padroes: ofs/dist/ofscc, src/packaging/linux/ofs)
set -uo pipefail
cd "$(dirname "$0")"
ROOT="$(cd ../../.. && pwd)"
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib" NO_COLOR=1 OFS_SEMI=off
OFSCC="${OFSCC_BIN:-$ROOT/ofs/dist/ofscc}"
W="${OFS_BIN:-$ROOT/src/packaging/linux/ofs}"
export OFSCC
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-progress-XXXXXX")"
trap 'rm -rf "$T"' EXIT
FAILED=0
fail() { echo "FAIL: $*"; FAILED=$((FAILED + 1)); }
printf 'core main() {\n    echo(7)\n}\n' > "$T/ok.ofs"

# run: sem o flag, a saida e so a do programa
out="$(OFS_PROGRESS=plain "$W" run "$T/ok.ofs" 2>/dev/null)"; rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "7" ]; then echo "ok: run sem json (saida do programa)"; else fail "run plain: rc=$rc saida=$out"; fi

# run com json: eventos antes da saida do programa, rc e saida preservados
out="$(OFS_PROGRESS=json "$W" run "$T/ok.ofs" 2>/dev/null)"; rc=$?
first="$(head -1 <<<"$out")"
if [ "$rc" -eq 0 ] && grep -q '"kind":"stage_start".*"stage":"read"' <<<"$out" && grep -q '"stage":"check"' <<<"$out" && [ "$(tail -1 <<<"$out")" = "7" ] && grep -q '"kind":"stage_start"' <<<"$first"; then
  echo "ok: run com OFS_PROGRESS=json (estagios em JSON, programa intacto)"
else
  fail "run json: rc=$rc saida=$out"
fi

# tokens e ast: JSON de estagio e o resultado do modo
out="$(OFS_PROGRESS=json "$W" tokens "$T/ok.ofs" 2>/dev/null)"; rc=$?
if [ "$rc" -eq 0 ] && grep -q '"stage":"lex"' <<<"$out" && grep -q "tok(26) 'echo'" <<<"$out"; then echo "ok: tokens com OFS_PROGRESS=json"; else fail "tokens json: rc=$rc"; fi
out="$(OFS_PROGRESS=json "$W" ast "$T/ok.ofs" 2>/dev/null)"; rc=$?
if [ "$rc" -eq 0 ] && grep -q '"stage":"parse"' <<<"$out" && grep -q "AST root kind: PROGRAM" <<<"$out"; then echo "ok: ast com OFS_PROGRESS=json"; else fail "ast json: rc=$rc"; fi
out="$(OFS_PROGRESS=plain "$W" tokens "$T/ok.ofs" 2>/dev/null)"
if grep -q '"kind"' <<<"$out" || grep -qE '^(Lendo|Lexando|Analisando) ' <<<"$out"; then fail "tokens plain tem progresso"; else echo "ok: tokens sem progresso em texto (saida igual)"; fi
out="$(OFS_PROGRESS=plain "$W" ast "$T/ok.ofs" 2>/dev/null)"
if grep -qE '"kind"|^(Lendo|Lexando|Analisando) ' <<<"$out"; then fail "ast plain tem progresso"; else echo "ok: ast sem progresso em texto"; fi

if [ "$FAILED" -eq 0 ]; then echo "progress: tudo ok"; else echo "progress: $FAILED falha(s)"; exit 1; fi
