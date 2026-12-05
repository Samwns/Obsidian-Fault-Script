#!/usr/bin/env bash
# Gera o runtime SEM libc do Linux: magma_nolibc.o (x86-64) e magma_nolibc_aarch64.o (AArch64),
# que o `ofs build` usa quando liga sem libc (o padrao no Linux, OFS_LIBC=auto). Primeiro o IR
# (OFSCC_MODE=ir) do ofs/stdlib/runtime/magma_nolibc*.ofs, depois clang -c -O2 com
# -ffunction-sections e -fdata-sections (o launcher liga com --gc-sections). Os .o sao ignorados
# pelo git: o release roda este script antes de montar os pacotes.
#
# Uso: bash regen_magma_nolibc.sh [repo] [x86_64|aarch64|all]   (padrao: o repo deste script, all)
#   OFSCC=<ofscc>            compilador (padrao: <repo>/ofs/dist/ofscc; o CI usa o selfhost)
#   OFS_NOLIBC_OUT=<pasta>   onde gravar os .o (padrao: <repo>/ofs/dist)
#   CLANG=<clang>            compilador C (padrao: clang). O clang 14 quebra (segfault) no
#                            runtime AArch64 em -O2; no Ubuntu 22.04 use CLANG=clang-15.
set -euo pipefail
export OFS_SEMI=off
REPO="$(cd "${1:-$(dirname "$0")/../../..}" && pwd)"
WHICH="${2:-all}"
OFSCC="${OFSCC:-$REPO/ofs/dist/ofscc}"
RTDIR="$REPO/ofs/stdlib/runtime"
DIST="${OFS_NOLIBC_OUT:-$REPO/ofs/dist}"
mkdir -p "$DIST"
DIST="$(cd "$DIST" && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
[ -x "$OFSCC" ] || { echo "regen_magma_nolibc: $OFSCC nao existe (compile antes o ofscc)" >&2; exit 1; }
export OFS_STDLIB_PATH="$REPO/ofs/stdlib" OFS_STDLIB="$REPO/ofs/stdlib"

# clang 14 (Ubuntu 22.04): o IR usa ponteiros opacos, que ali ainda pedem a flag
CLANG="${CLANG:-clang}"
LLVM_IR_FLAGS=()
"$CLANG" --version | grep -Eq 'version 14\.|clang-1400\.' && LLVM_IR_FLAGS=(-mllvm -opaque-pointers)

build_one() { # build_one <arquivo.ofs> <saida.o> <triple do ofscc> <triple do clang>
  local src="$1" out="$2" tgt="$3" ctgt="$4" name
  name="$(basename "$out" .o)"
  if ! OFSCC_TARGET="$tgt" OFSCC_INPUT="$src" OFSCC_MODE=ir OFSCC_C_OUT="$WORK/$name.ll" "$OFSCC" >"$WORK/$name.log" 2>&1; then
    tail -30 "$WORK/$name.log" >&2
    echo "regen_magma_nolibc: o ofscc falhou em $name" >&2
    exit 1
  fi
  [ -s "$WORK/$name.ll" ] || { echo "regen_magma_nolibc: o ofscc nao gerou o IR de $name" >&2; exit 1; }
  # -fno-pic: o executavel sem libc e estatico sem PIE (-static), e o TLS fica local-exec. Sem isso
  # o clang do Ubuntu compila o .ll como PIC e deixava __tls_get_addr (da libc) indefinido
  "$CLANG" -O2 -Wno-override-module "${LLVM_IR_FLAGS[@]}" -fno-pic -ffunction-sections -fdata-sections \
    --target="$ctgt" -c "$WORK/$name.ll" -o "$out"
  echo "regen_magma_nolibc: $out ($(stat -c %s "$out") bytes, alvo $ctgt)"
}

case "$WHICH" in
  x86_64|aarch64|all) ;;
  *) echo "regen_magma_nolibc: alvo desconhecido: $WHICH (x86_64, aarch64 ou all)" >&2; exit 2 ;;
esac
if [ "$WHICH" = x86_64 ] || [ "$WHICH" = all ]; then
  build_one "$RTDIR/magma_nolibc.ofs" "$DIST/magma_nolibc.o" x86_64-unknown-linux-gnu x86_64-linux-gnu
fi
if [ "$WHICH" = aarch64 ] || [ "$WHICH" = all ]; then
  build_one "$RTDIR/magma_nolibc_aarch64.ofs" "$DIST/magma_nolibc_aarch64.o" aarch64-unknown-linux-gnu aarch64-linux-gnu
fi
