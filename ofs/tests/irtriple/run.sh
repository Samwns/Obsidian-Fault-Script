#!/usr/bin/env bash
# IR com `target triple` (OFSCC_TARGET): as globais de erro (`thread_local`
# de tremor/plume) tem de vir depois da linha do triple, senao o clang recusa
# ("expected top-level entity"). Gera o IR de android e de x86_64-unknown-none-elf
# para um programa com tremor, um com plume e um com extern de texto (o
# `declare` de __ofs_str_forget), e confere que o clang aceita.
# O IR do host (sem triple) nao muda.
#   OFSCC_BIN=<ofscc>  (padrao: ofs/dist/ofscc)
set -uo pipefail
cd "$(dirname "$0")"
ROOT="$(cd ../../.. && pwd)"
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib" NO_COLOR=1 OFS_SEMI=off
OFSCC="${OFSCC_BIN:-$ROOT/ofs/dist/ofscc}"
if ! command -v clang >/dev/null 2>&1; then echo "irtriple: clang ausente, testes pulados"; exit 0; fi
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-irtriple-XXXXXX")"
trap 'rm -rf "$T"' EXIT
FAILED=0
# str_cache_ffi_shrink: extern com texto (declara __ofs_str_forget no IR)
for prog in "$ROOT/ofs/tests/regress/tremor_catch.ofs" "$ROOT/ofs/tests/regress/plume_basic.ofs" "$ROOT/ofs/tests/regress/str_cache_ffi_shrink.ofs"; do
  n="$(basename "$prog" .ofs)"
  for cfg in "android aarch64-linux-android26" "x86_64-unknown-none-elf x86_64-unknown-none-elf"; do
    t="${cfg%% *}"; trip="${cfg#* }"
    if ! OFSCC_TARGET="$t" OFSCC_MODE=ir OFSCC_INPUT="$prog" OFSCC_C_OUT="$T/$n.$t.ll" "$OFSCC" >"$T/gen.log" 2>&1; then
      echo "FAIL: $n ($t): geracao de IR"; tail -3 "$T/gen.log"; FAILED=$((FAILED + 1)); continue
    fi
    if clang --target="$trip" -c "$T/$n.$t.ll" -o "$T/$n.$t.o" 2>"$T/clang.err"; then
      echo "ok: $n ($t) aceito pelo clang"
    else
      echo "FAIL: $n ($t): clang recusa o IR"; head -3 "$T/clang.err"; FAILED=$((FAILED + 1))
    fi
  done
done
if [ "$FAILED" -eq 0 ]; then echo "irtriple: tudo ok"; else echo "irtriple: $FAILED falha(s)"; exit 1; fi
