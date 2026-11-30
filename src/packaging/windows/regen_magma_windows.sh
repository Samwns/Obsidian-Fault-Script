#!/usr/bin/env bash
# Regenera ofs/dist/magma_windows.ll (runtime Windows) com o ofscc do repositorio
# e recria ofs/dist/magma_win.o a partir dele (mesmo comando do CI: clang -c -O2).
# Uso: bash regen_magma_windows.sh [caminho-do-repo]
set -euo pipefail
ulimit -v 4000000 2>/dev/null || true
export OFS_SEMI=off
REPO="${1:-$(cd "$(dirname "$0")/../../.." && pwd)}"
OFSCC="$REPO/ofs/dist/ofscc"
SRC="$REPO/ofs/stdlib/runtime/magma_windows.ofs"
OUT="$REPO/ofs/dist/magma_windows.ll"
OBJ="$REPO/ofs/dist/magma_win.o"
TRIPLE="${OFS_WIN_TRIPLE:-x86_64-pc-windows-msvc}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
[ -x "$OFSCC" ] || { echo "regen: $OFSCC nao existe" >&2; exit 1; }
export OFS_STDLIB_PATH="$REPO/ofs/stdlib" OFS_STDLIB="$REPO/ofs/stdlib"
if ! OFSCC_TARGET="$TRIPLE" OFSCC_INPUT="$SRC" OFSCC_MODE=ir OFSCC_C_OUT="$WORK/magma_windows.ll" "$OFSCC" >"$WORK/ofscc.log" 2>&1; then
  tail -30 "$WORK/ofscc.log" >&2; echo "regen: ofscc falhou" >&2; exit 1
fi
[ -s "$WORK/magma_windows.ll" ] || { echo "regen: ofscc nao gerou o IR" >&2; exit 1; }
# CI (release.yml / build.yml): o runtime nao pode referenciar @sprintf (ausente no UCRT)
if grep -q '@sprintf' "$WORK/magma_windows.ll"; then
  echo "regen: magma_windows.ll referencia @sprintf (use snprintf)" >&2; exit 1
fi
cp "$WORK/magma_windows.ll" "$OUT"
# objeto: o CI compila o .ll com clang -c; o magma_win.o do repo e o mesmo passo
clang -O2 -Wno-override-module --target=x86_64-w64-windows-gnu -c "$OUT" -o "$WORK/magma_win.o"
cp "$WORK/magma_win.o" "$OBJ"
echo "regen: $OUT ($(wc -l < "$OUT") linhas, triple $TRIPLE)"
echo "regen: $OBJ ($(stat -c %s "$OBJ") bytes)"
